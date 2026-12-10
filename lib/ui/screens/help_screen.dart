import 'package:flutter/material.dart';

class HelpScreen extends StatelessWidget {
  const HelpScreen({super.key});

  static const _items = [
    (
      Icons.waving_hand_rounded,
      'How a conversation works',
      'The person wearing the glove makes a sign and holds it for about half a second. '
          'The phone shows it and says it out loud. The other person taps the microphone and '
          'speaks. The app writes what they said and shows the matching hand signs.',
    ),
    (
      Icons.bluetooth_rounded,
      'Connecting the glove',
      'Switch the glove on, turn on Bluetooth, then tap "Connect glove". The first time, '
          'Android asks for a passkey: it is 123456 unless it was changed in the glove firmware. '
          'After that the phone remembers the glove.',
    ),
    (
      Icons.back_hand_rounded,
      'A sign is not recognised',
      'Hold the sign still for a moment, the app waits until it is sure. In Settings, lower '
          '"Recognition confidence" a little, or turn on "Show live sensor data" to see what the '
          'glove is sending and how sure the model is.',
    ),
    (
      Icons.record_voice_over_rounded,
      'No Arabic voice',
      'Speaking in Arabic needs an Arabic text-to-speech voice on the phone. Add one in '
          'Android Settings > Accessibility > Text-to-speech, or switch the voice to English.',
    ),
    (
      Icons.mic_off_rounded,
      'The microphone does nothing',
      'Allow the microphone permission when asked. Speech recognition uses the phone\'s '
          'Google speech service, which may need internet for some languages.',
    ),
    (
      Icons.play_circle_rounded,
      'Trying the app without the glove',
      'Open the glove menu and choose "Try demo mode". It plays a sign every few seconds so '
          'you can see the whole conversation flow.',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('Help')),
      body: ListView.separated(
        padding: const EdgeInsets.all(16),
        itemCount: _items.length,
        separatorBuilder: (_, _) => const SizedBox(height: 10),
        itemBuilder: (_, i) {
          final (icon, title, body) = _items[i];
          return Card(
            child: ExpansionTile(
              initiallyExpanded: i == 0,
              shape: const RoundedRectangleBorder(),
              leading: Icon(icon, color: theme.colorScheme.primary),
              title: Text(title, style: const TextStyle(fontWeight: FontWeight.w700)),
              childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
              children: [Text(body, style: theme.textTheme.bodyLarge)],
            ),
          );
        },
      ),
    );
  }
}
