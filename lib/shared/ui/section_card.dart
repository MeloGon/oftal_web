import 'package:flutter/material.dart';
import 'package:oftal_web/core/theme/theme.dart';

/// Tarjeta de sección (`rounded-lg border bg-card p-6 elev-sm` en Angular), con título
/// y una acción opcional a la derecha.
class SectionCard extends StatelessWidget {
  const SectionCard({
    super.key,
    this.title,
    this.titleIcon,
    this.trailing,
    required this.child,
    this.padding = const EdgeInsets.all(AppSpace.s6),
  });

  final String? title;
  final IconData? titleIcon;
  final Widget? trailing;
  final Widget child;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Container(
      padding: padding,
      decoration: BoxDecoration(
        color: c.card,
        border: Border.all(color: c.border),
        borderRadius: AppRadius.lg,
        boxShadow: AppShadows.sm,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          if (title != null) ...[
            Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                if (titleIcon != null) ...[
                  Icon(titleIcon, size: 16, color: c.mutedForeground),
                  const SizedBox(width: AppSpace.s2),
                ],
                Expanded(
                  child: Text(
                    title!,
                    style: AppText.heading.copyWith(color: c.foreground),
                  ),
                ),
                ?trailing,
              ],
            ),
            const SizedBox(height: AppSpace.s3),
          ],
          child,
        ],
      ),
    );
  }
}
