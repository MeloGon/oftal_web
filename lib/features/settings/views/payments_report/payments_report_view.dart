import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:oftal_web/core/enums/enums.dart';
import 'package:oftal_web/core/theme/theme.dart';
import 'package:oftal_web/features/expenses/views/dialogs/category_dialog.dart';
import 'package:oftal_web/features/sales_history/views/dialogs/sale_status.dart';
import 'package:oftal_web/features/settings/viewmodels/payments_report_provider.dart';
import 'package:oftal_web/shared/extensions/extensions.dart';
import 'package:oftal_web/shared/layouts/dashboard/dashboard_nav.dart';
import 'package:oftal_web/shared/models/shared_models.dart';
import 'package:oftal_web/shared/providers/providers.dart';
import 'package:oftal_web/shared/ui/ui.dart';
import 'package:shadcn_ui/shadcn_ui.dart';

const _sectionPageSize = 10;
const _months = ['Enero', 'Febrero', 'Marzo', 'Abril', 'Mayo', 'Junio', 'Julio', 'Agosto', 'Septiembre', 'Octubre', 'Noviembre', 'Diciembre'];

String _methodLabel(String? m) =>
    PaymentMethodEnum.values.where((e) => e.value == m).firstOrNull?.label ?? ((m ?? '').isEmpty ? '—' : m!);

/// Ingresos y egresos por periodo (= `payments-report.page` de Angular).
class PaymentsReportView extends ConsumerStatefulWidget {
  const PaymentsReportView({super.key});

  @override
  ConsumerState<PaymentsReportView> createState() => _PaymentsReportViewState();
}

class _PaymentsReportViewState extends ConsumerState<PaymentsReportView> {
  int _newPage = 1, _balancePage = 1, _expensesPage = 1;

  List<T> _slice<T>(List<T> items, int page) =>
      items.skip((page - 1) * _sectionPageSize).take(_sectionPageSize).toList();

  /// Totales por clave (método o categoría), de mayor a menor.
  List<(String, double)> _group<T>(List<T> items, String Function(T) key, double Function(T) amount) {
    final map = <String, double>{};
    for (final i in items) {
      map[key(i)] = (map[key(i)] ?? 0) + amount(i);
    }
    return map.entries.map((e) => (e.key, e.value)).toList()..sort((a, b) => b.$2.compareTo(a.$2));
  }

  @override
  Widget build(BuildContext context) {
    final st = ref.watch(paymentsReportProvider);
    final n = ref.read(paymentsReportProvider.notifier);
    final c = context.colors;
    final profile = ref.watch(authProvider.select((s) => s.profile));
    final isAdmin = hasRole(profile?.role, 'admin');
    final padding = MediaQuery.sizeOf(context).width >= 768 ? 24.0 : 16.0;
    final wide = MediaQuery.sizeOf(context).width >= 900;

    final newSales = st.payments.where((p) => p.isNewSale).toList();
    final balance = st.payments.where((p) => !p.isNewSale).toList();
    final totalNew = newSales.fold(0.0, (s, p) => s + p.monto);
    final totalBalance = balance.fold(0.0, (s, p) => s + p.monto);
    final totalExpenses = st.expenses.fold(0.0, (s, e) => s + e.monto);
    final income = totalNew + totalBalance;

    Widget labeled(String label, Widget field) => Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 6,
      children: [Text(label, style: AppText.label.copyWith(color: c.foreground)), field],
    );

    final now = DateTime.now();
    final periodFields = switch (st.filter) {
      ReportPeriodFilter.day => [SizedBox(width: 176, child: AppDateField(label: 'Día', value: st.selectedDay, onChanged: n.selectDay))],
      ReportPeriodFilter.month => [
        SizedBox(
          width: 150,
          child: labeled(
            'Mes',
            ShadSelect<int>(
              initialValue: st.selectedMonth.month,
              selectedOptionBuilder: (context, v) => Text(_months[v - 1]),
              onChanged: (v) => v == null ? null : n.selectMonth(DateTime(st.selectedMonth.year, v)),
              options: [for (var i = 1; i <= 12; i++) ShadOption(value: i, child: Text(_months[i - 1]))],
            ),
          ),
        ),
        SizedBox(
          width: 110,
          child: labeled(
            'Año',
            ShadSelect<int>(
              initialValue: st.selectedMonth.year,
              selectedOptionBuilder: (context, v) => Text('$v'),
              onChanged: (v) => v == null ? null : n.selectMonth(DateTime(v, st.selectedMonth.month)),
              options: [for (var y = now.year; y >= now.year - 5; y--) ShadOption(value: y, child: Text('$y'))],
            ),
          ),
        ),
      ],
      ReportPeriodFilter.range => [
        SizedBox(width: 176, child: AppDateField(label: 'Desde', value: st.rangeStart, onChanged: n.selectRangeStart)),
        SizedBox(width: 176, child: AppDateField(label: 'Hasta', value: st.rangeEnd, onChanged: n.selectRangeEnd)),
      ],
    };

    final filters = SectionCard(
      padding: const EdgeInsets.all(AppSpace.s4),
      child: Wrap(
        spacing: 12,
        runSpacing: 12,
        crossAxisAlignment: WrapCrossAlignment.end,
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 6,
            children: [
              Text('Período', style: AppText.label.copyWith(color: c.foreground)),
              Segmented<ReportPeriodFilter>(
              options: [for (final f in ReportPeriodFilter.values) (f, f.label)],
              value: st.filter,
              onChanged: n.selectFilter,
              ),
            ],
          ),
          ...periodFields,
          SizedBox(
            width: 224,
            child: labeled(
              'Sucursal',
              // El supervisor ve solo la suya: el servidor se la impone igual.
              isAdmin
                  ? ShadSelect<String>(
                      initialValue: st.selectedSucursal ?? '',
                      selectedOptionBuilder: (context, v) => Text(v.isEmpty ? 'Todas las sucursales' : v),
                      onChanged: (v) => n.selectSucursal(v == null || v.isEmpty ? null : v),
                      options: [
                        const ShadOption(value: '', child: Text('Todas las sucursales')),
                        for (final b in ref.watch(branchNamesProvider)) ShadOption(value: b, child: Text(b)),
                      ],
                    )
                  : Container(
                      height: AppSizes.controlMd,
                      alignment: Alignment.centerLeft,
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      decoration: BoxDecoration(color: c.muted, border: Border.all(color: c.input), borderRadius: AppRadius.md),
                      child: Text(profile?.branchName ?? '', style: AppText.body.copyWith(color: c.mutedForeground)),
                    ),
            ),
          ),
        ],
      ),
    );

    final kpis = [
      StatCard(label: 'Ingresos', value: income.toCurrency(), icon: LucideIcons.trendingUp, tone: StatTone.success),
      StatCard(label: 'Egresos', value: totalExpenses.toCurrency(), icon: LucideIcons.trendingDown, tone: StatTone.danger),
      StatCard(label: 'Neto', value: (income - totalExpenses).toCurrency(), icon: LucideIcons.scale),
    ];

    Widget section({
      required String title,
      required double total,
      required Color totalColor,
      required List<(String, double)> chips,
      required BadgeTone chipTone,
      required Widget emptyOrTable,
    }) => Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 12,
      children: [
        Row(
          children: [
            Expanded(child: Text(title, style: AppText.heading.copyWith(color: c.foreground))),
            Text(total.toCurrency(), style: AppText.total.copyWith(fontWeight: FontWeight.w700, color: totalColor)),
          ],
        ),
        if (chips.isNotEmpty)
          Wrap(spacing: 8, runSpacing: 8, children: [for (final (k, v) in chips) AppBadge('$k: ${v.toCurrency()}', tone: chipTone)]),
        emptyOrTable,
      ],
    );

    Widget empty(IconData icon, String title, String text) =>
        SectionCard(padding: EdgeInsets.zero, child: EmptyStateView(icon: icon, title: title, text: text));
    final mono = AppText.code.copyWith(color: c.foreground);

    final Widget body = st.isLoading && st.payments.isEmpty && st.expenses.isEmpty
        ? const Column(spacing: 16, children: [Skeleton(height: 160), Skeleton(height: 160)])
        : Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 24,
            children: [
              section(
                title: 'Ingresos por nuevas ventas',
                total: totalNew,
                totalColor: c.success,
                chips: _group<DailyPaymentModel>(newSales, (p) => _methodLabel(p.metodoPago), (p) => p.monto),
                chipTone: BadgeTone.success,
                emptyOrTable: newSales.isEmpty
                    ? empty(LucideIcons.receipt, 'Sin nuevas ventas', 'No hay ingresos por nuevas ventas en este período.')
                    : AppTable(
                        columns: const [AppColumn('Fecha', flex: 2), AppColumn('Paciente', flex: 4), AppColumn('Folio', flex: 2), AppColumn('Método', flex: 2), AppColumn('Monto', flex: 2, alignEnd: true)],
                        rows: [
                          for (final p in _slice(newSales, _newPage))
                            [
                              Text(ddmmyyyy(p.fechaPago)),
                              Text((p.paciente ?? '').isEmpty ? '—' : p.paciente!, overflow: TextOverflow.ellipsis),
                              Text((p.folioRemision ?? '').isEmpty ? '—' : p.folioRemision!, style: mono),
                              Text(_methodLabel(p.metodoPago)),
                              Text(p.monto.toCurrency(), style: const TextStyle(fontWeight: FontWeight.w600)),
                            ],
                        ],
                        footer: Paginator(page: _newPage, pageSize: _sectionPageSize, total: newSales.length, onPage: (p) => setState(() => _newPage = p)),
                      ),
              ),
              section(
                title: 'Ingresos por saldos pagados',
                total: totalBalance,
                totalColor: c.success,
                chips: _group<DailyPaymentModel>(balance, (p) => _methodLabel(p.metodoPago), (p) => p.monto),
                chipTone: BadgeTone.info,
                emptyOrTable: balance.isEmpty
                    ? empty(LucideIcons.receipt, 'Sin saldos pagados', 'No hay abonos sobre ventas existentes en este período.')
                    : AppTable(
                        columns: const [
                          AppColumn('Fecha', flex: 2),
                          AppColumn('Paciente', flex: 4),
                          AppColumn('Folio', flex: 2),
                          AppColumn('Método', flex: 2),
                          AppColumn('Monto', flex: 2, alignEnd: true),
                          AppColumn('Saldo de la venta', flex: 2, alignEnd: true),
                        ],
                        rows: [
                          for (final p in _slice(balance, _balancePage))
                            [
                              Text(ddmmyyyy(p.fechaPago)),
                              Text((p.paciente ?? '').isEmpty ? '—' : p.paciente!, overflow: TextOverflow.ellipsis),
                              Text((p.folioRemision ?? '').isEmpty ? '—' : p.folioRemision!, style: mono),
                              Text(_methodLabel(p.metodoPago)),
                              Text(p.monto.toCurrency(), style: const TextStyle(fontWeight: FontWeight.w600)),
                              Text((p.saldoPendiente ?? 0).toCurrency(), style: TextStyle(color: (p.saldoPendiente ?? 0) > 0 ? c.danger : null)),
                            ],
                        ],
                        footer: Paginator(page: _balancePage, pageSize: _sectionPageSize, total: balance.length, onPage: (p) => setState(() => _balancePage = p)),
                      ),
              ),
              section(
                title: 'Egresos',
                total: totalExpenses,
                totalColor: c.danger,
                chips: _group<ExpenseModel>(st.expenses, (e) => e.categoriaNombre ?? 'Sin categoría', (e) => e.monto),
                chipTone: BadgeTone.danger,
                emptyOrTable: st.expenses.isEmpty
                    ? empty(LucideIcons.banknote, 'Sin egresos', 'No hay egresos registrados en este período.')
                    : AppTable(
                        columns: const [AppColumn('Fecha', flex: 2), AppColumn('Categoría', flex: 3), AppColumn('Descripción', flex: 4), AppColumn('Sucursal', flex: 2), AppColumn('Monto', flex: 2, alignEnd: true)],
                        rows: [
                          for (final e in _slice(st.expenses, _expensesPage))
                            [
                              Text(ddmmyyyy(e.fecha)),
                              Row(
                                spacing: 6,
                                children: [
                                  if ((e.categoriaColor ?? '').isNotEmpty)
                                    Container(width: 8, height: 8, decoration: BoxDecoration(color: hexColor(e.categoriaColor!), shape: BoxShape.circle)),
                                  Flexible(child: Text(e.categoriaNombre ?? 'Sin categoría', overflow: TextOverflow.ellipsis)),
                                ],
                              ),
                              Text(e.descripcion, overflow: TextOverflow.ellipsis),
                              Text((e.sucursal ?? '').isEmpty ? 'Global' : e.sucursal!),
                              Text(e.monto.toCurrency(), style: TextStyle(fontWeight: FontWeight.w600, color: c.danger)),
                            ],
                        ],
                        footer: Paginator(page: _expensesPage, pageSize: _sectionPageSize, total: st.expenses.length, onPage: (p) => setState(() => _expensesPage = p)),
                      ),
              ),
            ],
          );

    return SingleChildScrollView(
      padding: EdgeInsets.all(padding),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: AppSizes.contentMax),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: AppSpace.s4,
            children: [
              filters,
              wide
                  ? IntrinsicHeight(child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, spacing: 12, children: [for (final k in kpis) Expanded(child: k)]))
                  : Column(crossAxisAlignment: CrossAxisAlignment.stretch, spacing: 12, children: kpis),
              body,
            ],
          ),
        ),
      ),
    );
  }
}
