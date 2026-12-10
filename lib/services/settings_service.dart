import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// User preferences, saved on the phone.
class SettingsService extends ChangeNotifier {
  SettingsService._();
  static final SettingsService instance = SettingsService._();

  SharedPreferences? _prefs;

  /// Language the phone speaks the glove's signs in: 'en' or 'ar'.
  String voiceLanguage = 'en';

  /// Language the microphone listens for: 'auto' (phone language), 'en' or 'ar'.
  String listenLanguage = 'auto';

  /// 0.0 (slow) to 1.0 (fast).
  double speechRate = 0.45;

  /// Speak each recognised sign as soon as it's detected.
  bool autoSpeak = true;

  /// How sure the model must be before a sign counts (0.5 - 0.99).
  double minConfidence = 0.80;

  /// Show live sensor values and model confidence on the conversation screen.
  bool showSensorData = false;

  bool onboardingDone = false;

  Future<void> load() async {
    final p = _prefs = await SharedPreferences.getInstance();
    voiceLanguage = p.getString('voiceLanguage') ?? voiceLanguage;
    listenLanguage = p.getString('listenLanguage') ?? listenLanguage;
    speechRate = p.getDouble('speechRate') ?? speechRate;
    autoSpeak = p.getBool('autoSpeak') ?? autoSpeak;
    minConfidence = p.getDouble('minConfidence') ?? minConfidence;
    showSensorData = p.getBool('showSensorData') ?? showSensorData;
    onboardingDone = p.getBool('onboardingDone') ?? onboardingDone;
    notifyListeners();
  }

  Future<void> update(void Function(SettingsService s) change) async {
    change(this);
    notifyListeners();
    final p = _prefs ??= await SharedPreferences.getInstance();
    await Future.wait([
      p.setString('voiceLanguage', voiceLanguage),
      p.setString('listenLanguage', listenLanguage),
      p.setDouble('speechRate', speechRate),
      p.setBool('autoSpeak', autoSpeak),
      p.setDouble('minConfidence', minConfidence),
      p.setBool('showSensorData', showSensorData),
      p.setBool('onboardingDone', onboardingDone),
    ]);
  }
}
