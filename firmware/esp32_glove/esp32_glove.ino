/*
 * Sign2Speak glove firmware (ESP32 + 5 flex sensors + MPU6050)
 *
 * Every SAMPLE_MS it reads the five flex sensors and the MPU6050, then:
 *   - prints one CSV-style line on Serial (used by ai/collect_data.py to
 *     record training data):
 *       Flex1:3521,Flex2:3329,...,GyroZ:166,Temp:36.72
 *   - if a phone is connected over BLE, sends the same eleven values as
 *     notifications, one "Key:value" string each, on the glove characteristic.
 *
 * The BLE link is encrypted: the app has to bond with the glove using the
 * passkey below (LE Secure Connections with MITM protection), and the sensor
 * characteristic can't be read or subscribed to without an encrypted link.
 *
 * Wiring (change the pins below if yours differ):
 *   Flex sensors  -> voltage dividers into ADC1 pins 36, 39, 34, 35, 32
 *                    (ADC2 can't be used while Bluetooth is on)
 *   MPU6050       -> SDA 21, SCL 22, 3.3 V, GND
 */

#include <Arduino.h>
#include <BLE.h>
#include <Wire.h>

// ---------------------------------------------------------------- settings

static const char *DEVICE_NAME = "ESP32_Glove";
static const uint32_t BLE_PASSKEY = 123456;  // change before you build your own glove
static const uint32_t SAMPLE_MS = 100;       // 10 samples per second

// Must match lib/services/glove_service.dart in the app.
static const BLEUUID SERVICE_UUID("4fafc201-1fb5-459e-8fcc-c5c9c331914b");
static const BLEUUID CHARACTERISTIC_UUID("beb5483e-36e1-4688-b7f5-ea07361b26a8");

static const uint8_t FLEX_PINS[5] = {36, 39, 34, 35, 32};
static const uint8_t MPU_ADDR = 0x68;
static const uint8_t I2C_SDA = 21;
static const uint8_t I2C_SCL = 22;

// ---------------------------------------------------------------- state

struct Sample {
  int flex[5];
  int16_t acc[3];
  int16_t gyro[3];
  float tempC;
};

static BLECharacteristic glove;
// Sensor data only goes out once the phone has paired with the passkey.
static volatile bool phoneAuthenticated = false;
static bool mpuOk = false;

// ---------------------------------------------------------------- MPU6050

static bool mpuWrite(uint8_t reg, uint8_t value) {
  Wire.beginTransmission(MPU_ADDR);
  Wire.write(reg);
  Wire.write(value);
  return Wire.endTransmission() == 0;
}

static bool mpuBegin() {
  Wire.begin(I2C_SDA, I2C_SCL);
  Wire.setClock(400000);
  // Wake up (clear sleep bit), default ranges: +/-2 g and +/-250 deg/s.
  // The training data was recorded with these ranges, so keep them.
  return mpuWrite(0x6B, 0x00) && mpuWrite(0x1C, 0x00) && mpuWrite(0x1B, 0x00);
}

static bool mpuRead(Sample &s) {
  Wire.beginTransmission(MPU_ADDR);
  Wire.write(0x3B);  // ACCEL_XOUT_H
  if (Wire.endTransmission(false) != 0) return false;
  if (Wire.requestFrom(MPU_ADDR, (uint8_t)14) != 14) return false;

  int16_t raw[7];
  for (int i = 0; i < 7; i++) {
    raw[i] = (int16_t)((Wire.read() << 8) | Wire.read());
  }
  s.acc[0] = raw[0];
  s.acc[1] = raw[1];
  s.acc[2] = raw[2];
  s.tempC = raw[3] / 340.0f + 36.53f;
  s.gyro[0] = raw[4];
  s.gyro[1] = raw[5];
  s.gyro[2] = raw[6];
  return true;
}

// ---------------------------------------------------------------- BLE
// Written for the arduino-esp32 4.x BLE library (BLE.h).

static void bleBegin() {
  BTStatus status = BLE.begin(DEVICE_NAME);
  if (!status) {
    Serial.printf("# BLE init failed (%s)\n", status.toString());
    return;
  }

  // Passkey pairing with LE Secure Connections and MITM protection: the glove
  // "displays" a fixed passkey and the phone types it in. Bonding means the
  // phone only has to do this once.
  BLESecurity sec = BLE.getSecurity();
  sec.setStaticPassKey(BLE_PASSKEY);
  sec.setIOCapability(BLEIOCapability::DisplayOnly);
  sec.setAuthenticationMode(true, true, true);
  sec.onAuthenticationComplete([](const BLEConnInfo &conn, bool success) {
    phoneAuthenticated = success && conn.isAuthenticated();
    Serial.printf("# pairing %s\n", phoneAuthenticated ? "OK, link encrypted" : "FAILED");
  });

  BLEServer server = BLE.createServer();
  server.onConnect([](BLEServer, const BLEConnInfo &conn) {
    // A phone that bonded earlier comes back already encrypted.
    phoneAuthenticated = conn.isAuthenticated();
    Serial.println("# phone connected");
  });
  server.onDisconnect([](BLEServer, const BLEConnInfo &, uint8_t reason) {
    phoneAuthenticated = false;
    Serial.printf("# phone disconnected (0x%02X), advertising again\n", reason);
    BLE.startAdvertising();
  });

  BLEService service = server.createService(SERVICE_UUID);
  glove = service.createCharacteristic(
      CHARACTERISTIC_UUID, BLEProperty::Read | BLEProperty::Notify, BLEPermission::ReadAuthenticated);
  glove.setValue("ready");

  server.start();
  BLEAdvertising adv = BLE.getAdvertising();
  adv.addServiceUUID(SERVICE_UUID);
  adv.start();
}

static void notifyValue(const char *key, long value) {
  char msg[24];
  int len = snprintf(msg, sizeof(msg), "%s:%ld", key, value);
  glove.setValue((const uint8_t *)msg, len);
  glove.notify();
}

// ---------------------------------------------------------------- main

void setup() {
  Serial.begin(115200);
  analogReadResolution(12);  // 0..4095, same scale as the training data

  mpuOk = mpuBegin();
  if (!mpuOk) {
    Serial.println("# MPU6050 not found: check SDA/SCL wiring");
  }

  bleBegin();
  Serial.printf("# %s ready, BLE passkey %06lu\n", DEVICE_NAME, (unsigned long)BLE_PASSKEY);
}

void loop() {
  static uint32_t last = 0;
  if (millis() - last < SAMPLE_MS) return;
  last = millis();

  Sample s = {};
  for (int i = 0; i < 5; i++) {
    s.flex[i] = analogRead(FLEX_PINS[i]);
  }
  if (mpuOk && !mpuRead(s)) {
    Serial.println("# MPU6050 read failed");
    return;
  }

  Serial.printf(
      "Flex1:%d,Flex2:%d,Flex3:%d,Flex4:%d,Flex5:%d,"
      "AccX:%d,AccY:%d,AccZ:%d,GyroX:%d,GyroY:%d,GyroZ:%d,Temp:%.2f\n",
      s.flex[0], s.flex[1], s.flex[2], s.flex[3], s.flex[4],
      s.acc[0], s.acc[1], s.acc[2], s.gyro[0], s.gyro[1], s.gyro[2], s.tempC);

  if (phoneAuthenticated && glove.getSubscribedCount() > 0) {
    static const char *FLEX_KEYS[5] = {"Flex1", "Flex2", "Flex3", "Flex4", "Flex5"};
    for (int i = 0; i < 5; i++) notifyValue(FLEX_KEYS[i], s.flex[i]);
    notifyValue("AccX", s.acc[0]);
    notifyValue("AccY", s.acc[1]);
    notifyValue("AccZ", s.acc[2]);
    notifyValue("GyroX", s.gyro[0]);
    notifyValue("GyroY", s.gyro[1]);
    notifyValue("GyroZ", s.gyro[2]);
  }
}
