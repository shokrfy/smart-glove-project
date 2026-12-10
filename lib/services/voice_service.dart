import 'package:flutter_tts/flutter_tts.dart';

import '../core/sign_vocabulary.dart';
import 'settings_service.dart';

/// Speaks for the deaf user: turns a recognised sign into speech.
class VoiceService {
  VoiceService._();
  static final VoiceService instance = VoiceService._();

  final FlutterTts _tts = FlutterTts();
  String? _language;

  Future<void> speakSign(Sign sign) => speak(sign.text(SettingsService.instance.voiceLanguage));

  Future<void> speak(String text) async {
    if (text.trim().isEmpty) return;
    final settings = SettingsService.instance;
    final language = settings.voiceLanguage == 'ar' ? 'ar' : 'en-US';
    if (language != _language) {
      await _tts.setLanguage(language);
      _language = language;
    }
    await _tts.setSpeechRate(settings.speechRate);
    await _tts.setPitch(1.0);
    await _tts.stop();
    await _tts.speak(text);
  }

  Future<bool> isArabicAvailable() async {
    final result = await _tts.isLanguageAvailable('ar');
    return result == true || result == 1;
  }

  Future<void> stop() => _tts.stop();
}
