import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sign2speak/app/theme.dart';
import 'package:sign2speak/core/sign_vocabulary.dart';
import 'package:sign2speak/services/conversation_service.dart';
import 'package:sign2speak/services/glove_service.dart';
import 'package:sign2speak/services/settings_service.dart';
import 'package:sign2speak/services/speech_service.dart';
import 'package:sign2speak/ui/screens/conversation_screen.dart';
import 'package:sign2speak/ui/screens/phrasebook_screen.dart';
import 'package:sign2speak/ui/screens/welcome_screen.dart';

Widget _app(Widget child) => MultiProvider(
  providers: [
    ChangeNotifierProvider.value(value: SettingsService.instance),
    ChangeNotifierProvider.value(value: GloveService.instance),
    ChangeNotifierProvider.value(value: SpeechService.instance),
    ChangeNotifierProvider.value(value: ConversationService.instance),
  ],
  child: MaterialApp(theme: buildTheme(Brightness.light), home: child),
);

void main() {
  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await SettingsService.instance.load();
    ConversationService.instance.clear();
  });

  testWidgets('welcome screen explains both directions', (tester) async {
    await tester.pumpWidget(_app(const WelcomeScreen()));
    expect(find.text('Sign2Speak'), findsOneWidget);
    expect(find.text('Sign, and the phone speaks'), findsOneWidget);
    expect(find.text('Speak, and see the signs'), findsOneWidget);
    expect(find.text('Get started'), findsOneWidget);
  });

  testWidgets('phrasebook lists the signs and filters in Arabic', (tester) async {
    await tester.pumpWidget(_app(const PhrasebookScreen()));
    expect(find.text('Hello'), findsOneWidget);

    await tester.enterText(find.byType(SearchBar), 'عطشان');
    await tester.pump();
    expect(find.text("I'm thirsty"), findsOneWidget);
    expect(find.text('Hello'), findsNothing);
  });

  testWidgets('conversation shows the glove sign and the spoken sentence as signs', (tester) async {
    ConversationService.instance
      ..add(ConversationMessage.sign(signById('I Need Help')!))
      ..add(ConversationMessage.speech('Okay, come here please'));

    await tester.pumpWidget(_app(const ConversationScreen()));

    expect(find.text('I need help'), findsOneWidget); // glove bubble
    expect(find.text('أحتاج مساعدة'), findsOneWidget); // its Arabic line
    expect(find.text('Come here'), findsOneWidget); // sign chip for the speech
    expect(find.text('Please'), findsOneWidget);
    expect(find.text('OK'), findsOneWidget);
  });
}
