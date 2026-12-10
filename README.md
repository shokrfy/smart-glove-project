<p align="center">
  <img src="docs/banner.svg" alt="SignBridge" width="100%">
</p>

<p align="center">
  <a href="https://github.com/shokrfy/smart-glove-project/actions/workflows/ci.yml"><img src="https://github.com/shokrfy/smart-glove-project/actions/workflows/ci.yml/badge.svg" alt="ci"></a>
  <img src="https://img.shields.io/badge/Flutter-3.50-02569B?style=flat-square&logo=flutter&logoColor=white" alt="Flutter">
  <img src="https://img.shields.io/badge/ESP32-Arduino_core_4.x-E7352C?style=flat-square&logo=espressif&logoColor=white" alt="ESP32">
  <img src="https://img.shields.io/badge/TensorFlow_Lite-on--device-FF6F00?style=flat-square&logo=tensorflow&logoColor=white" alt="TensorFlow Lite">
  <a href="https://github.com/shokrfy/smart-glove-project/releases/latest"><img src="https://img.shields.io/github/v/release/shokrfy/smart-glove-project?style=flat-square&label=APK" alt="Download APK"></a>
</p>

**SignBridge** is my graduation project: a smart glove and an AI-powered Android app for **deaf and speech-impaired people**. The glove reads sign language and the phone speaks it out loud; when the other person answers, the phone turns their speech back into text and hand signs. Two people can hold a full conversation with one phone between them.

- **Sign → speech.** Five flex sensors measure how far each finger is bent, and an MPU6050 measures the hand's motion. An ESP32 sends the readings to the phone over an encrypted Bluetooth LE link. A TensorFlow Lite model on the phone recognises the sign, and the phone says it out loud in English or Arabic.
- **Speech → sign.** The hearing person taps the microphone and talks. The app writes down what they said and shows the matching hand signs, so the deaf person can follow.

<p align="center">
  <img src="docs/screenshots/conversation.png" width="24%" alt="Conversation">
  <img src="docs/screenshots/conversation_arabic.png" width="24%" alt="Conversation in Arabic with live sensors">
  <img src="docs/screenshots/phrasebook.png" width="24%" alt="Phrasebook">
  <img src="docs/screenshots/connect.png" width="24%" alt="Connecting the glove">
</p>
<p align="center"><sub>Rendered from the app's own widgets (<code>tool/screenshots</code>): the conversation, the same in Arabic with the live sensor panel, the phrasebook, and connecting the glove.</sub></p>

---

## How it works

<p align="center">
  <img src="docs/architecture.svg" alt="Architecture" width="100%">
</p>

| Part | Where | What it does |
|---|---|---|
| Glove firmware | [`firmware/esp32_glove`](firmware/esp32_glove/esp32_glove.ino) | Reads 5 flex sensors and the MPU6050 ten times a second, prints them on USB serial for training, and sends them over BLE once the phone has paired |
| Training | [`ai/`](ai) | Records labelled samples, trains a small neural network and exports the model, labels and scaler into the app |
| App | [`lib/`](lib) | Flutter app: glove connection, on-device recognition, text-to-speech, speech-to-text and the sign matcher |

### Security of the Bluetooth link

The glove only sends sensor data over an **encrypted, authenticated** link. It uses LE Secure Connections with MITM protection and a passkey: the first time, Android asks for the glove's passkey (`123456` by default, change `BLE_PASSKEY` in the firmware before building your own). The characteristic needs authenticated access, and the firmware also refuses to notify until pairing has succeeded. After that the phone and glove stay bonded.

### Making recognition reliable

The model classifies every frame, including the in-between positions while the hand moves. A [stabiliser](lib/core/gesture_stabilizer.dart) only accepts a sign when it's **held**: the same sign, above the confidence threshold, several frames in a row. Then it stays quiet until the hand changes, so one sign is spoken once and not ten times a second. The threshold is adjustable in Settings.

### Speech → signs, in English and Egyptian Arabic

The [sign matcher](lib/core/sign_vocabulary.dart) splits a sentence into known signs and leftover words, longest phrase first ("thank you" beats "you"). It normalises Arabic spelling (أ/إ/آ, ة/ه, ى/ي, diacritics), so the words speech recognition writes inconsistently still match, and it knows everyday Egyptian forms: *ايوه، تمام، عطشان، تعالى، محتاج مساعدة*.

## Features

| | |
|---|---|
| 🧤 **Live translation** | Hold a sign and the phone shows it and says it, in English or Arabic |
| 🎙️ **Speech to signs** | Spoken sentences appear as text with the signs highlighted and shown as hand shapes |
| 📖 **Phrasebook** | All 19 signs with English and Arabic. Tap one to say it, even without the glove |
| 🔐 **Encrypted BLE** | Passkey bonding and authenticated access; the phone remembers the glove after the first pairing |
| 📈 **Live sensor view** | Flex bars, motion values and model confidence, for testing and demos |
| 🧪 **Demo mode** | Plays signs every few seconds, so the whole flow can be tried without hardware |
| ⚙️ **Settings** | Voice language and speed, auto-speak, microphone language, recognition confidence |

## The model

| | |
|---|---|
| Inputs | 11 values per frame: 5 flex sensors, 3 accelerometer and 3 gyroscope axes |
| Network | Dense 128 → 64 → 32 with dropout, softmax over the signs (51 KB as TFLite) |
| Data | 926 recorded samples, 19 signs |
| Test accuracy | **99.5%** on a held-out 20% split ([report](ai/report.txt), [confusion matrix](ai/confusion_matrix.png)) |

That accuracy is from samples recorded by the same wearer in the same sessions, so it is an upper bound. Expect lower numbers with a different hand until more people's data is recorded. Two things in the data are worth knowing:

- Two signs had been recorded under two spellings each (`I need Help`/`I Need Help`, `I'm Thirsity`/`I'm Thirsty`), which split them into separate classes. `train.py` merges them.
- The fifth flex sensor reads a constant 4095 in every sample: it was saturated or disconnected during recording. The model still works on the other ten inputs, but rewiring it and recording again should help the signs that depend on the little finger.

**Add a sign or improve one:**

```bash
cd ai
pip install -r requirements.txt
python collect_data.py --port COM3 --label "Water" --samples 60   # glove on USB
python train.py                                                    # writes assets/ for the app
python predict_from_serial.py --port COM3                          # try it live on the PC
```

A sign without an entry in the vocabulary still works in the app (it's shown and spoken by its name). Add it to [`kSigns`](lib/core/sign_vocabulary.dart) to give it an emoji, Arabic text and spoken aliases. You can also drop a photo of the real gesture into [`assets/signs/`](assets/signs) to show it in place of the emoji.

## Hardware

| Part | Notes |
|---|---|
| ESP32 dev board | Any classic ESP32 with BLE (CI compiles for `esp32:esp32:esp32`) |
| 5 × flex sensors | Each in a voltage divider with a fixed resistor into ADC1 pins **36, 39, 34, 35, 32**. ADC2 can't be used while Bluetooth is on |
| MPU6050 | I²C on **SDA 21 / SCL 22**, 3.3 V. Default ranges ±2 g and ±250 °/s, the same as the training data |

Build and flash with the Arduino IDE or arduino-cli and the ESP32 core 4.x:

```bash
arduino-cli compile --fqbn esp32:esp32:esp32 firmware/esp32_glove
arduino-cli upload  --fqbn esp32:esp32:esp32 -p COM3 firmware/esp32_glove
```

## Running the app

**Install:** download the APK from [Releases](https://github.com/shokrfy/smart-glove-project/releases/latest). It's built by CI from this repository.

**Build it yourself:**

```bash
flutter pub get
flutter test        # 19 unit and widget tests
flutter run         # on an Android phone with Bluetooth LE
```

Everything except speech recognition works offline. Android's speech recogniser may need internet for some languages, and speaking Arabic needs an Arabic text-to-speech voice installed on the phone.

## Continuous integration

Every push runs [`ci.yml`](.github/workflows/ci.yml):

| Job | Checks |
|---|---|
| App | `dart format`, `flutter analyze`, `flutter test`, then builds the release APK |
| Firmware | Compiles the sketch for the ESP32 with the 4.x core |
| AI scripts | Byte-compiles the Python scripts |
| Release | On a `v*` tag, attaches the APK to a GitHub release |

## Project layout

```
firmware/esp32_glove/   ESP32 sketch: sensors, encrypted BLE, serial output
ai/                     collect_data.py · train.py · predict_from_serial.py · dataset · report
assets/                 gesture_model.tflite · gesture_labels.txt · scaler.json · images
lib/
  core/                 pure logic, unit-tested: frame assembly, scaler, stabiliser, sign vocabulary
  services/             glove (BLE + demo), AI model, speech-to-text, voice, settings, conversation
  ui/                   screens (welcome, talk, signs, settings, help) and widgets
test/                   unit and widget tests
tool/screenshots/       renders the README screenshots from the app's widgets
```

---

<sub>Graduation project, Faculty of Engineering, Tanta University (2024–2025). Maintained by <a href="https://github.com/shokrfy">Ahmed Hossam Al-Shokrfy</a>.</sub>
