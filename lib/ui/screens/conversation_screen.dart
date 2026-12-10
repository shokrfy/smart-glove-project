import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../app/theme.dart';
import '../../core/glove_frame.dart';
import '../../services/conversation_service.dart';
import '../../services/glove_service.dart';
import '../../services/settings_service.dart';
import '../../services/speech_service.dart';
import '../widgets/connect_sheet.dart';
import '../widgets/glove_status_chip.dart';
import '../widgets/message_bubble.dart';

class ConversationScreen extends StatelessWidget {
  const ConversationScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final conversation = context.watch<ConversationService>();
    final settings = context.watch<SettingsService>();
    final messages = conversation.messages;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Sign2Speak'),
        actions: [
          const GloveStatusChip(),
          if (messages.isNotEmpty)
            IconButton(
              tooltip: 'Clear conversation',
              icon: const Icon(Icons.delete_sweep_outlined),
              onPressed: conversation.clear,
            ),
          const SizedBox(width: 4),
        ],
      ),
      body: Column(
        children: [
          if (settings.showSensorData) const _SensorPanel(),
          Expanded(
            child:
                messages.isEmpty
                    ? const _EmptyState()
                    : ListView.builder(
                      reverse: true,
                      padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
                      itemCount: messages.length,
                      itemBuilder: (_, i) => MessageBubble(messages[messages.length - 1 - i]),
                    ),
          ),
          const _MicBar(),
        ],
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final glove = context.watch<GloveService>();
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.forum_rounded, size: 64, color: theme.colorScheme.primary.withValues(alpha: 0.5)),
            const SizedBox(height: 16),
            Text('Start the conversation', style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800)),
            const SizedBox(height: 8),
            Text(
              glove.isActive
                  ? 'Make a sign with the glove, or tap the microphone and speak.'
                  : 'Connect the glove to sign, or tap the microphone and speak.',
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyLarge?.copyWith(color: theme.colorScheme.onSurfaceVariant),
            ),
            if (!glove.isActive) ...[
              const SizedBox(height: 20),
              FilledButton.tonalIcon(
                onPressed: () => showConnectSheet(context),
                icon: const Icon(Icons.bluetooth_rounded),
                label: const Text('Connect glove'),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// The hearing person's side: tap, speak, and the sentence appears as text
/// and signs.
class _MicBar extends StatelessWidget {
  const _MicBar();

  @override
  Widget build(BuildContext context) {
    final speech = context.watch<SpeechService>();
    final theme = Theme.of(context);
    final listening = speech.isListening;

    final hint =
        speech.error ??
        (listening ? (speech.partial.isEmpty ? 'Listening...' : speech.partial) : 'Tap to let the other person speak');

    return Material(
      color: theme.colorScheme.surfaceContainer,
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 12),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  hint,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.bodyLarge?.copyWith(
                    color:
                        speech.error != null
                            ? theme.colorScheme.error
                            : listening
                            ? theme.colorScheme.onSurface
                            : theme.colorScheme.onSurfaceVariant,
                    fontWeight: listening ? FontWeight.w600 : null,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              GestureDetector(
                onTap: () {
                  if (listening) {
                    speech.stop();
                  } else {
                    speech.start((sentence) => ConversationService.instance.add(ConversationMessage.speech(sentence)));
                  }
                },
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 120),
                  width: 64,
                  height: 64,
                  decoration: BoxDecoration(
                    color: listening ? AppColors.speaker : theme.colorScheme.primary,
                    shape: BoxShape.circle,
                    boxShadow: [
                      if (listening)
                        BoxShadow(
                          color: AppColors.speaker.withValues(alpha: 0.35),
                          blurRadius: 8 + 22 * speech.level,
                          spreadRadius: 2 + 10 * speech.level,
                        ),
                    ],
                  ),
                  child: Icon(listening ? Icons.stop_rounded : Icons.mic_rounded, color: Colors.white, size: 32),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Live sensor values and what the model currently thinks, for testing and
/// for showing how the glove works.
class _SensorPanel extends StatelessWidget {
  const _SensorPanel();

  @override
  Widget build(BuildContext context) {
    final glove = context.watch<GloveService>();
    final theme = Theme.of(context);
    final frame = glove.lastFrame;
    final p = glove.lastPrediction;

    return Card(
      margin: const EdgeInsets.fromLTRB(16, 4, 16, 8),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Text('Live sensors', style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700)),
                const Spacer(),
                Text(
                  p == null ? 'model idle' : p.toString(),
                  style: theme.textTheme.labelLarge?.copyWith(color: theme.colorScheme.primary),
                ),
              ],
            ),
            if (p != null) ...[
              const SizedBox(height: 6),
              LinearProgressIndicator(value: p.confidence, borderRadius: BorderRadius.circular(4)),
            ],
            const SizedBox(height: 10),
            if (frame == null)
              Text(
                glove.status == GloveStatus.demo ? 'Demo mode has no sensor data.' : 'No sensor data yet.',
                style: theme.textTheme.bodySmall,
              )
            else ...[
              // The five flex sensors as bars (ESP32 ADC: 0-4095).
              Row(
                children: [
                  for (var i = 0; i < 5; i++)
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 3),
                        child: Column(
                          children: [
                            LinearProgressIndicator(
                              value: (frame[i] / 4095).clamp(0.0, 1.0),
                              minHeight: 8,
                              borderRadius: BorderRadius.circular(4),
                            ),
                            const SizedBox(height: 4),
                            Text('F${i + 1}', style: theme.textTheme.labelSmall),
                          ],
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                [
                  for (var i = 5; i < frame.length; i++)
                    '${GloveFrameAssembler.features[i]} ${frame[i].toStringAsFixed(0)}',
                ].join('   '),
                style: theme.textTheme.bodySmall?.copyWith(fontFamily: 'monospace'),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
