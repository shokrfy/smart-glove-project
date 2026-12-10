import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../services/glove_service.dart';
import 'connect_sheet.dart';

class GloveStatusChip extends StatelessWidget {
  const GloveStatusChip({super.key});

  @override
  Widget build(BuildContext context) {
    final glove = context.watch<GloveService>();
    final scheme = Theme.of(context).colorScheme;

    final (String label, Color color, bool busy) = switch (glove.status) {
      GloveStatus.connected => ('Glove connected', const Color(0xFF16A34A), false),
      GloveStatus.demo => ('Demo mode', const Color(0xFFD97706), false),
      GloveStatus.scanning => ('Searching...', scheme.primary, true),
      GloveStatus.connecting => ('Connecting...', scheme.primary, true),
      GloveStatus.pairing => ('Enter passkey', scheme.primary, true),
      GloveStatus.disconnected => ('Connect glove', scheme.outline, false),
    };

    return ActionChip(
      onPressed: () => showConnectSheet(context),
      avatar:
          busy
              ? SizedBox(width: 14, height: 14, child: CircularProgressIndicator(strokeWidth: 2, color: color))
              : Icon(Icons.circle, size: 12, color: color),
      label: Text(label),
      shape: StadiumBorder(side: BorderSide(color: color.withValues(alpha: 0.4))),
    );
  }
}
