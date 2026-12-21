import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:oftal_web/core/data/providers/infrastructure_providers.dart';
import 'package:oftal_web/core/theme/theme.dart';
import 'package:oftal_web/features/sales_history/viewmodels/sales_history_provider.dart';
import 'package:oftal_web/features/sales_history/viewmodels/sales_history_state.dart';
import 'package:oftal_web/features/sales_history/views/dialogs/change_date_dialog.dart';
import 'package:oftal_web/features/sales_history/views/dialogs/register_payment_dialog.dart';
import 'package:oftal_web/features/sales_history/views/dialogs/sale_details_dialog.dart';
import 'package:oftal_web/features/sales_history/views/widgets/sale_history_tile.dart';
import 'package:oftal_web/shared/extensions/extensions.dart';
import 'package:oftal_web/shared/layouts/dashboard/dashboard_nav.dart';
import 'package:oftal_web/shared/models/shared_models.dart';
import 'package:oftal_web/shared/providers/providers.dart';
import 'package:oftal_web/shared/services/receipt_pdf_service.dart' deferred as receipt_pdf;
import 'package:oftal_web/shared/ui/ui.dart';
import 'package:shadcn_ui/shadcn_ui.dart';

/// Historial de ventas (S-05), igual que `sales-history.page` de Angular.
class SalesHistoryView extends ConsumerStatefulWidget {
  const SalesHistoryView({super.key});

  @override
  ConsumerState<SalesHistoryView> createState() => _SalesHistoryViewState();
}

class _SalesHistoryViewState extends ConsumerState<SalesHistoryView> {
  late final _text = TextEditingController(text: ref.read(salesHistoryProvider).query);

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  SalesHistory get _n => ref.read(salesHistoryProvider.notifier);

  Future<void> _details(SalesModel s) async {
    if (await showSaleDetailsDialog(context, s)) _n.load();
  }

  Future<void> _pay(SalesModel s) async {
    if (await showRegisterPaymentDialog(context, s)) _n.load();
  }

  Future<void> _changeDate(SalesModel s) async {
    if (await showChangeDateDialog(context, s)) _n.load();
  }

  /// Supervisor+ confirma y listo; un vendedor necesita correo y contraseña de un supervisor
  /// (mismo diálogo que descuentos y pacientes). Quién puede lo decide el servidor (`delete-sale`).
  Future<void> _delete(SalesModel s) async {
    final label =
        '${(s.folioSale ?? '').isEmpty ? 'sin folio' : s.folioSale} · ${(s.patient ?? '').isEmpty ? 'sin paciente' : s.patient}';
    const consequences =
        'Se borran sus productos y abonos, los armazones vuelven al stock y queda registrado en Auditoría. No se puede deshacer.';

    if (!hasRole(ref.read(authProvider).profile?.role, 'supervisor')) {
      final ok = await showSupervisorAuthDialog(
        context,
        description: 'Eliminar la venta $label. $consequences',
        confirmLabel: 'Autorizar y eliminar',
        authorize: (email, password) => _n.deleteSale(s.id!, supervisorEmail: email, supervisorPassword: password),
      );
      if (ok && mounted) showToast(context, tone: ToastTone.success, title: 'Venta eliminada', text: label);
      return;
    }

    final ok = await confirmDialog(
      context,
      title: '¿Eliminar esta venta?',
      text: '$label. $consequences',
      confirmLabel: 'Eliminar venta',
    );
    if (!ok || !mounted) return;
    final error = await _n.deleteSale(s.id!);
    if (!mounted) return;
    error == null
        ? showToast(context, tone: ToastTone.success, title: 'Venta eliminada', text: label)
        : showToast(context, tone: ToastTone.danger, title: 'No se pudo eliminar la venta', text: error);
  }

  Future<void> _print(SalesModel s) async {
    final details = await ref.read(saleRepositoryProvider).getSaleDetails(s.id!);
    await details.fold(
      (f) async => showToast(context, tone: ToastTone.danger, title: 'No se pudo generar el recibo', text: f.message),
      (items) async {
        await receipt_pdf.loadLibrary();
        await receipt_pdf.ReceiptPdfService.generateAndDownloadReceipt(sale: s, details: items);
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final st = ref.watch(salesHistoryProvider);
    final c = context.colors;
    final profile = ref.watch(authProvider.select((s) => s.profile));
    final canChangeDate =
        st.changeDateEnabled && profile != null && (profile.role != 'vendedor' || profile.canChangeDate);
    final padding = MediaQuery.sizeOf(context).width >= 768 ? 24.0 : 16.0;
    final wide = MediaQuery.sizeOf(context).width >= 1100;

    Widget labeled(String label, Widget field) => Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 6,
      children: [
        Text(label, style: AppText.label.copyWith(color: c.foreground)),
        field,
      ],
    );

    final searchField = labeled(
      'Buscar',
      ShadInput(
        controller: _text,
        placeholder: const Text('Paciente o folio'),
        leading: Icon(LucideIcons.search, size: 16, color: c.mutedForeground),
        onSubmitted: (_) => _n.search(_text.text),
      ),
    );
    final dateField = SizedBox(
      width: 176,
      child: AppDateField(label: 'Fecha', value: st.date, allowClear: true, onChanged: _n.setDate),
    );
    final branchField = SizedBox(
      width: 224,
      child: labeled(
        'Sucursal',
        ShadSelect<String>(
          // La key reinicia el select cuando "Limpiar" borra el filtro.
          key: ValueKey('branch-${st.branch}'),
          initialValue: st.branch ?? '',
          selectedOptionBuilder: (context, v) => Text(v.isEmpty ? 'Todas las sucursales' : v),
          onChanged: (v) => _n.setBranch(v == null || v.isEmpty ? null : v),
          options: [
            const ShadOption(value: '', child: Text('Todas las sucursales')),
            for (final b in ref.watch(branchNamesProvider)) ShadOption(value: b, child: Text(b)),
          ],
        ),
      ),
    );
    final visibleSellers = st.visibleSellerNames;
    final sellerField = SizedBox(
      width: 244,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 6,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('Vendedor', style: AppText.label.copyWith(color: c.foreground)),
              Row(
                mainAxisSize: MainAxisSize.min,
                spacing: 6,
                children: [
                  Text(
                    'Históricos',
                    style: AppText.caption.copyWith(color: c.mutedForeground),
                  ),
                  Transform.scale(
                    scale: 0.78,
                    alignment: Alignment.centerRight,
                    child: ShadSwitch(
                      value: st.includeHistoricalSellers,
                      onChanged: _n.setIncludeHistoricalSellers,
                    ),
                  ),
                ],
              ),
            ],
          ),
          ShadSelect<String>(
            key: ValueKey('seller-${st.seller}-${st.includeHistoricalSellers}-${visibleSellers.length}'),
            initialValue: st.seller ?? '',
            maxHeight: 320,
            selectedOptionBuilder: (context, v) => Text(v.isEmpty ? 'Todos los vendedores' : v),
            onChanged: (v) => _n.setSeller(v == null || v.isEmpty ? null : v),
            options: [
              const ShadOption(value: '', child: Text('Todos los vendedores')),
              for (final sellerName in visibleSellers)
                ShadOption(value: sellerName, child: Text(sellerName)),
            ],
          ),
        ],
      ),
    );
    final buttons = [
      ShadButton(onPressed: () => _n.search(_text.text), child: const Text('Buscar')),
      ShadButton.outline(
        onPressed: () {
          _text.clear();
          _n.clearFilters();
        },
        child: const Text('Limpiar'),
      ),
    ];

    final filters = SectionCard(
      padding: const EdgeInsets.all(AppSpace.s4),
      child: wide
          ? Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              spacing: 12,
              children: [
                Expanded(child: searchField),
                dateField,
                branchField,
                sellerField,
                ...buttons,
              ],
            )
          : Wrap(
              spacing: 12,
              runSpacing: 12,
              crossAxisAlignment: WrapCrossAlignment.end,
              children: [
                SizedBox(width: double.infinity, child: searchField),
                dateField,
                branchField,
                sellerField,
                ...buttons,
              ],
            ),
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
              Align(
                alignment: Alignment.centerLeft,
                child: Segmented<SaleStatusFilter>(
                  options: [
                    (SaleStatusFilter.all, 'Todas  ${st.counts.all}'),
                    (SaleStatusFilter.balance, 'Con saldo  ${st.counts.balance}'),
                    (SaleStatusFilter.paid, 'Pagadas  ${st.counts.paid}'),
                  ],
                  value: st.status,
                  onChanged: _n.setStatus,
                ),
              ),
              if (st.error != null) FormError(st.error!),
              if (st.loaded && st.items.isEmpty && st.error == null)
                const SectionCard(
                  padding: EdgeInsets.zero,
                  child: EmptyStateView(
                    icon: LucideIcons.receipt,
                    title: 'Sin ventas',
                    text: 'No encontramos ventas con este filtro.',
                  ),
                )
              else
                _SalesList(
                  busy: st.loading && st.loaded,
                  rows: !st.loaded
                      ? [for (var i = 0; i < 6; i++) _SkeletonTile(first: i == 0)]
                      : [
                          for (final (i, s) in st.items.indexed)
                            SaleHistoryTile(
                              sale: s,
                              first: i == 0,
                              onDetails: () => _details(s),
                              onPay: () => _pay(s),
                              menu: [
                                RowMenuItem('Ver detalle', () => _details(s), icon: LucideIcons.eye),
                                RowMenuItem('Imprimir recibo', () => _print(s), icon: LucideIcons.printer),
                                if ((s.rest ?? 0) > 0)
                                  RowMenuItem('Registrar pago', () => _pay(s), icon: LucideIcons.handCoins),
                                if (canChangeDate)
                                  RowMenuItem('Cambiar fecha', () => _changeDate(s), icon: LucideIcons.calendarClock),
                                RowMenuItem(
                                  'Eliminar venta…',
                                  () => _delete(s),
                                  icon: LucideIcons.trash2,
                                  danger: true,
                                  dividerBefore: true,
                                ),
                              ],
                            ),
                        ],
                  summary: st.loaded && st.items.isNotEmpty
                      ? Wrap(
                          spacing: 20,
                          runSpacing: 6,
                          alignment: WrapAlignment.spaceBetween,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            Text(
                              'Total · ${st.items.length} ${st.items.length == 1 ? 'venta' : 'ventas'} de esta página',
                              style: AppText.body.copyWith(fontWeight: FontWeight.w500, color: c.foreground),
                            ),
                            Wrap(
                              spacing: 6,
                              runSpacing: 4,
                              children: [
                                AppBadge(st.pageTotal.toCurrency(), label: 'Total', tone: BadgeTone.outline),
                                AppBadge(st.pageRest.toCurrency(), label: 'Saldo', tone: BadgeTone.warning),
                              ],
                            ),
                          ],
                        )
                      : null,
                  footer: st.loaded
                      ? Paginator(
                          page: st.page,
                          pageSize: st.pageSize,
                          total: st.total,
                          onPage: _n.goToPage,
                          onPageSize: _n.changePageSize,
                        )
                      : null,
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Tarjeta con las filas del historial, el resumen de la página y el paginador
/// (mismo marco que `AppTable`).
class _SalesList extends StatelessWidget {
  const _SalesList({required this.rows, this.summary, this.footer, this.busy = false});
  final List<Widget> rows;
  final Widget? summary;
  final Widget? footer;
  final bool busy;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: c.card,
        border: Border.all(color: c.border),
        borderRadius: AppRadius.lg,
        boxShadow: AppShadows.sm,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AnimatedOpacity(
            duration: const Duration(milliseconds: 140),
            opacity: busy ? 0.6 : 1,
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: rows),
          ),
          if (summary != null)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: AppSpace.s4, vertical: 10),
              decoration: BoxDecoration(
                color: c.muted,
                border: Border(top: BorderSide(color: c.border)),
              ),
              child: summary,
            ),
          if (footer != null)
            DecoratedBox(
              decoration: BoxDecoration(
                border: Border(top: BorderSide(color: c.border)),
              ),
              child: footer,
            ),
        ],
      ),
    );
  }
}

class _SkeletonTile extends StatelessWidget {
  const _SkeletonTile({this.first = false});
  final bool first;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: AppSpace.s4, vertical: 12),
      decoration: BoxDecoration(
        border: first ? null : Border(top: BorderSide(color: context.colors.border)),
      ),
      child: const Row(
        spacing: 14,
        children: [
          Skeleton(width: 38, height: 38),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 6,
              children: [
                Skeleton(width: 220, height: 22),
                Skeleton(width: 180, height: 12),
                Skeleton(width: 260, height: 22),
              ],
            ),
          ),
          Skeleton(width: 72, height: 14),
        ],
      ),
    );
  }
}
