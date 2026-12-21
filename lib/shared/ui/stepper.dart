// C-17 Stepper
import 'package:flutter/material.dart';
import 'package:oftal_web/core/theme/theme.dart';
import 'package:shadcn_ui/shadcn_ui.dart';

enum AppStepState { upcoming, current, complete }

typedef StepItem = ({String label, String hint, AppStepState state});

/// Pasos numerados unidos por una línea; un paso completo se puede volver a abrir.
class AppStepper extends StatelessWidget {
  const AppStepper({super.key, required this.steps, required this.onStep});
  final List<StepItem> steps;
  final ValueChanged<int> onStep;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final wide = MediaQuery.sizeOf(context).width >= 640;
    final current = steps.indexWhere((s) => s.state == AppStepState.current);

    Widget dot(int i, AppStepState st) {
      final (bg, border, fg) = switch (st) {
        AppStepState.upcoming => (null, Border.all(color: c.input), c.mutedForeground),
        AppStepState.current => (c.primarySubtle, Border.all(color: c.primary, width: 2), c.primarySubtleForeground),
        AppStepState.complete => (c.primary, null, c.primaryForeground),
      };
      return Container(
        width: 32,
        height: 32,
        alignment: Alignment.center,
        decoration: BoxDecoration(color: bg, border: border, shape: BoxShape.circle),
        child: st == AppStepState.complete
            ? Icon(LucideIcons.check, size: 15, color: fg)
            : Text('${i + 1}', style: AppText.label.copyWith(fontWeight: FontWeight.w600, color: fg)),
      );
    }

    final row = Row(
      children: [
        for (final (i, s) in steps.indexed) ...[
          MouseRegion(
            cursor: s.state == AppStepState.complete ? SystemMouseCursors.click : MouseCursor.defer,
            child: GestureDetector(
              onTap: s.state == AppStepState.complete ? () => onStep(i) : null,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                spacing: 10,
                children: [
                  dot(i, s.state),
                  if (wide)
                    ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 200),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            s.label,
                            style: AppText.body.copyWith(
                              fontWeight: s.state == AppStepState.current ? FontWeight.w600 : FontWeight.w500,
                              color: c.foreground,
                            ),
                          ),
                          Text(
                            s.hint,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppText.caption.copyWith(fontWeight: FontWeight.w400, color: c.mutedForeground),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ),
          ),
          if (i < steps.length - 1)
            Expanded(
              child: Container(
                height: 1,
                margin: const EdgeInsets.symmetric(horizontal: 8),
                color: s.state == AppStepState.complete ? c.primary : c.border,
              ),
            ),
        ],
      ],
    );
    if (wide || current < 0) return row;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        row,
        const SizedBox(height: 8),
        Text(
          'Paso ${current + 1} de ${steps.length} · ${steps[current].hint}',
          style: AppText.bodySm.copyWith(color: c.mutedForeground),
        ),
      ],
    );
  }
}
