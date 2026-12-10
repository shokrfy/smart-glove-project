import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../services/glove_service.dart';

Future<void> showConnectSheet(BuildContext context) {
  return showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (_) => const _ConnectSheet(),
  );
}

class _ConnectSheet extends StatelessWidget {
  const _ConnectSheet();

  @override
  Widget build(BuildContext context) {
    final glove = context.watch<GloveService>();
    final theme = Theme.of(context);
    final busy =
        glove.status == GloveStatus.scanning ||
        glove.status == GloveStatus.connecting ||
        glove.status == GloveStatus.pairing;

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Your glove', style: theme.textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w800)),
            const SizedBox(height: 16),
            if (glove.status == GloveStatus.connected) ...[
              const _InfoRow(
                Icons.check_circle_rounded,
                'Connected over an encrypted Bluetooth link.',
                color: Color(0xFF16A34A),
              ),
              _InfoRow(Icons.sensors_rounded, '${glove.framesReceived} sensor readings received.'),
              const SizedBox(height: 12),
              OutlinedButton.icon(
                onPressed: glove.disconnect,
                icon: const Icon(Icons.link_off_rounded),
                label: const Text('Disconnect'),
              ),
            ] else if (glove.status == GloveStatus.demo) ...[
              const _InfoRow(
                Icons.play_circle_rounded,
                'Demo mode plays a sign every few seconds, so you can try the app without the glove.',
                color: Color(0xFFD97706),
              ),
              const SizedBox(height: 12),
              FilledButton.icon(
                onPressed: glove.connect,
                icon: const Icon(Icons.bluetooth_searching_rounded),
                label: const Text('Connect the real glove'),
              ),
              const SizedBox(height: 10),
              OutlinedButton(onPressed: glove.stopDemo, child: const Text('Stop demo')),
            ] else ...[
              const _InfoRow(Icons.power_settings_new_rounded, 'Switch the glove on and keep it close to the phone.'),
              const _InfoRow(Icons.bluetooth_rounded, 'Turn on Bluetooth. The app finds the glove by itself.'),
              const _InfoRow(
                Icons.password_rounded,
                'The first time, Android asks for the glove passkey (123456 unless you changed it in the firmware).',
              ),
              if (glove.error != null) ...[
                const SizedBox(height: 4),
                _InfoRow(Icons.error_outline_rounded, glove.error!, color: theme.colorScheme.error),
              ],
              const SizedBox(height: 16),
              FilledButton.icon(
                onPressed: busy ? null : glove.connect,
                icon:
                    busy
                        ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
                        : const Icon(Icons.bluetooth_searching_rounded),
                label: Text(switch (glove.status) {
                  GloveStatus.scanning => 'Searching for the glove...',
                  GloveStatus.connecting => 'Connecting...',
                  GloveStatus.pairing => 'Waiting for the passkey...',
                  _ => 'Connect glove',
                }),
              ),
              const SizedBox(height: 10),
              OutlinedButton.icon(
                onPressed: busy ? null : glove.startDemo,
                icon: const Icon(Icons.play_arrow_rounded),
                label: const Text('Try demo mode'),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow(this.icon, this.text, {this.color});
  final IconData icon;
  final String text;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 22, color: color ?? theme.colorScheme.primary),
          const SizedBox(width: 12),
          Expanded(child: Text(text, style: theme.textTheme.bodyLarge?.copyWith(color: color))),
        ],
      ),
    );
  }
}
