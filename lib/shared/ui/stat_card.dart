// C-10 Stat card
import 'package:flutter/material.dart';
import 'package:oftal_web/core/theme/theme.dart';
import 'package:oftal_web/shared/ui/badge.dart';
import 'package:oftal_web/shared/ui/charts.dart';
import 'package:shadcn_ui/shadcn_ui.dart';

enum StatTone { primary, success, warning, info, danger }

/// KPI con ícono, valor, variación frente al periodo anterior y tendencia.
class StatCard extends StatelessWidget {
  const StatCard({
    super.key,
    required this.label,
    required this.value,
    required this.icon,
    this.tone = StatTone.primary,
    this.caption,
    this.showVariation = false,
    this.variation,
    this.compareLabel = '',
    this.series,
  });

  final String label;
  final String value;
  final IconData icon;
  final StatTone tone;
  final String? caption;
  /// La tarjeta compara contra el periodo anterior (aunque no haya base: "Sin comparación").
  final bool showVariation;
  final ({int percent, int direction})? variation;
  final String compareLabel;
  final List<double>? series;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final (bg, fg) = switch (tone) {
      StatTone.primary => (c.primarySubtle, c.primarySubtleForeground),
      StatTone.success => (c.successSubtle, c.successSubtleForeground),
      StatTone.warning => (c.warningSubtle, c.warningSubtleForeground),
      StatTone.info => (c.infoSubtle, c.infoSubtleForeground),
      StatTone.danger => (c.dangerSubtle, c.dangerSubtleForeground),
    };
    final captionStyle = AppText.caption.copyWith(color: c.mutedForeground);
    final v = variation;
    return Container(
      padding: const EdgeInsets.all(AppSpace.s5),
      decoration: BoxDecoration(
        color: c.card,
        border: Border.all(color: c.border),
        borderRadius: AppRadius.lg,
        boxShadow: AppShadows.sm,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(label, style: AppText.bodySm.copyWith(fontWeight: FontWeight.w500, color: c.mutedForeground)),
              ),
              Container(
                width: 32,
                height: 32,
                decoration: BoxDecoration(color: bg, borderRadius: AppRadius.md),
                child: Icon(icon, size: 16, color: fg),
              ),
            ],
          ),
          const SizedBox(height: AppSpace.s3),
          Text(value, style: AppText.kpi.copyWith(fontSize: 24, fontWeight: FontWeight.w700, color: c.foreground)),
          if (showVariation) ...[
            const SizedBox(height: AppSpace.s1),
            if (v == null)
              Text('Sin comparación $compareLabel', style: captionStyle)
            else
              Wrap(
                spacing: 8,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  AppBadge(
                    '${v.percent}%',
                    tone: v.direction > 0
                        ? BadgeTone.success
                        : v.direction < 0
                        ? BadgeTone.danger
                        : BadgeTone.neutral,
                    icon: v.direction > 0
                        ? LucideIcons.trendingUp
                        : v.direction < 0
                        ? LucideIcons.trendingDown
                        : LucideIcons.minus,
                  ),
                  Text(compareLabel, style: captionStyle),
                ],
              ),
          ],
          if (caption != null) Text(caption!, style: captionStyle),
          if (series != null && series!.length > 1) ...[
            const SizedBox(height: AppSpace.s3),
            Sparkline(series!),
          ],
        ],
      ),
    );
  }
}
