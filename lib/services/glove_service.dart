import 'dart:async';
import 'dart:convert';
import 'dart:io' show Platform;
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:flutter_blue_plus/flutter_blue_plus.dart';
import 'package:logger/logger.dart';
import 'package:permission_handler/permission_handler.dart';

import '../core/glove_frame.dart';
import '../core/gesture_stabilizer.dart';
import '../core/sign_vocabulary.dart';
import 'ai_service.dart';
import 'settings_service.dart';

enum GloveStatus { disconnected, scanning, connecting, pairing, connected, demo }

/// One connection to the glove for the whole app (every screen shares it).
///
/// Data path: BLE notification -> [GloveFrameAssembler] (11 values) ->
/// [AIService] (gesture + confidence) -> [GestureStabilizer] -> [signs].
class GloveService extends ChangeNotifier {
  GloveService._();
  static final GloveService instance = GloveService._();

  // Must match firmware/esp32_glove/esp32_glove.ino.
  static const String deviceName = 'ESP32_Glove';
  static final Guid serviceUuid = Guid('4fafc201-1fb5-459e-8fcc-c5c9c331914b');
  static final Guid characteristicUuid = Guid('beb5483e-36e1-4688-b7f5-ea07361b26a8');

  final _log = Logger();
  final _assembler = GloveFrameAssembler();
  final _stabilizer = GestureStabilizer();
  final _signs = StreamController<Sign>.broadcast();

  GloveStatus status = GloveStatus.disconnected;
  String? error;

  /// Latest raw sensor frame and model output, for the live sensor panel.
  List<double>? lastFrame;
  Prediction? lastPrediction;
  int framesReceived = 0;

  BluetoothDevice? _device;
  StreamSubscription<List<int>>? _dataSub;
  StreamSubscription<BluetoothConnectionState>? _stateSub;
  Timer? _demoTimer;

  /// Signs the glove recognised, one event per held gesture.
  Stream<Sign> get signs => _signs.stream;

  bool get isActive => status == GloveStatus.connected || status == GloveStatus.demo;

  void _set(GloveStatus s, {String? err}) {
    status = s;
    error = err;
    notifyListeners();
  }

  // ------------------------------------------------------------ real glove

  Future<bool> _permissions() async {
    if (!Platform.isAndroid) return true;
    final results = await [Permission.bluetoothScan, Permission.bluetoothConnect].request();
    // Android 11 and older also need location to scan for BLE devices
    // (newer versions use BLUETOOTH_SCAN with neverForLocation instead).
    await Permission.locationWhenInUse.request();
    return results.values.every((s) => s.isGranted || s.isLimited);
  }

  Future<void> connect() async {
    if (status == GloveStatus.scanning || status == GloveStatus.connecting) return;
    await stopDemo();

    if (!await _permissions()) {
      _set(GloveStatus.disconnected, err: 'Bluetooth permission was denied.');
      return;
    }
    if (await FlutterBluePlus.isSupported == false) {
      _set(GloveStatus.disconnected, err: "This phone doesn't support Bluetooth LE.");
      return;
    }
    if (FlutterBluePlus.adapterStateNow != BluetoothAdapterState.on) {
      if (Platform.isAndroid) {
        try {
          await FlutterBluePlus.turnOn();
        } catch (_) {}
      }
      if (FlutterBluePlus.adapterStateNow != BluetoothAdapterState.on) {
        _set(GloveStatus.disconnected, err: 'Turn Bluetooth on and try again.');
        return;
      }
    }

    try {
      await AIService.instance.load();
    } catch (_) {
      _set(GloveStatus.disconnected, err: 'The gesture model could not be loaded.');
      return;
    }

    _set(GloveStatus.scanning);
    final device = await _findGlove();
    if (device == null) {
      _set(GloveStatus.disconnected, err: "Glove not found. Make sure it's powered on and close to the phone.");
      return;
    }

    try {
      _set(GloveStatus.connecting);
      // flutter_blue_plus is free for non-commercial and educational projects.
      await device.connect(license: License.nonprofit, autoConnect: false, timeout: const Duration(seconds: 15));
      _device = device;

      // The glove only shares data over an encrypted, authenticated link.
      // Android asks for the passkey the first time (see the firmware).
      if (Platform.isAndroid && await device.bondState.first != BluetoothBondState.bonded) {
        _set(GloveStatus.pairing);
        await device.createBond(timeout: 60);
      }

      await _subscribe(device);
      _stateSub = device.connectionState.listen((s) {
        if (s == BluetoothConnectionState.disconnected && status == GloveStatus.connected) {
          _cleanup();
          _set(GloveStatus.disconnected, err: 'The glove disconnected.');
        }
      });
      _set(GloveStatus.connected);
    } catch (e) {
      _log.e('Connect failed: $e');
      await disconnect();
      _set(GloveStatus.disconnected, err: 'Could not connect: ${_friendly(e)}');
    }
  }

  Future<BluetoothDevice?> _findGlove() async {
    final completer = Completer<BluetoothDevice?>();
    final sub = FlutterBluePlus.onScanResults.listen((results) {
      for (final r in results) {
        final named = r.device.platformName == deviceName || r.advertisementData.advName == deviceName;
        final advertisesService = r.advertisementData.serviceUuids.contains(serviceUuid);
        if ((named || advertisesService) && !completer.isCompleted) {
          completer.complete(r.device);
        }
      }
    });
    try {
      await FlutterBluePlus.startScan(timeout: const Duration(seconds: 10));
      await FlutterBluePlus.isScanning.where((s) => s == false).first;
    } finally {
      await sub.cancel();
      await FlutterBluePlus.stopScan();
    }
    if (!completer.isCompleted) completer.complete(null);
    return completer.future;
  }

  Future<void> _subscribe(BluetoothDevice device) async {
    final services = await device.discoverServices();
    final service = services.where((s) => s.uuid == serviceUuid).firstOrNull;
    final chr = service?.characteristics.where((c) => c.uuid == characteristicUuid).firstOrNull;
    if (chr == null) throw StateError('glove service not found on the device');

    _assembler.reset();
    _stabilizer.reset();
    _dataSub = chr.onValueReceived.listen((data) => _onPacket(utf8.decode(data, allowMalformed: true)));
    device.cancelWhenDisconnected(_dataSub!);
    await chr.setNotifyValue(true);
  }

  void _onPacket(String packet) {
    final frame = _assembler.add(packet);
    if (frame == null) return;
    _onFrame(frame);
  }

  void _onFrame(List<double> frame) {
    framesReceived++;
    lastFrame = frame;
    final p = AIService.instance.predict(frame);
    if (p != null) {
      lastPrediction = p;
      _stabilizer.minConfidence = SettingsService.instance.minConfidence;
      final label = _stabilizer.add(p);
      final sign = label == null ? null : signForLabel(label);
      if (sign != null) _signs.add(sign);
    }
    notifyListeners();
  }

  Future<void> disconnect() async {
    final device = _device;
    _cleanup();
    if (device != null) {
      try {
        await device.disconnect();
      } catch (_) {}
    }
    if (status != GloveStatus.demo) _set(GloveStatus.disconnected);
  }

  void _cleanup() {
    _dataSub?.cancel();
    _stateSub?.cancel();
    _dataSub = null;
    _stateSub = null;
    _device = null;
    lastFrame = null;
    lastPrediction = null;
  }

  String _friendly(Object e) {
    final s = e.toString();
    if (s.contains('bond') || s.contains('Bond')) return 'pairing was cancelled or the passkey was wrong.';
    if (s.contains('timeout') || s.contains('Timed out')) return 'the glove did not answer in time.';
    return s.length > 120 ? '${s.substring(0, 120)}...' : s;
  }

  // ------------------------------------------------------------ demo mode

  /// Plays recognised signs every few seconds without any hardware, so the
  /// app can be tried (and demonstrated) without the glove.
  Future<void> startDemo() async {
    await disconnect();
    final rnd = Random();
    final demoSigns =
        [
          'Hello',
          'I Need Help',
          "I'm Thirsty",
          'Thank You',
          'Yes',
          'Please',
          'Goodbye',
        ].map(signById).whereType<Sign>().toList();
    var i = 0;
    _set(GloveStatus.demo);
    _demoTimer = Timer.periodic(const Duration(seconds: 6), (_) {
      final sign = demoSigns[i++ % demoSigns.length];
      lastPrediction = Prediction(sign.id, 0.9 + rnd.nextDouble() * 0.09);
      framesReceived++;
      _signs.add(sign);
      notifyListeners();
    });
  }

  Future<void> stopDemo() async {
    _demoTimer?.cancel();
    _demoTimer = null;
    if (status == GloveStatus.demo) _set(GloveStatus.disconnected);
  }
}
