import 'package:flutter/foundation.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:speech_to_text/speech_recognition_result.dart';
import 'package:speech_to_text/speech_to_text.dart';

import 'settings_service.dart';

/// Listens to the hearing person through the phone's microphone.
class SpeechService extends ChangeNotifier {
  SpeechService._();
  static final SpeechService instance = SpeechService._();

  final SpeechToText _stt = SpeechToText();
  bool _ready = false;

  bool isListening = false;

  /// Words heard so far in the current utterance (updates while speaking).
  String partial = '';

  /// 0..1 microphone level, for the listening animation.
  double level = 0;

  String? error;

  String get localeId {
    final choice = SettingsService.instance.listenLanguage;
    final lang = choice == 'auto' ? PlatformDispatcher.instance.locale.languageCode : choice;
    return lang == 'ar' ? 'ar_EG' : 'en_US';
  }

  Future<bool> _init() async {
    if (_ready) return true;
    final mic = await Permission.microphone.request();
    if (!mic.isGranted) {
      error = 'Microphone permission is needed to listen.';
      notifyListeners();
      return false;
    }
    _ready = await _stt.initialize(
      onStatus: (status) {
        if (status == 'done' || status == 'notListening') {
          isListening = false;
          level = 0;
          notifyListeners();
        }
      },
      onError: (e) {
        error = e.errorMsg == 'error_no_match' ? "Didn't catch that, try again." : e.errorMsg;
        isListening = false;
        notifyListeners();
      },
    );
    if (!_ready) {
      error = 'Speech recognition is not available on this phone.';
      notifyListeners();
    }
    return _ready;
  }

  /// Starts listening; [onFinal] gets the full sentence once the speaker pauses.
  Future<void> start(void Function(String sentence) onFinal) async {
    error = null;
    if (!await _init()) return;
    partial = '';
    isListening = true;
    notifyListeners();

    await _stt.listen(
      listenOptions: SpeechListenOptions(
        localeId: localeId,
        listenFor: const Duration(seconds: 20),
        pauseFor: const Duration(seconds: 3),
        partialResults: true,
        cancelOnError: true,
      ),
      onSoundLevelChange: (db) {
        level = ((db + 2) / 12).clamp(0.0, 1.0);
        notifyListeners();
      },
      onResult: (SpeechRecognitionResult r) {
        partial = r.recognizedWords;
        notifyListeners();
        if (r.finalResult && r.recognizedWords.trim().isNotEmpty) {
          isListening = false;
          onFinal(r.recognizedWords.trim());
          partial = '';
          notifyListeners();
        }
      },
    );
  }

  Future<void> stop() async {
    await _stt.stop();
    isListening = false;
    level = 0;
    notifyListeners();
  }
}
