import 'package:flutter/material.dart';

import '../../core/sign_vocabulary.dart';

/// The hand shape for a sign: a photo from assets/signs/ if one was added,
/// otherwise the sign's emoji.
class SignGlyph extends StatelessWidget {
  const SignGlyph(this.sign, {super.key, this.size = 40});
  final Sign sign;
  final double size;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: Image.asset(
        sign.imageAsset,
        fit: BoxFit.contain,
        errorBuilder:
            (context, error, stack) =>
                Center(child: Text(sign.emoji, style: TextStyle(fontSize: size * 0.78, height: 1))),
      ),
    );
  }
}

/// A small card with the hand shape and the word underneath, used to show
/// the hearing person's sentence in signs.
class SignChip extends StatelessWidget {
  const SignChip(this.sign, {super.key, required this.languageCode, this.onTap});
  final Sign sign;
  final String languageCode;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Material(
      color: theme.colorScheme.surface,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Container(
          width: 92,
          padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 6),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: theme.colorScheme.outlineVariant),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              SignGlyph(sign, size: 44),
              const SizedBox(height: 6),
              Text(
                sign.text(languageCode),
                textAlign: TextAlign.center,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.labelLarge?.copyWith(fontWeight: FontWeight.w700),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
