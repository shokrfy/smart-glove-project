import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/sign_vocabulary.dart';
import '../../services/conversation_service.dart';
import '../../services/settings_service.dart';
import '../../services/voice_service.dart';
import '../widgets/sign_tile.dart';

/// Every sign the glove knows. Tapping one speaks it, so the deaf user can
/// still talk when the glove is off, and it's a way to learn the signs.
class PhrasebookScreen extends StatefulWidget {
  const PhrasebookScreen({super.key});

  @override
  State<PhrasebookScreen> createState() => _PhrasebookScreenState();
}

class _PhrasebookScreenState extends State<PhrasebookScreen> {
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final lang = context.watch<SettingsService>().voiceLanguage;
    final theme = Theme.of(context);
    final q = normalizeForMatch(_query);
    final signs =
        q.isEmpty
            ? kSigns
            : kSigns.where((s) {
              return [s.en, s.ar, ...s.aliases].any((t) => normalizeForMatch(t).contains(q));
            }).toList();

    return Scaffold(
      appBar: AppBar(title: const Text('Signs')),
      body: CustomScrollView(
        slivers: [
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
            sliver: SliverToBoxAdapter(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${kSigns.length} signs the glove understands. Tap one to say it.',
                    style: theme.textTheme.bodyMedium?.copyWith(color: theme.colorScheme.onSurfaceVariant),
                  ),
                  const SizedBox(height: 12),
                  SearchBar(
                    hintText: 'Search in English or Arabic',
                    leading: const Icon(Icons.search_rounded),
                    elevation: const WidgetStatePropertyAll(0),
                    onChanged: (v) => setState(() => _query = v),
                  ),
                ],
              ),
            ),
          ),
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
            sliver: SliverGrid(
              gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
                maxCrossAxisExtent: 180,
                mainAxisSpacing: 12,
                crossAxisSpacing: 12,
                childAspectRatio: 0.95,
              ),
              delegate: SliverChildBuilderDelegate(
                (context, i) => _SignCard(signs[i], lang: lang),
                childCount: signs.length,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SignCard extends StatelessWidget {
  const _SignCard(this.sign, {required this.lang});
  final Sign sign;
  final String lang;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () {
          VoiceService.instance.speakSign(sign);
          ConversationService.instance.add(ConversationMessage.sign(sign, fromPhrasebook: true));
          ScaffoldMessenger.of(context)
            ..hideCurrentSnackBar()
            ..showSnackBar(
              SnackBar(
                content: Text('"${sign.text(lang)}" added to the conversation'),
                duration: const Duration(seconds: 1),
                behavior: SnackBarBehavior.floating,
              ),
            );
        },
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              SignGlyph(sign, size: 56),
              const SizedBox(height: 10),
              Text(
                sign.en,
                textAlign: TextAlign.center,
                style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800),
              ),
              Text(
                sign.ar,
                textAlign: TextAlign.center,
                style: theme.textTheme.bodyMedium?.copyWith(color: theme.colorScheme.onSurfaceVariant),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
