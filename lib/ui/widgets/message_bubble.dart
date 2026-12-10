import 'package:flutter/material.dart';

import '../../app/theme.dart';
import '../../services/conversation_service.dart';
import '../../services/settings_service.dart';
import '../../services/voice_service.dart';
import 'sign_tile.dart';

class MessageBubble extends StatelessWidget {
  const MessageBubble(this.message, {super.key});
  final ConversationMessage message;

  @override
  Widget build(BuildContext context) {
    return message.speaker == Speaker.signer ? _SignerBubble(message) : _SpeakerBubble(message);
  }
}

String _time(DateTime t) => '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';

/// The deaf user's side: the sign, its words in both languages, and a
/// button to say it again.
class _SignerBubble extends StatelessWidget {
  const _SignerBubble(this.message);
  final ConversationMessage message;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final sign = message.sign!;
    final lang = SettingsService.instance.voiceLanguage;
    final color = AppColors.signer;

    return Align(
      alignment: AlignmentDirectional.centerStart,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 320),
        child: Container(
          margin: const EdgeInsets.only(bottom: 12),
          padding: const EdgeInsets.fromLTRB(14, 12, 6, 12),
          decoration: BoxDecoration(
            color: color.withValues(alpha: theme.brightness == Brightness.light ? 0.10 : 0.25),
            borderRadius: const BorderRadiusDirectional.only(
              topStart: Radius.circular(6),
              topEnd: Radius.circular(22),
              bottomStart: Radius.circular(22),
              bottomEnd: Radius.circular(22),
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              SignGlyph(sign, size: 46),
              const SizedBox(width: 12),
              Flexible(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(
                          message.fromPhrasebook ? Icons.touch_app_rounded : Icons.back_hand_rounded,
                          size: 14,
                          color: color,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          message.fromPhrasebook ? 'Phrasebook' : 'Glove',
                          style: theme.textTheme.labelSmall?.copyWith(color: color, fontWeight: FontWeight.w700),
                        ),
                        const SizedBox(width: 6),
                        Text(
                          _time(message.time),
                          style: theme.textTheme.labelSmall?.copyWith(color: theme.colorScheme.onSurfaceVariant),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(sign.text(lang), style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800)),
                    Text(
                      sign.text(lang == 'ar' ? 'en' : 'ar'),
                      style: theme.textTheme.bodyMedium?.copyWith(color: theme.colorScheme.onSurfaceVariant),
                    ),
                  ],
                ),
              ),
              IconButton(
                tooltip: 'Say it again',
                icon: Icon(Icons.volume_up_rounded, color: color),
                onPressed: () => VoiceService.instance.speakSign(sign),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// The hearing person's side: what they said, written out, and the same
/// sentence as hand signs for the deaf user.
class _SpeakerBubble extends StatelessWidget {
  const _SpeakerBubble(this.message);
  final ConversationMessage message;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final color = AppColors.speaker;
    final signs = message.tokens.where((t) => t.isSign).toList();
    final lang = RegExp(r'[؀-ۿ]').hasMatch(message.text) ? 'ar' : 'en';

    return Align(
      alignment: AlignmentDirectional.centerEnd,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 340),
        child: Container(
          margin: const EdgeInsets.only(bottom: 12),
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: color.withValues(alpha: theme.brightness == Brightness.light ? 0.09 : 0.25),
            borderRadius: const BorderRadiusDirectional.only(
              topStart: Radius.circular(22),
              topEnd: Radius.circular(6),
              bottomStart: Radius.circular(22),
              bottomEnd: Radius.circular(22),
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.mic_rounded, size: 14, color: color),
                  const SizedBox(width: 4),
                  Text('Heard', style: theme.textTheme.labelSmall?.copyWith(color: color, fontWeight: FontWeight.w700)),
                  const SizedBox(width: 6),
                  Text(
                    _time(message.time),
                    style: theme.textTheme.labelSmall?.copyWith(color: theme.colorScheme.onSurfaceVariant),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              // The full sentence, with the parts that became signs highlighted.
              Text.rich(
                TextSpan(
                  children: [
                    for (final t in message.tokens)
                      TextSpan(
                        text: '${t.text} ',
                        style: t.isSign ? TextStyle(color: color, fontWeight: FontWeight.w800) : null,
                      ),
                  ],
                ),
                style: theme.textTheme.titleMedium?.copyWith(height: 1.35),
              ),
              if (signs.isNotEmpty) ...[
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [for (final t in signs) SignChip(t.sign!, languageCode: lang)],
                ),
              ] else ...[
                const SizedBox(height: 6),
                Text(
                  'No matching signs, read the text above.',
                  style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
