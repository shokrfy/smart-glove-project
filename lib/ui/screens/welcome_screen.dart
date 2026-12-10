import 'package:flutter/material.dart';

import '../../services/settings_service.dart';
import 'home_screen.dart';

class WelcomeScreen extends StatelessWidget {
  const WelcomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      body: SafeArea(
        child: LayoutBuilder(
          builder:
              (context, constraints) => SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(24, 32, 24, 24),
                child: ConstrainedBox(
                  // Fill the screen on tall phones, scroll on short ones.
                  constraints: BoxConstraints(minHeight: constraints.maxHeight - 56),
                  child: IntrinsicHeight(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        ClipRRect(
                          borderRadius: BorderRadius.circular(22),
                          child: Image.asset('assets/images/app_icon.png', width: 84, height: 84),
                        ),
                        const SizedBox(height: 28),
                        Text('SignBridge', style: theme.textTheme.displaySmall?.copyWith(fontWeight: FontWeight.w800)),
                        const SizedBox(height: 8),
                        Text(
                          'A smart glove and an AI app that give deaf and speech-impaired people a voice, and let them read what others say.',
                          style: theme.textTheme.titleMedium?.copyWith(color: theme.colorScheme.onSurfaceVariant),
                        ),
                        const SizedBox(height: 36),
                        const _Feature(
                          icon: Icons.back_hand_rounded,
                          title: 'Sign, and the phone speaks',
                          text:
                              'The glove reads finger bends and hand motion. An on-device AI model recognises the sign and says it out loud.',
                        ),
                        const _Feature(
                          icon: Icons.mic_rounded,
                          title: 'Speak, and see the signs',
                          text:
                              'The hearing person talks into the phone. The app writes what they said and shows the matching signs.',
                        ),
                        const _Feature(
                          icon: Icons.translate_rounded,
                          title: 'English and Arabic',
                          text:
                              'Listen and speak in either language. Everything runs on the phone, no internet needed for signs.',
                        ),
                        const Spacer(),
                        const SizedBox(height: 16),
                        FilledButton(
                          onPressed: () async {
                            await SettingsService.instance.update((s) => s.onboardingDone = true);
                            if (!context.mounted) return;
                            Navigator.of(
                              context,
                            ).pushReplacement(MaterialPageRoute(builder: (_) => const HomeScreen()));
                          },
                          child: const Text('Get started'),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
        ),
      ),
    );
  }
}

class _Feature extends StatelessWidget {
  const _Feature({required this.icon, required this.title, required this.text});
  final IconData icon;
  final String title;
  final String text;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 20),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: theme.colorScheme.primaryContainer,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(icon, color: theme.colorScheme.onPrimaryContainer),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
                const SizedBox(height: 2),
                Text(text, style: theme.textTheme.bodyMedium?.copyWith(color: theme.colorScheme.onSurfaceVariant)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
