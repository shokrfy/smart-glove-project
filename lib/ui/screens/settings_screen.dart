import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../services/settings_service.dart';
import '../../services/voice_service.dart';
import '../widgets/connect_sheet.dart';
import 'help_screen.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final s = context.watch<SettingsService>();
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
        children: [
          _Section('Voice', [
            ListTile(
              title: const Text('Speak signs in'),
              trailing: SegmentedButton<String>(
                segments: const [
                  ButtonSegment(value: 'en', label: Text('English')),
                  ButtonSegment(value: 'ar', label: Text('العربية')),
                ],
                selected: {s.voiceLanguage},
                onSelectionChanged: (v) async {
                  await s.update((x) => x.voiceLanguage = v.first);
                  if (v.first == 'ar' && !await VoiceService.instance.isArabicAvailable() && context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text(
                          'This phone has no Arabic voice yet. Add one in Android text-to-speech settings.',
                        ),
                      ),
                    );
                  }
                },
              ),
            ),
            SwitchListTile(
              title: const Text('Speak automatically'),
              subtitle: const Text('Say each sign as soon as the glove recognises it'),
              value: s.autoSpeak,
              onChanged: (v) => s.update((x) => x.autoSpeak = v),
            ),
            ListTile(
              title: const Text('Speaking speed'),
              subtitle: Slider(
                value: s.speechRate,
                min: 0.2,
                max: 0.8,
                divisions: 6,
                label:
                    s.speechRate < 0.4
                        ? 'Slow'
                        : s.speechRate > 0.55
                        ? 'Fast'
                        : 'Normal',
                onChanged: (v) => s.update((x) => x.speechRate = v),
              ),
              trailing: IconButton(
                tooltip: 'Test voice',
                icon: const Icon(Icons.play_circle_outline_rounded),
                onPressed:
                    () => VoiceService.instance.speak(
                      s.voiceLanguage == 'ar' ? 'مرحبًا، كيف حالك؟' : 'Hello, how are you?',
                    ),
              ),
            ),
          ]),
          _Section('Listening', [
            ListTile(
              title: const Text('Microphone language'),
              trailing: DropdownButton<String>(
                value: s.listenLanguage,
                underline: const SizedBox(),
                items: const [
                  DropdownMenuItem(value: 'auto', child: Text('Phone language')),
                  DropdownMenuItem(value: 'en', child: Text('English')),
                  DropdownMenuItem(value: 'ar', child: Text('العربية')),
                ],
                onChanged: (v) => s.update((x) => x.listenLanguage = v ?? 'auto'),
              ),
            ),
          ]),
          _Section('Glove', [
            ListTile(
              leading: const Icon(Icons.bluetooth_rounded),
              title: const Text('Connection'),
              subtitle: const Text('Connect, disconnect or try demo mode'),
              onTap: () => showConnectSheet(context),
            ),
            ListTile(
              title: const Text('Recognition confidence'),
              subtitle: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Slider(
                    value: s.minConfidence,
                    min: 0.5,
                    max: 0.95,
                    divisions: 9,
                    label: '${(s.minConfidence * 100).round()}%',
                    onChanged: (v) => s.update((x) => x.minConfidence = v),
                  ),
                  Text(
                    'Higher means fewer wrong signs, but you may need to hold a sign longer.',
                    style: theme.textTheme.bodySmall,
                  ),
                ],
              ),
            ),
            SwitchListTile(
              title: const Text('Show live sensor data'),
              subtitle: const Text('Flex sensors, motion and model confidence on the Talk screen'),
              value: s.showSensorData,
              onChanged: (v) => s.update((x) => x.showSensorData = v),
            ),
          ]),
          _Section('About', [
            ListTile(
              leading: const Icon(Icons.help_outline_rounded),
              title: const Text('Help and troubleshooting'),
              onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const HelpScreen())),
            ),
            const ListTile(
              leading: Icon(Icons.info_outline_rounded),
              title: Text('SignBridge'),
              subtitle: Text('Smart glove graduation project, Faculty of Engineering, Tanta University'),
            ),
          ]),
        ],
      ),
    );
  }
}

class _Section extends StatelessWidget {
  const _Section(this.title, this.children);
  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(8, 8, 8, 8),
            child: Text(
              title,
              style: theme.textTheme.titleSmall?.copyWith(
                color: theme.colorScheme.primary,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          Card(child: Column(children: children)),
        ],
      ),
    );
  }
}
