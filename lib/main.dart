import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'app/theme.dart';
import 'core/sign_vocabulary.dart';
import 'services/conversation_service.dart';
import 'services/glove_service.dart';
import 'services/settings_service.dart';
import 'services/speech_service.dart';
import 'services/voice_service.dart';
import 'ui/screens/home_screen.dart';
import 'ui/screens/welcome_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SettingsService.instance.load();
  _wireGloveToConversation();
  runApp(const Sign2SpeakApp());
}

/// Every sign the glove recognises goes into the conversation and, if
/// auto-speak is on, is read out loud for the hearing person.
void _wireGloveToConversation() {
  GloveService.instance.signs.listen((Sign sign) {
    ConversationService.instance.add(ConversationMessage.sign(sign));
    if (SettingsService.instance.autoSpeak) {
      unawaited(VoiceService.instance.speakSign(sign));
    }
  });
}

class Sign2SpeakApp extends StatelessWidget {
  const Sign2SpeakApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider.value(value: SettingsService.instance),
        ChangeNotifierProvider.value(value: GloveService.instance),
        ChangeNotifierProvider.value(value: SpeechService.instance),
        ChangeNotifierProvider.value(value: ConversationService.instance),
      ],
      child: MaterialApp(
        title: 'Sign2Speak',
        debugShowCheckedModeBanner: false,
        theme: buildTheme(Brightness.light),
        darkTheme: buildTheme(Brightness.dark),
        home: SettingsService.instance.onboardingDone ? const HomeScreen() : const WelcomeScreen(),
      ),
    );
  }
}
