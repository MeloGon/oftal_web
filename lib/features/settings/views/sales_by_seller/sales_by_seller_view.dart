import 'package:flutter/material.dart';
import 'package:oftal_web/shared/providers/providers.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:oftal_web/core/data/datasources/remote/sales_by_seller_remote_datasource.dart';
import 'package:oftal_web/core/theme/theme.dart';
import 'package:oftal_web/features/sales_history/views/dialogs/sale_details_dialog.dart';
import 'package:oftal_web/features/sales_history/views/dialogs/sale_status.dart';
import 'package:oftal_web/features/settings/viewmodels/sales_by_seller_provider.dart';
import 'package:oftal_web/router/router_name.dart';
import 'package:oftal_web/shared/extensions/extensions.dart';
import 'package:oftal_web/shared/ui/ui.dart';
import 'package:shadcn_ui/shadcn_ui.dart';

const monthNames = ['Enero', 'Febrero', 'Marzo', 'Abril', 'Mayo', 'Junio', 'Julio', 'Agosto', 'Septiembre', 'Octubre', 'Noviembre', 'Diciembre'];

String monthLabel(DateTime m) => '${monthNames[m.month - 1]} ${m.year}';

/// Ventas por vendedor: resumen del mes (= `sales-by-seller.page` de Angular).
class SalesBySellerView extends ConsumerWidget {
  const SalesBySellerView({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final st = ref.watch(salesBySellerProvider);
    final n = ref.read(salesBySellerProvider.notifier);
    final c = context.colors;
    final padding = MediaQuery.sizeOf(context).width >= 768 ? 24.0 : 16.0;
    final wide = MediaQuery.sizeOf(context).width >= 900;
    final now = DateTime.now();

    Widget labeled(String label, double width, Widget field) => SizedBox(
      width: width,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 6,
        children: [Text(label, style: AppText.label.copyWith(color: c.foreground)), field],
      ),
    );

    final filters = SectionCard(
      padding: const EdgeInsets.all(AppSpace.s4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Expanded(
            child: Wrap(
              spacing: 12,
              runSpacing: 12,
              children: [
                labeled(
                  'Mes',
                  140,
                  ShadSelect<int>(
                    initialValue: st.month.month,
                    selectedOptionBuilder: (context, v) => Text(monthNames[v - 1]),
                    onChanged: (v) => v == null ? null : n.setMonth(DateTime(st.month.year, v)),
                    options: [for (var i = 1; i <= 12; i++) ShadOption(value: i, child: Text(monthNames[i - 1]))],
                  ),
                ),
                labeled(
                  'Año',
                  100,
                  ShadSelect<int>(
                    initialValue: st.month.year,
                    selectedOptionBuilder: (context, v) => Text('$v'),
                    onChanged: (v) => v == null ? null : n.setMonth(DateTime(v, st.month.month)),
                    options: [for (var y = now.year; y >= now.year - 5; y--) ShadOption(value: y, child: Text('$y'))],
                  ),
                ),
                labeled(
                  'Sucursal',
                  224,
                  ShadSelect<String>(
                    initialValue: st.branch ?? '',
                    selectedOptionBuilder: (context, v) => Text(v.isEmpty ? 'Todas las sucursales' : v),
                    onChanged: (v) => n.setBranch(v == null || v.isEmpty ? null : v),
                    options: [
                      const ShadOption(value: '', child: Text('Todas las sucursales')),
                      for (final b in ref.watch(branchNamesProvider)) ShadOption(value: b, child: Text(b)),
                    ],
                  ),
                ),
              ],
            ),
          ),
          ShadButton.outline(
            enabled: st.sellers.isNotEmpty,
            onPressed: st.sellers.isEmpty ? null : () => showAppDialog<void>(context, (_) => _Commissions(sellers: st.sellers)),
            leading: const Icon(LucideIcons.calculator, size: 16),
            child: const Text('Calcular comisiones'),
          ),
        ],
      ),
    );

    final kpis = [
      StatCard(label: 'Total vendido', value: st.total.toCurrency(), icon: LucideIcons.banknote),
      StatCard(label: 'Saldo pendiente', value: st.rest.toCurrency(), icon: LucideIcons.handCoins, tone: StatTone.warning),
      StatCard(label: 'Vendedores con ventas', value: '${st.sellers.length}', icon: LucideIcons.users, tone: StatTone.success),
    ];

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
              if (st.error != null) FormError(st.error!),
              if (st.loaded && st.sellers.isEmpty && st.error == null)
                const SectionCard(
                  padding: EdgeInsets.zero,
                  child: EmptyStateView(icon: LucideIcons.users, title: 'Sin ventas en este período', text: 'No hay ventas en el mes y la sucursal elegidos.'),
                )
              else
                AppTable(
                  busy: st.loading && st.loaded,
                  columns: const [
                    AppColumn('Vendedor', flex: 3),
                    AppColumn('Ventas', flex: 2, alignEnd: true),
                    AppColumn('Total vendido', flex: 3, alignEnd: true),
                    AppColumn('A cuenta', flex: 3, alignEnd: true),
                    AppColumn('Saldo pendiente', flex: 3, alignEnd: true),
                  ],
                  rows: !st.loaded
                      ? [for (var i = 0; i < 3; i++) const [Skeleton(width: 120, height: 12), Skeleton(width: 40, height: 12), Skeleton(width: 80, height: 12), Skeleton(width: 80, height: 12), Skeleton(width: 80, height: 12)]]
                      : [
                          for (final s in st.sellers)
                            [
                              MouseRegion(
                                cursor: SystemMouseCursors.click,
                                child: GestureDetector(
                                  onTap: () => context.go('${RouterName.salesBySeller}/${Uri.encodeComponent(s.name)}'),
                                  child: Text(s.name, style: TextStyle(fontWeight: FontWeight.w500, color: c.primary)),
                                ),
                              ),
                              Text('${s.salesCount}'),
                              Text(s.total.toCurrency(), style: const TextStyle(fontWeight: FontWeight.w600)),
                              Text(s.account.toCurrency(), style: TextStyle(color: c.mutedForeground)),
                              Text(s.rest.toCurrency(), style: TextStyle(fontWeight: FontWeight.w600, color: s.rest > 0 ? c.danger : null)),
                            ],
                        ],
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Commissions extends StatefulWidget {
  const _Commissions({required this.sellers});
  final List<SellerAggregate> sellers;

  @override
  State<_Commissions> createState() => _CommissionsState();
}

class _CommissionsState extends State<_Commissions> {
  final _pct = TextEditingController();

  @override
  void dispose() {
    _pct.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final pct = double.tryParse(_pct.text);
    double? commission(double total) => pct != null && pct > 0 ? total * pct / 100 : null;
    final grand = widget.sellers.fold(0.0, (s, e) => s + (commission(e.total) ?? 0));
    final cell = AppText.bodySm.copyWith(color: c.foreground);
    return AppDialogFrame(
      width: 480,
      title: 'Cálculo de comisiones',
      description: 'Un porcentaje sobre el total vendido del período, solo para simular.',
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 16,
        children: [
          ShadInputFormField(
            label: const Text('Porcentaje'),
            placeholder: const Text('Ej. 1.2'),
            controller: _pct,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[0-9.]'))],
            onChanged: (_) => setState(() {}),
          ),
          Container(
            clipBehavior: Clip.antiAlias,
            decoration: BoxDecoration(border: Border.all(color: c.border), borderRadius: AppRadius.lg),
            child: Table(
              columnWidths: const {0: FlexColumnWidth(2)},
              children: [
                TableRow(
                  decoration: BoxDecoration(color: c.muted.withValues(alpha: 0.5)),
                  children: [
                    for (final (i, h) in ['Vendedor', 'Total vendido', 'Comisión'].indexed)
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                        child: Text(h, textAlign: i == 0 ? TextAlign.left : TextAlign.right, style: cell.copyWith(fontWeight: FontWeight.w500)),
                      ),
                  ],
                ),
                for (final s in widget.sellers)
                  TableRow(
                    decoration: BoxDecoration(border: Border(top: BorderSide(color: c.border))),
                    children: [
                      Padding(padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8), child: Text(s.name, style: cell)),
                      Padding(padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8), child: Text(s.total.toCurrency(), textAlign: TextAlign.right, style: cell)),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                        child: Text(commission(s.total)?.toCurrency() ?? '—', textAlign: TextAlign.right, style: cell.copyWith(fontWeight: FontWeight.w600)),
                      ),
                    ],
                  ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(color: c.successSubtle, borderRadius: AppRadius.md),
            child: Row(
              children: [
                Expanded(child: Text('Total de comisiones', style: AppText.body.copyWith(fontWeight: FontWeight.w500, color: c.successSubtleForeground))),
                Text(grand.toCurrency(), style: AppText.body.copyWith(fontWeight: FontWeight.w700, color: c.successSubtleForeground)),
              ],
            ),
          ),
        ],
      ),
      actions: [ShadButton(onPressed: () => Navigator.of(context).pop(), child: const Text('Cerrar'))],
    );
  }
}

/// Ventas de un vendedor (= `seller-sales.page` de Angular).
class SellerSalesView extends ConsumerWidget {
  const SellerSalesView({super.key, required this.sellerName});
  final String sellerName;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final st = ref.watch(sellerSalesProvider(sellerName));
    final n = ref.read(sellerSalesProvider(sellerName).notifier);
    final month = ref.watch(salesBySellerProvider).month;
    final c = context.colors;
    final d = st.detail;
    final count = d?.totalCount ?? 0;
    final padding = MediaQuery.sizeOf(context).width >= 768 ? 24.0 : 16.0;

    Widget figure(String label, double v, {bool danger = false}) => Column(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Text(label, style: AppText.caption.copyWith(color: c.mutedForeground)),
        Text(v.toCurrency(), style: AppText.total.copyWith(fontSize: 20, fontWeight: FontWeight.w700, color: danger && v > 0 ? c.danger : c.foreground)),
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
              Align(
                alignment: Alignment.centerLeft,
                child: ShadButton.link(
                  padding: EdgeInsets.zero,
                  foregroundColor: c.mutedForeground,
                  hoverForegroundColor: c.foreground,
                  onPressed: () => context.go(RouterName.salesBySeller),
                  leading: const Icon(LucideIcons.arrowLeft, size: 15),
                  child: Text('Ventas por vendedor', style: AppText.bodySm.copyWith(fontWeight: FontWeight.w500)),
                ),
              ),
              SectionCard(
                padding: const EdgeInsets.all(AppSpace.s5),
                child: Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: 16,
                  runSpacing: 16,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(sellerName, style: AppText.heading.copyWith(color: c.foreground)),
                        Text('${monthLabel(month)} · $count venta${count == 1 ? '' : 's'}', style: AppText.bodySm.copyWith(color: c.mutedForeground)),
                      ],
                    ),
                    Wrap(
                      spacing: 16,
                      children: [figure('Total vendido', d?.total ?? 0), figure('A cuenta', d?.account ?? 0), figure('Saldo pendiente', d?.rest ?? 0, danger: true)],
                    ),
                  ],
                ),
              ),
              if (st.error != null) FormError(st.error!),
              if (st.loaded && count == 0 && st.error == null)
                const SectionCard(
                  padding: EdgeInsets.zero,
                  child: EmptyStateView(icon: LucideIcons.receipt, title: 'Sin ventas en este período', text: 'Este vendedor no tiene ventas en el mes y la sucursal elegidos.'),
                )
              else
                AppTable(
                  busy: st.loading && st.loaded,
                  columns: const [
                    AppColumn('Folio', flex: 2),
                    AppColumn('Paciente', flex: 4),
                    AppColumn('Fecha', flex: 2),
                    AppColumn('Total', flex: 2, alignEnd: true),
                    AppColumn('A cuenta', flex: 2, alignEnd: true),
                    AppColumn('Saldo', flex: 2, alignEnd: true),
                  ],
                  rows: !st.loaded
                      ? [for (var i = 0; i < 6; i++) const [Skeleton(width: 80, height: 12), Skeleton(width: 144, height: 12), Skeleton(width: 80, height: 12), Skeleton(width: 64, height: 12), Skeleton(width: 64, height: 12), Skeleton(width: 64, height: 12)]]
                      : [
                          for (final s in d!.sales)
                            [
                              MouseRegion(
                                cursor: SystemMouseCursors.click,
                                child: GestureDetector(
                                  onTap: () => showSaleDetailsDialog(context, s),
                                  child: Text((s.folioSale ?? '').isEmpty ? '—' : s.folioSale!, style: AppText.code.copyWith(fontSize: 14, color: c.primary)),
                                ),
                              ),
                              Text((s.patient ?? '').isEmpty ? '—' : s.patient!, overflow: TextOverflow.ellipsis),
                              Text(ddmmyyyy(s.updatedDate)),
                              Text((s.totalWithDiscount ?? 0).toCurrency(), style: const TextStyle(fontWeight: FontWeight.w600)),
                              Text((s.account ?? 0).toCurrency(), style: TextStyle(color: c.mutedForeground)),
                              Text((s.rest ?? 0).toCurrency(), style: TextStyle(fontWeight: (s.rest ?? 0) > 0 ? FontWeight.w600 : null, color: (s.rest ?? 0) > 0 ? c.danger : null)),
                            ],
                        ],
                  footer: st.loaded ? Paginator(page: st.page, pageSize: st.pageSize, total: count, onPage: n.goToPage, onPageSize: n.changePageSize) : null,
                ),
            ],
          ),
        ),
      ),
    );
  }
}
