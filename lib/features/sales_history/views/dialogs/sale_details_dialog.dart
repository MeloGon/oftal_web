import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:oftal_web/core/data/providers/infrastructure_providers.dart';
import 'package:oftal_web/core/theme/theme.dart';
import 'package:oftal_web/features/sales_history/views/dialogs/register_payment_dialog.dart';
import 'package:oftal_web/features/sales_history/views/dialogs/sale_status.dart';
import 'package:oftal_web/shared/extensions/extensions.dart';
import 'package:oftal_web/shared/models/shared_models.dart';
import 'package:oftal_web/shared/ui/ui.dart';
import 'package:oftal_web/shared/utils/sale_item_display.dart';
import 'package:shadcn_ui/shadcn_ui.dart';

/// Detalle de una venta: productos, pagos y saldo. "Registrar pago" abre el abono.
/// Devuelve true si se registró un pago (para refrescar quien lo abrió).
Future<bool> showSaleDetailsDialog(BuildContext context, SalesModel sale) async {
  final pay = await showAppDialog<bool>(context, (_) => _SaleDetails(sale: sale));
  if (pay == true && context.mounted) return showRegisterPaymentDialog(context, sale);
  return false;
}

class _SaleDetails extends ConsumerStatefulWidget {
  const _SaleDetails({required this.sale});
  final SalesModel sale;

  @override
  ConsumerState<_SaleDetails> createState() => _SaleDetailsState();
}

class _SaleDetailsState extends ConsumerState<_SaleDetails> {
  List<SalesDetailsModel>? _items;
  List<PaymentModel>? _payments;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final id = widget.sale.id!;
    final items = await ref.read(saleRepositoryProvider).getSaleDetails(id);
    final payments = await ref.read(paymentRepositoryProvider).getPaymentsByRemision(id);
    if (!mounted) return;
    setState(() {
      _items = items.getOrElse((_) => const []);
      _payments = payments.getOrElse((_) => const []);
    });
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final s = widget.sale;
    final rest = s.rest ?? 0;
    final small = AppText.bodySm.copyWith(color: c.foreground);
    final head = AppText.caption.copyWith(color: c.mutedForeground);

    Widget miniTable(List<String> headers, List<bool> right, List<List<Widget>> rows, {List<String>? footer}) =>
        Container(
          clipBehavior: Clip.antiAlias,
          decoration: BoxDecoration(
            border: Border.all(color: c.border),
            borderRadius: AppRadius.md,
          ),
          child: Table(
            columnWidths: {
              0: const FlexColumnWidth(3),
              for (var i = 1; i < headers.length; i++) i: const FlexColumnWidth(1.4),
            },
            children: [
              TableRow(
                decoration: BoxDecoration(
                  color: c.muted,
                  border: Border(bottom: BorderSide(color: c.border)),
                ),
                children: [
                  for (var i = 0; i < headers.length; i++)
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                      child: Text(headers[i], textAlign: right[i] ? TextAlign.right : TextAlign.left, style: head),
                    ),
                ],
              ),
              for (final (ri, row) in rows.indexed)
                TableRow(
                  decoration: BoxDecoration(
                    border: ri == rows.length - 1 && footer == null
                        ? null
                        : Border(bottom: BorderSide(color: c.border)),
                  ),
                  children: [
                    for (var i = 0; i < row.length; i++)
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
                        child: row[i],
                      ),
                  ],
                ),
              if (footer != null)
                TableRow(
                  decoration: BoxDecoration(color: c.muted.withValues(alpha: 0.4)),
                  children: [
                    for (var i = 0; i < footer.length; i++)
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
                        child: Text(
                          footer[i],
                          textAlign: right[i] ? TextAlign.right : TextAlign.left,
                          style: small.copyWith(fontWeight: FontWeight.w600),
                        ),
                      ),
                  ],
                ),
            ],
          ),
        );

    final Widget body;
    if (_items == null) {
      body = const Column(spacing: 12, children: [Skeleton(height: 16), Skeleton(height: 80), Skeleton(height: 60)]);
    } else {
      final displayLines = _items!.expand(getSaleItemDisplayLines).toList();
      final lines = <List<Widget>>[
        for (final line in displayLines)
          [
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 2,
              children: [
                Text(line.label, style: small.copyWith(fontWeight: FontWeight.w500)),
                if (line.sublabel != null)
                  Text(line.sublabel!, style: AppText.caption.copyWith(color: c.mutedForeground)),
              ],
            ),
            Text(line.quantity, textAlign: TextAlign.right, style: small),
            Text(line.price.toCurrency(), textAlign: TextAlign.right, style: small),
          ],
      ];
      body = Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 16,
        children: [
          Table(
            columnWidths: const {0: IntrinsicColumnWidth()},
            children: [
              TableRow(
                children: [
                  Padding(
                    padding: const EdgeInsets.only(right: 12, bottom: 6),
                    child: Text('Paciente', style: AppText.bodySm.copyWith(color: c.mutedForeground)),
                  ),
                  Text((s.patient ?? '').isEmpty ? '—' : s.patient!, style: small),
                ],
              ),
              if ((s.discount ?? 0) > 0)
                TableRow(
                  children: [
                    Padding(
                      padding: const EdgeInsets.only(right: 12),
                      child: Text('Descuento', style: AppText.bodySm.copyWith(color: c.mutedForeground)),
                    ),
                    Text(s.discount!.toCurrency(), style: small),
                  ],
                ),
            ],
          ),
          if (lines.isNotEmpty)
            Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 6,
              children: [
                Text('Productos', style: AppText.subheading.copyWith(color: c.foreground)),
                miniTable(
                  ['Producto', 'Cant.', 'Importe'],
                  [false, true, true],
                  lines,
                  footer: [
                    'Total${(s.discount ?? 0) > 0 ? ' (con descuento)' : ''}',
                    '',
                    (s.totalWithDiscount ?? s.total ?? 0).toCurrency(),
                  ],
                ),
              ],
            ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 6,
            children: [
              Text('Pagos', style: AppText.subheading.copyWith(color: c.foreground)),
              if (_payments!.isEmpty)
                Text('Sin abonos registrados todavía.', style: AppText.bodySm.copyWith(color: c.mutedForeground))
              else
                miniTable(
                  ['Fecha', 'Método', 'Registró', 'Monto'],
                  [false, false, false, true],
                  [
                    for (final p in _payments!)
                      [
                        Text(ddmmyyyy(p.fechaPago), style: small),
                        Text(
                          (p.metodoPago ?? '').isEmpty
                              ? '—'
                              : p.metodoPago![0].toUpperCase() + p.metodoPago!.substring(1),
                          style: small,
                        ),
                        Text(
                          (p.registradoPorNombre ?? '').isEmpty ? '—' : p.registradoPorNombre!,
                          style: small,
                        ),
                        Text(p.monto.toCurrency(), textAlign: TextAlign.right, style: small),
                      ],
                  ],
                ),
              Padding(
                padding: const EdgeInsets.only(top: 2),
                child: Row(
                  children: [
                    Expanded(
                      child: Text('Saldo por cobrar', style: small.copyWith(fontWeight: FontWeight.w500)),
                    ),
                    Text(
                      rest.toCurrency(),
                      style: small.copyWith(
                        fontWeight: FontWeight.w600,
                        color: rest > 0 ? c.warningSubtleForeground : c.success,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      );
    }

    return Container(
      width: 560,
      constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(context).height - 64),
      decoration: BoxDecoration(color: c.card, borderRadius: AppRadius.xl, boxShadow: AppShadows.lg),
      clipBehavior: Clip.antiAlias,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
            decoration: BoxDecoration(
              border: Border(bottom: BorderSide(color: c.border)),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 12,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text.rich(
                        TextSpan(
                          children: [
                            const TextSpan(text: 'Venta '),
                            TextSpan(
                              text: s.folioSale ?? '',
                              style: AppText.code.copyWith(fontSize: 16, fontWeight: FontWeight.w600),
                            ),
                          ],
                        ),
                        style: AppText.heading.copyWith(color: c.foreground),
                      ),
                      Text(
                        [
                          ddmmyyyy(s.updatedDate),
                          if ((s.branch ?? '').isNotEmpty) s.branch!,
                          if ((s.authorName ?? '').isNotEmpty) s.authorName!,
                        ].join(' · '),
                        style: AppText.bodySm.copyWith(color: c.mutedForeground),
                      ),
                    ],
                  ),
                ),
                saleStatusBadge(s),
                ShadIconButton.ghost(
                  width: 32,
                  height: 32,
                  onPressed: () => Navigator.of(context).pop(false),
                  icon: Icon(LucideIcons.x, size: 16, color: c.mutedForeground),
                ),
              ],
            ),
          ),
          Flexible(
            child: SingleChildScrollView(padding: const EdgeInsets.all(24), child: body),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
            decoration: BoxDecoration(
              color: c.background,
              border: Border(top: BorderSide(color: c.border)),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.end,
              spacing: 8,
              children: [
                ShadButton.outline(onPressed: () => Navigator.of(context).pop(false), child: const Text('Cerrar')),
                if (rest > 0)
                  ShadButton(onPressed: () => Navigator.of(context).pop(true), child: const Text('Registrar pago')),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
