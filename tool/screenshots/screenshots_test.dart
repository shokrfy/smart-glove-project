// ignore_for_file: invalid_use_of_visible_for_testing_member
// Renders README screenshots straight from the app's widgets.
//
//   flutter test tool/screenshots --update-goldens \
//     --dart-define=FLUTTER_ROOT=<path to the Flutter SDK>
//
// Not part of the normal test run: it needs real fonts (Roboto from the
// Flutter SDK, plus an emoji and an Arabic-capable font from the system).
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:signbridge/app/theme.dart';
import 'package:signbridge/core/gesture_stabilizer.dart';
import 'package:signbridge/core/sign_vocabulary.dart';
import 'package:signbridge/services/conversation_service.dart';
import 'package:signbridge/services/glove_service.dart';
import 'package:signbridge/services/settings_service.dart';
import 'package:signbridge/services/speech_service.dart';
import 'package:signbridge/ui/screens/home_screen.dart';
import 'package:signbridge/ui/screens/welcome_screen.dart';
import 'package:signbridge/ui/widgets/connect_sheet.dart';

const _fallback = ['Segoe UI', 'Segoe UI Emoji'];

Future<void> _font(String family, List<String> paths) async {
  final loader = FontLoader(family);
  for (final p in paths) {
    if (File(p).existsSync()) loader.addFont(Future.value(ByteData.sublistView(File(p).readAsBytesSync())));
  }
  await loader.load();
}

Future<void> _loadFonts() async {
  final sdk = const String.fromEnvironment('FLUTTER_ROOT');
  final fonts = '$sdk/bin/cache/artifacts/material_fonts';
  await _font('Roboto', [
    '$fonts/roboto-regular.ttf',
    '$fonts/roboto-medium.ttf',
    '$fonts/roboto-bold.ttf',
    '$fonts/roboto-black.ttf',
  ]);
  await _font('MaterialIcons', ['$fonts/materialicons-regular.otf']);
  await _font('Segoe UI', ['C:/Windows/Fonts/segoeui.ttf', 'C:/Windows/Fonts/segoeuib.ttf']);
  await _font('Segoe UI Emoji', ['C:/Windows/Fonts/seguiemj.ttf']);
  await _font('monospace', ['C:/Windows/Fonts/consola.ttf']);
}

ThemeData _theme() => buildTheme(Brightness.light, fontFamily: 'Roboto', fontFamilyFallback: _fallback);

Widget _app(Widget home) => MultiProvider(
  providers: [
    ChangeNotifierProvider.value(value: SettingsService.instance),
    ChangeNotifierProvider.value(value: GloveService.instance),
    ChangeNotifierProvider.value(value: SpeechService.instance),
    ChangeNotifierProvider.value(value: ConversationService.instance),
  ],
  child: MaterialApp(
    debugShowCheckedModeBanner: false,
    theme: _theme(),
    home: DefaultTextStyle.merge(
      style: const TextStyle(fontFamily: 'Roboto', fontFamilyFallback: _fallback),
      child: home,
    ),
  ),
);

Future<void> _phone(WidgetTester tester) async {
  tester.view.physicalSize = const Size(1080, 2340);
  tester.view.devicePixelRatio = 2.625;
  addTearDown(tester.view.reset);
}

Future<void> _shot(WidgetTester tester, String name) async {
  await tester.pumpAndSettle();
  await expectLater(find.byType(MaterialApp), matchesGoldenFile('../../docs/screenshots/$name.png'));
}

void main() {
  setUpAll(_loadFonts);

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await SettingsService.instance.update((s) {
      s.voiceLanguage = 'en';
      s.showSensorData = false;
    });
    ConversationService.instance.clear();
  });

  testWidgets('welcome', (tester) async {
    await _phone(tester);
    await tester.pumpWidget(_app(const WelcomeScreen()));
    // Images decode asynchronously: load the icon before taking the picture.
    await tester.runAsync(
      () => precacheImage(const AssetImage('assets/images/app_icon.png'), tester.element(find.byType(WelcomeScreen))),
    );
    await _shot(tester, 'welcome');
  });

  testWidgets('conversation', (tester) async {
    await _phone(tester);
    final glove = GloveService.instance..status = GloveStatus.connected;
    ConversationService.instance
      ..add(ConversationMessage.speech('Hello! Do you need help?'))
      ..add(ConversationMessage.sign(signById("I'm Thirsty")!))
      ..add(ConversationMessage.speech('Okay, come here please'))
      ..add(ConversationMessage.sign(signById('Thank You')!));
    await tester.pumpWidget(_app(const HomeScreen()));
    await _shot(tester, 'conversation');
    glove.status = GloveStatus.disconnected;
  });

  testWidgets('conversation arabic and live sensors', (tester) async {
    await _phone(tester);
    await SettingsService.instance.update((s) {
      s.voiceLanguage = 'ar';
      s.showSensorData = true;
    });
    final glove =
        GloveService.instance
          ..status = GloveStatus.connected
          ..lastFrame = [3480, 3120, 3905, 3350, 4095, 15890, 1210, 410, -520, 30, 140]
          ..lastPrediction = const Prediction('I Need Help', 0.97);
    ConversationService.instance
      ..add(ConversationMessage.sign(signById('I Need Help')!))
      ..add(ConversationMessage.speech('حاضر، تعالى هنا من فضلك'))
      ..add(ConversationMessage.sign(signById("I'm Sick")!));
    await tester.pumpWidget(_app(const HomeScreen()));
    await _shot(tester, 'conversation_arabic');
    glove
      ..status = GloveStatus.disconnected
      ..lastFrame = null
      ..lastPrediction = null;
  });

  testWidgets('phrasebook', (tester) async {
    await _phone(tester);
    await tester.pumpWidget(_app(const HomeScreen()));
    await tester.tap(find.text('Signs'));
    await _shot(tester, 'phrasebook');
  });

  testWidgets('settings', (tester) async {
    await _phone(tester);
    await tester.pumpWidget(_app(const HomeScreen()));
    await tester.tap(find.text('Settings'));
    await _shot(tester, 'settings');
  });

  testWidgets('connect sheet', (tester) async {
    await _phone(tester);
    await tester.pumpWidget(_app(const HomeScreen()));
    await tester.pumpAndSettle();
    showConnectSheet(tester.element(find.byType(HomeScreen)));
    await _shot(tester, 'connect');
  });
}
