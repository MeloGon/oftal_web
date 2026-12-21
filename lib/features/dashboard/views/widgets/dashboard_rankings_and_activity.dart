import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:oftal_web/core/theme/theme.dart';
import 'package:oftal_web/features/dashboard/viewmodels/dashboard_state.dart';
import 'package:oftal_web/features/dashboard/views/widgets/dashboard_formatters.dart';
import 'package:oftal_web/shared/models/shared_models.dart';
import 'package:oftal_web/shared/ui/ui.dart';
import 'package:shadcn_ui/shadcn_ui.dart';

class DashboardTopProductsCard extends StatelessWidget {
  const DashboardTopProductsCard({
    super.key,
    required this.summary,
    required this.brands,
    required this.onMode,
  });

  final DashboardSummaryModel summary;
  final bool brands;
  final ValueChanged<bool> onMode;

  @override
  Widget build(BuildContext context) {
    final list = brands ? summary.topBrands : summary.topModels;
    return SectionCard(
      title: 'Más vendido de ${formatDashboardMonthName(summary.today)}',
      trailing: Segmented<bool>(
        options: const [(false, 'Armazones'), (true, 'Marcas')],
        value: brands,
        onChanged: onMode,
      ),
      child: Padding(
        padding: const EdgeInsets.only(top: 4),
        child: list.isEmpty
            ? const EmptyStateView(
                icon: LucideIcons.scanEye,
                title: 'Aún no hay armazones vendidos',
                text: 'Cuando se venda un armazón este mes, aparecerá aquí.',
              )
            : RankBars(
                items: [
                  for (final p in list)
                    (
                      label: p.label,
                      value: p.units.toDouble(),
                      valueLabel: '${p.units} ${p.units == 1 ? 'unidad' : 'unidades'}',
                      hint: formatDashboardMoney(p.total),
                    ),
                ],
              ),
      ),
    );
  }
}

class DashboardSellerRankingCard extends StatelessWidget {
  const DashboardSellerRankingCard({super.key, required this.summary});
  final DashboardSummaryModel summary;

  @override
  Widget build(BuildContext context) {
    final sellers = summary.sellerRanking!;
    return SectionCard(
      title: 'Vendedores de ${formatDashboardMonthName(summary.today)}',
      child: Padding(
        padding: const EdgeInsets.only(top: 4),
        child: sellers.isEmpty
            ? const EmptyStateView(
                icon: LucideIcons.shoppingCart,
                title: 'Aún no hay ventas este mes',
                text: 'El ranking aparece con la primera venta del mes.',
              )
            : RankBars(
                avatars: true,
                items: [
                  for (final v in sellers)
                    (
                      label: v.label,
                      value: v.total,
                      valueLabel: formatDashboardMoney(v.total),
                      hint: formatDashboardSalesCount(v.count),
                    ),
                ],
              ),
      ),
    );
  }
}

class DashboardActivityCard extends StatelessWidget {
  const DashboardActivityCard({super.key, required this.state});
  final DashboardState state;

  static String _describe(ActivityEntry e) {
    String text(String k) => e.detail[k] is String ? e.detail[k] as String : '';
    final folio = text('folio').isNotEmpty ? text('folio') : e.entityId;
    switch (e.action) {
      case 'create_sale':
        final actor = text('creado_por_nombre').isNotEmpty ? text('creado_por_nombre') : e.userEmail;
        final seller = text('vendedor');
        return '$actor registró la venta $folio${seller.isNotEmpty ? ' (vendedor: $seller)' : ''}';
      case 'delete_sale':
        return '${e.userEmail} eliminó la venta $folio';
      case 'change_date':
        return '${e.userEmail} cambió la fecha de la venta ${e.entityId}';
      case 'register_payment':
        final amount = (e.detail['monto'] as num?)?.toDouble();
        return '${e.userEmail} registró un pago${amount != null ? ' de ${formatDashboardMoney(amount)}' : ''} en la venta ${e.entityId}';
      case 'delete_patient':
        return '${e.userEmail} eliminó un paciente';
      case 'archive_patient':
        return '${e.userEmail} archivó un paciente';
      case 'restore_patient':
        return '${e.userEmail} restauró un paciente';
      default:
        return '${e.userEmail} · ${e.action}';
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final fmt = DateFormat('dd/MM/yyyy HH:mm');
    final Widget body;
    if (state.activityError != null) {
      body = Text(
        state.activityError!,
        style: AppText.bodySm.copyWith(color: c.dangerSubtleForeground),
      );
    } else if (!state.activityLoaded) {
      body = const Column(
        spacing: 12,
        children: [Skeleton(height: 16), Skeleton(height: 16), Skeleton(height: 16)],
      );
    } else if (state.activity.isEmpty) {
      body = Text(
        'Todavía no hay actividad registrada.',
        style: AppText.bodySm.copyWith(color: c.mutedForeground),
      );
    } else {
      body = Column(
        children: [
          for (final (i, a) in state.activity.indexed)
            Container(
              padding: const EdgeInsets.symmetric(vertical: 8),
              decoration: BoxDecoration(
                border: i == 0 ? null : Border(top: BorderSide(color: c.border)),
              ),
              child: Row(
                spacing: 16,
                children: [
                  Expanded(
                    child: Text(_describe(a), style: AppText.bodySm.copyWith(color: c.foreground)),
                  ),
                  Text(
                    fmt.format(a.createdAt),
                    style: AppText.caption.copyWith(color: c.mutedForeground),
                  ),
                ],
              ),
            ),
        ],
      );
    }
    return SectionCard(title: 'Actividad reciente', titleIcon: LucideIcons.shieldCheck, child: body);
  }
}
