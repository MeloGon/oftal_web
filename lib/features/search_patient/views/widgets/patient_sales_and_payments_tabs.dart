import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:oftal_web/core/theme/theme.dart';
import 'package:oftal_web/features/sales_history/views/dialogs/register_payment_dialog.dart';
import 'package:oftal_web/features/sales_history/views/dialogs/sale_details_dialog.dart';
import 'package:oftal_web/features/sales_history/views/dialogs/sale_status.dart';
import 'package:oftal_web/features/search_patient/viewmodels/patient_detail_provider.dart';
import 'package:oftal_web/shared/extensions/extensions.dart';
import 'package:oftal_web/shared/models/shared_models.dart';
import 'package:oftal_web/shared/ui/ui.dart';
import 'package:shadcn_ui/shadcn_ui.dart';

class PatientSalesTab extends ConsumerWidget {
  const PatientSalesTab({super.key, required this.st, required this.notifier});
  final PatientDetailState st;
  final PatientDetail notifier;

  Future<void> _details(BuildContext context, SalesModel sale) async {
    if (await showSaleDetailsDialog(context, sale)) _reload();
  }

  Future<void> _pay(BuildContext context, SalesModel sale) async {
    if (await showRegisterPaymentDialog(context, sale)) _reload();
  }

  void _reload() {
    notifier.loadSales();
    notifier.loadPayments();
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colors;
    if (!st.salesLoaded) return const Skeleton(height: 160);
    if (st.sales.isEmpty) {
      return const SectionCard(
        padding: EdgeInsets.zero,
        child: EmptyStateView(
          icon: LucideIcons.shoppingCart,
          title: 'Sin ventas',
          text: 'Este paciente no tiene ventas registradas.',
        ),
      );
    }
    return AppTable(
      columns: const [
        AppColumn('Folio', flex: 2),
        AppColumn('Fecha', flex: 2),
        AppColumn('Sucursal', flex: 2),
        AppColumn('Estado', flex: 2),
        AppColumn('Total', flex: 2, alignEnd: true),
        AppColumn('Saldo', flex: 2, alignEnd: true),
        AppColumn('', width: 88, alignEnd: true),
      ],
      rows: [
        for (final s in st.sales)
          [
            Text(s.folioSale ?? '—', style: AppText.code.copyWith(fontSize: 14, color: c.foreground)),
            Text(s.updatedDate == null ? '—' : s.updatedDate!.split('-').reversed.join('/')),
            Text((s.branch ?? '').isEmpty ? '—' : s.branch!),
            saleStatusBadge(s),
            Text((s.totalWithDiscount ?? s.total ?? 0).toCurrency()),
            Text(
              (s.rest ?? 0).toCurrency(),
              style: (s.rest ?? 0) > 0
                  ? TextStyle(fontWeight: FontWeight.w600, color: c.warningSubtleForeground)
                  : null,
            ),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                ShadIconButton.ghost(
                  width: 32,
                  height: 32,
                  onPressed: () => _details(context, s),
                  icon: Icon(LucideIcons.eye, size: 16, color: c.mutedForeground),
                ),
                if ((s.rest ?? 0) > 0)
                  ShadIconButton.ghost(
                    width: 32,
                    height: 32,
                    onPressed: () => _pay(context, s),
                    icon: Icon(LucideIcons.handCoins, size: 16, color: c.mutedForeground),
                  ),
              ],
            ),
          ],
      ],
      footer: Paginator(
        page: st.salesPage,
        pageSize: PatientDetail.salesPageSize,
        total: st.salesTotal,
        onPage: notifier.loadSales,
      ),
    );
  }
}

class PatientPaymentsTab extends StatelessWidget {
  const PatientPaymentsTab({super.key, required this.st});
  final PatientDetailState st;

  @override
  Widget build(BuildContext context) {
    if (!st.paymentsLoaded) return const Skeleton(height: 96);
    if (st.payments.isEmpty) {
      return const SectionCard(
        padding: EdgeInsets.zero,
        child: EmptyStateView(
          icon: LucideIcons.handCoins,
          title: 'Sin pagos',
          text: 'Este paciente no tiene abonos registrados.',
        ),
      );
    }
    String cap(String? s) => (s ?? '').isEmpty ? '—' : s![0].toUpperCase() + s.substring(1);
    return AppTable(
      columns: const [
        AppColumn('Fecha', flex: 2),
        AppColumn('Tipo', flex: 2),
        AppColumn('Método', flex: 2),
        AppColumn('Registrado por', flex: 3),
        AppColumn('Monto', flex: 2, alignEnd: true),
      ],
      rows: [
        for (final p in st.payments)
          [
            Text(p.fechaPago.isEmpty ? '—' : p.fechaPago.split('-').reversed.join('/')),
            Text(p.paymentType == 'nueva_venta' ? 'Pago inicial' : 'Abono'),
            Text(cap(p.metodoPago)),
            Text((p.registradoPorNombre ?? '').isEmpty ? '—' : p.registradoPorNombre!),
            Text(p.monto.toCurrency()),
          ],
      ],
    );
  }
}
