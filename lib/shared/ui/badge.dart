// C-12 Badge
import 'package:flutter/material.dart';
import 'package:oftal_web/core/theme/theme.dart';

enum BadgeTone { neutral, primary, success, warning, info, danger, outline }

/// Fondo y texto de cada tono (también lo usa el ícono de estado del historial).
(Color bg, Color fg) badgeColors(BuildContext context, BadgeTone tone) {
  final c = context.colors;
  return switch (tone) {
    BadgeTone.neutral => (c.muted, c.mutedForeground),
    BadgeTone.primary => (c.primarySubtle, c.primarySubtleForeground),
    BadgeTone.success => (c.successSubtle, c.successSubtleForeground),
    BadgeTone.warning => (c.warningSubtle, c.warningSubtleForeground),
    BadgeTone.info => (c.infoSubtle, c.infoSubtleForeground),
    BadgeTone.danger => (c.dangerSubtle, c.dangerSubtleForeground),
    BadgeTone.outline => (Colors.transparent, c.foreground),
  };
}

/// Etiqueta corta de estado; nunca es interactiva. Con [label] muestra "etiqueta valor":
/// la etiqueta tenue y el valor en negrita (`<onv-badge label="Sucursal">` en Angular).
class AppBadge extends StatelessWidget {
  const AppBadge(this.text, {super.key, this.tone = BadgeTone.neutral, this.icon, this.label});

  final String text;
  final BadgeTone tone;
  final IconData? icon;
  final String? label;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final (bg, fg) = badgeColors(context, tone);
    final style = AppText.caption.copyWith(color: fg, height: 1);
    return Container(
      height: 22,
      padding: const EdgeInsets.symmetric(horizontal: 8),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: AppRadius.full,
        border: tone == BadgeTone.outline ? Border.all(color: c.borderStrong) : null,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 12, color: fg),
            const SizedBox(width: 4),
          ],
          Text.rich(
            TextSpan(
              children: [
                if (label != null)
                  TextSpan(
                    text: '$label ',
                    style: style.copyWith(color: fg.withValues(alpha: 0.7)),
                  ),
                TextSpan(
                  text: text,
                  style: label == null ? style : style.copyWith(fontWeight: FontWeight.w600),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
