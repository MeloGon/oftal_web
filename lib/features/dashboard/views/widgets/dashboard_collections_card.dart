import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:oftal_web/core/theme/theme.dart';
import 'package:oftal_web/features/dashboard/views/widgets/dashboard_formatters.dart';
import 'package:oftal_web/router/router_name.dart';
import 'package:oftal_web/shared/models/shared_models.dart';
import 'package:oftal_web/shared/ui/ui.dart';
import 'package:shadcn_ui/shadcn_ui.dart';

class DashboardCollectionsCard extends StatelessWidget {
  const DashboardCollectionsCard({
    super.key,
    required this.summary,
    required this.wide,
    required this.onPay,
  });

  final DashboardSummaryModel summary;
  final bool wide;
  final ValueChanged<SalesModel> onPay;

  static String _ageLabel(int? days) => days == null
      ? 'Sin fecha'
      : days == 0
      ? 'Hoy'
      : days == 1
      ? '1 día'
      : '$days días';

  static BadgeTone _ageTone(int? days) => days == null || days > 30
      ? BadgeTone.danger
      : days > 7
      ? BadgeTone.warning
      : BadgeTone.success;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final s = summary;
    if (s.collectionsCount == 0) {
      return const SectionCard(
        title: 'Cobranza',
        child: EmptyStateView(
          icon: LucideIcons.receipt,
          title: 'Sin saldos por cobrar',
          text: 'Todas las ventas que ves aquí están pagadas.',
        ),
      );
    }
    final meta = {
      'recent': ('0 a 7 días', c.success),
      'mid': ('8 a 30 días', c.warning),
      'old': ('Más de 30 días', c.danger),
    };
    int pct(double t) => s.collectionsTotal > 0 ? (t / s.collectionsTotal * 100).round() : 0;

    final buckets = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpace.s4,
      children: [
        ClipRRect(
          borderRadius: AppRadius.full,
          child: Container(
            height: 10,
            color: c.muted,
            child: Row(
              children: [
                for (final b in s.buckets)
                  if (b.total > 0)
                    Expanded(
                      flex: (b.total * 100).round().clamp(1, 1 << 30),
                      child: Container(color: meta[b.key]?.$2),
                    ),
              ],
            ),
          ),
        ),
        for (final b in s.buckets)
          Row(
            spacing: 12,
            children: [
              Container(
                width: 10,
                height: 10,
                decoration: BoxDecoration(color: meta[b.key]?.$2, shape: BoxShape.circle),
              ),
              Expanded(
                child: Text.rich(
                  TextSpan(
                    text: meta[b.key]?.$1 ?? b.key,
                    children: [
                      TextSpan(
                        text: ' · ${formatDashboardSalesCount(b.count)}',
                        style: TextStyle(color: c.mutedForeground),
                      ),
                    ],
                  ),
                  style: AppText.bodySm.copyWith(color: c.foreground),
                ),
              ),
              Text('${pct(b.total)}%', style: AppText.bodySm.copyWith(color: c.mutedForeground)),
              SizedBox(
                width: 96,
                child: Text(
                  formatDashboardMoney(b.total),
                  textAlign: TextAlign.right,
                  style: AppText.bodySm.copyWith(fontWeight: FontWeight.w500, color: c.foreground),
                ),
              ),
            ],
          ),
      ],
    );

    final debts = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text('Mayores saldos', style: AppText.label.copyWith(color: c.mutedForeground)),
        const SizedBox(height: AppSpace.s1),
        for (final (i, d) in s.topDebts.indexed)
          Container(
            padding: const EdgeInsets.symmetric(vertical: 10),
            decoration: BoxDecoration(
              border: i == 0 ? null : Border(top: BorderSide(color: c.border)),
            ),
            child: Row(
              spacing: 12,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    spacing: 2,
                    children: [
                      Text(
                        (d.sale.patient ?? '').isEmpty ? 'Sin paciente' : d.sale.patient!,
                        overflow: TextOverflow.ellipsis,
                        style: AppText.body.copyWith(
                          fontWeight: FontWeight.w500,
                          color: c.foreground,
                        ),
                      ),
                      Row(
                        spacing: 8,
                        children: [
                          Text(
                            d.sale.folioSale ?? '',
                            style: AppText.code.copyWith(color: c.mutedForeground),
                          ),
                          AppBadge(_ageLabel(d.days), tone: _ageTone(d.days)),
                        ],
                      ),
                    ],
                  ),
                ),
                Text(
                  formatDashboardMoney(d.sale.rest ?? 0),
                  style: AppText.body.copyWith(fontWeight: FontWeight.w500, color: c.foreground),
                ),
                ShadButton.outline(
                  height: 32,
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  onPressed: () => onPay(d.sale),
                  leading: const Icon(LucideIcons.handCoins, size: 14),
                  child: const Text('Cobrar'),
                ),
              ],
            ),
          ),
        if (s.collectionsCount > s.topDebts.length)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: DashboardLink(
              'Ver las ${s.collectionsCount} ventas con saldo →',
              onTap: () => context.go(RouterName.salesHistory),
            ),
          ),
      ],
    );

    return SectionCard(
      title: 'Cobranza',
      trailing: Text(
        '${formatDashboardMoney(s.collectionsTotal)} por cobrar en ${formatDashboardSalesCount(s.collectionsCount)}',
        style: AppText.bodySm.copyWith(color: c.mutedForeground),
      ),
      child: Padding(
        padding: const EdgeInsets.only(top: 4),
        child: wide
            ? Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: AppSpace.s6,
                children: [
                  Expanded(flex: 2, child: buckets),
                  Expanded(flex: 3, child: debts),
                ],
              )
            : Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: AppSpace.s6,
                children: [buckets, debts],
              ),
      ),
    );
  }
}
