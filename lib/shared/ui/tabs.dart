// C-11 Tabs
import 'package:flutter/material.dart';
import 'package:oftal_web/core/theme/theme.dart';

/// Pestañas con contador y subrayado azul en la activa (`onv-tabs`).
class AppTabs<T> extends StatelessWidget {
  const AppTabs({super.key, required this.tabs, required this.active, required this.onChanged});
  final List<({T value, String label, int? count})> tabs;
  final T active;
  final ValueChanged<T> onChanged;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Container(
      decoration: BoxDecoration(border: Border(bottom: BorderSide(color: c.border))),
      child: Row(
        spacing: 24,
        children: [
          for (final t in tabs)
            MouseRegion(
              cursor: SystemMouseCursors.click,
              child: GestureDetector(
                onTap: () => onChanged(t.value),
                child: Container(
                  height: 40,
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  decoration: BoxDecoration(
                    border: Border(
                      bottom: BorderSide(
                        color: t.value == active ? c.primary : Colors.transparent,
                        width: 2,
                      ),
                    ),
                  ),
                  child: Row(
                    spacing: 6,
                    children: [
                      Text(
                        t.label,
                        style: AppText.bodySm.copyWith(
                          fontWeight: FontWeight.w500,
                          color: t.value == active ? c.foreground : c.mutedForeground,
                        ),
                      ),
                      if (t.count != null)
                        Text(
                          '${t.count}',
                          style: AppText.caption.copyWith(
                            color: (t.value == active ? c.foreground : c.mutedForeground).withValues(alpha: 0.7),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
