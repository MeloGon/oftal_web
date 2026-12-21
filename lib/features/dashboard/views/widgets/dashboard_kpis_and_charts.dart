import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:oftal_web/core/enums/enums.dart';
import 'package:oftal_web/core/theme/theme.dart';
import 'package:oftal_web/features/dashboard/views/widgets/dashboard_formatters.dart';
import 'package:oftal_web/shared/models/shared_models.dart';
import 'package:oftal_web/shared/ui/ui.dart';
import 'package:shadcn_ui/shadcn_ui.dart';

class DashboardKpis extends StatelessWidget {
  const DashboardKpis({super.key, required this.summary});
  final DashboardSummaryModel summary;

  @override
  Widget build(BuildContext context) {
    final s = summary;
    final p = s.period;
    final cards = <Widget>[
      StatCard(
        label: 'Mis ventas',
        value: formatDashboardMoney(s.mySales.total),
        icon: LucideIcons.shoppingCart,
        caption: '${formatDashboardSalesCount(s.mySales.count)} a tu nombre ${p.noun}',
        showVariation: true,
        variation: s.mySales.variation,
        compareLabel: p.compareLabel,
        series: s.mySales.series,
      ),
      if (s.income != null)
        StatCard(
          label: 'Ingresos',
          value: formatDashboardMoney(s.income!.total),
          icon: LucideIcons.handCoins,
          tone: StatTone.success,
          caption: 'Pagos cobrados ${p.noun}',
          showVariation: true,
          variation: s.income!.variation,
          compareLabel: p.compareLabel,
          series: s.income!.series,
        ),
      // Fotos de hoy: no cambian con el periodo, así que no llevan variación.
      StatCard(
        label: 'Saldo por cobrar',
        value: formatDashboardMoney(s.receivable),
        icon: LucideIcons.receipt,
        tone: StatTone.warning,
        caption: 'En las ventas que ves aquí',
      ),
      StatCard(
        label: 'Pacientes',
        value: '${s.patients}',
        icon: LucideIcons.users,
        tone: StatTone.info,
        caption: s.scope == 'all' && s.branch == null
            ? 'En todas las sucursales'
            : 'En la sucursal',
      ),
    ];
    return LayoutBuilder(
      builder: (context, box) {
        const gap = 12.0;
        final cols = ((box.maxWidth + gap) / (220 + gap)).floor().clamp(1, cards.length);
        final rows = <Widget>[];
        for (var i = 0; i < cards.length; i += cols) {
          final slice = cards.sublist(i, (i + cols).clamp(0, cards.length));
          rows.add(
            IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: gap,
                children: [
                  for (final card in slice) Expanded(child: card),
                  for (var k = slice.length; k < cols; k++) const Expanded(child: SizedBox()),
                ],
              ),
            ),
          );
        }
        return Column(spacing: gap, children: rows);
      },
    );
  }
}

class DashboardSalesChart extends StatelessWidget {
  const DashboardSalesChart({super.key, required this.summary});
  final DashboardSummaryModel summary;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final days = summary.salesByDay;
    final count = days.fold(0, (a, d) => a + d.count);
    final total = days.fold(0.0, (a, d) => a + d.total);
    final dayFmt = DateFormat('EEE d', 'es');
    final bars = [
      for (final (i, d) in days.indexed)
        (
          label: i == days.length - 1
              ? 'Hoy'
              : days.length > 7
              ? '${int.parse(d.date.substring(8))}'
              : dayFmt.format(DateTime.parse(d.date)).replaceAll('.', ''),
          value: d.total,
        ),
    ];
    return RepaintBoundary(
      child: SectionCard(
        title: summary.period == DashboardPeriod.month
            ? 'Ventas del mes'
            : 'Ventas de los últimos 7 días',
        trailing: Text(
          '${formatDashboardSalesCount(count)} · ${formatDashboardMoney(total)}',
          style: AppText.bodySm.copyWith(color: c.mutedForeground),
        ),
        child: BarChart(data: bars, format: formatDashboardMoney),
      ),
    );
  }
}

class DashboardPaymentMethodsCard extends StatelessWidget {
  const DashboardPaymentMethodsCard({super.key, required this.summary});
  final DashboardSummaryModel summary;

  @override
  Widget build(BuildContext context) {
    final methods = summary.paymentMethods!;
    String label(String m) => PaymentMethodEnum.values
        .firstWhere((e) => e.value == m, orElse: () => PaymentMethodEnum.otro)
        .label;
    return RepaintBoundary(
      child: SectionCard(
        title: 'Métodos de pago ${summary.period.of}',
        child: methods.isEmpty
            ? EmptyStateView(
                icon: LucideIcons.handCoins,
                title: 'Sin pagos ${summary.period.noun}',
                text: 'Aquí verás cómo te pagan cuando se cobre.',
              )
            : DonutChart(
                format: formatDashboardMoney,
                slices: [
                  for (final m in methods) (label: label(m.label), value: m.total, color: null),
                ],
              ),
      ),
    );
  }
}

class DashboardExpensesMonthCard extends StatelessWidget {
  const DashboardExpensesMonthCard({super.key, required this.summary});
  final DashboardSummaryModel summary;

  static Color? _hex(String? hex) {
    final v = int.tryParse((hex ?? '').replaceFirst('#', ''), radix: 16);
    return v == null ? null : Color(0xFF000000 | v);
  }

  @override
  Widget build(BuildContext context) {
    final list = summary.expensesMonth!;
    return RepaintBoundary(
      child: SectionCard(
        title: 'Egresos del mes por categoría',
        child: list.isEmpty
            ? const EmptyStateView(
                icon: LucideIcons.wallet,
                title: 'Sin egresos este mes',
                text: 'Los gastos que registres en Egresos aparecen aquí.',
              )
            : DonutChart(
                format: formatDashboardMoney,
                slices: [
                  for (final e in list) (label: e.label, value: e.total, color: _hex(e.color)),
                ],
              ),
      ),
    );
  }
}
