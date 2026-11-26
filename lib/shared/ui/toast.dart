// C-16 Toast
import 'package:flutter/material.dart';
import 'package:oftal_web/core/theme/theme.dart';
import 'package:shadcn_ui/shadcn_ui.dart';

enum ToastTone { success, danger, info, warning }

/// Aviso arriba a la derecha (debajo del topbar), igual que `onv-toast-outlet`.
void showToast(
  BuildContext context, {
  required ToastTone tone,
  required String title,
  String? text,
}) {
  final c = context.colors;
  final (bg, fg, icon) = switch (tone) {
    ToastTone.success => (c.successSubtle, c.successSubtleForeground, LucideIcons.check),
    ToastTone.danger => (c.dangerSubtle, c.dangerSubtleForeground, LucideIcons.circleAlert),
    ToastTone.warning => (c.warningSubtle, c.warningSubtleForeground, LucideIcons.triangleAlert),
    ToastTone.info => (c.infoSubtle, c.infoSubtleForeground, LucideIcons.info),
  };
  ShadToaster.of(context).show(
    ShadToast(
      alignment: Alignment.topRight,
      offset: const Offset(16, AppSizes.topbar + 12),
      backgroundColor: c.popover,
      border: ShadBorder.all(color: c.border, radius: AppRadius.lg),
      radius: AppRadius.lg,
      shadows: AppShadows.lg,
      padding: const EdgeInsets.all(12),
      constraints: const BoxConstraints(maxWidth: 360, minWidth: 360),
      title: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 12,
        children: [
          Container(
            width: 24,
            height: 24,
            decoration: BoxDecoration(color: bg, shape: BoxShape.circle),
            child: Icon(icon, size: 14, color: fg),
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: AppText.label.copyWith(fontWeight: FontWeight.w600, height: 20 / 13, color: c.foreground)),
                if (text != null && text.isNotEmpty)
                  Text(text, style: AppText.bodySm.copyWith(color: c.mutedForeground)),
              ],
            ),
          ),
        ],
      ),
    ),
  );
}
