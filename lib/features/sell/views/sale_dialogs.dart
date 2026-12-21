import 'package:flutter/material.dart';
import 'package:oftal_web/core/enums/enums.dart';
import 'package:oftal_web/core/theme/theme.dart';
import 'package:oftal_web/features/sell/viewmodels/sell_provider.dart';
import 'package:oftal_web/features/sell/viewmodels/sell_state.dart';
import 'package:oftal_web/shared/extensions/extensions.dart';
import 'package:oftal_web/shared/services/receipt_pdf_service.dart' deferred as receipt_pdf;
import 'package:oftal_web/shared/ui/ui.dart';
import 'package:shadcn_ui/shadcn_ui.dart';

String _ddmmyyyy(DateTime d) =>
    '${d.day.toString().padLeft(2, '0')}/${d.month.toString().padLeft(2, '0')}/${d.year}';

/// Vista previa tipo ticket antes de crear la venta. Devuelve la venta creada, o null
/// si se siguió editando.
Future<SellSnapshot?> showSalePreviewDialog(
  BuildContext context, {
  required SellState st,
  required Future<({String? error, SellSnapshot? snapshot})> Function() confirm,
}) => showAppDialog<SellSnapshot>(context, (_) => _SalePreview(st: st, confirm: confirm));

class _SalePreview extends StatefulWidget {
  const _SalePreview({required this.st, required this.confirm});
  final SellState st;
  final Future<({String? error, SellSnapshot? snapshot})> Function() confirm;

  @override
  State<_SalePreview> createState() => _SalePreviewState();
}

class _SalePreviewState extends State<_SalePreview> {
  bool _saving = false;
  String? _error;

  Future<void> _confirm() async {
    setState(() {
      _saving = true;
      _error = null;
    });
    final r = await widget.confirm();
    if (!mounted) return;
    if (r.snapshot != null) {
      Navigator.of(context).pop(r.snapshot);
    } else {
      setState(() {
        _saving = false;
        _error = r.error;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final st = widget.st;
    final mono = AppText.code.copyWith(fontSize: 13, height: 1.6, color: c.foreground);
    final muted = mono.copyWith(color: c.mutedForeground);
    final method = PaymentMethodEnum.values.where((m) => m.value == st.paymentMethod).firstOrNull?.label;

    Widget dashed() => Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: LayoutBuilder(
        builder: (context, box) => Row(
          children: [for (var i = 0; i < box.maxWidth ~/ 6; i++) Container(width: 3, height: 1, margin: const EdgeInsets.only(right: 3), color: c.borderStrong)],
        ),
      ),
    );
    Widget pair(String l, String r, {bool bold = false}) => Row(
      spacing: 8,
      children: [
        Expanded(child: Text(l, overflow: TextOverflow.ellipsis, style: bold ? mono.copyWith(fontWeight: FontWeight.w600) : mono)),
        Text(r, style: bold ? mono.copyWith(fontWeight: FontWeight.w600) : mono),
      ],
    );

    return AppDialogFrame(
      width: 480,
      title: 'Vista previa de la venta',
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 12,
        children: [
          Text(
            'Así quedaría la nota. El folio y la fecha de registro definitivos se asignan al confirmar; esto no es el recibo para imprimir.',
            style: AppText.bodySm.copyWith(color: c.mutedForeground),
          ),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: c.muted.withValues(alpha: 0.3),
              border: Border.all(color: c.borderStrong),
              borderRadius: AppRadius.md,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(st.branch.isEmpty ? 'SUCURSAL' : st.branch, textAlign: TextAlign.center, style: mono.copyWith(fontWeight: FontWeight.w600)),
                Text('NOTA DE VENTA · borrador', textAlign: TextAlign.center, style: muted),
                dashed(),
                pair('Fecha', _ddmmyyyy(st.date)),
                pair('Vendedor', st.seller?.name ?? ''),
                pair('Paciente', st.patient?.name ?? ''),
                dashed(),
                for (final l in st.cart) pair(l.label, l.price.toCurrency()),
                if (st.cart.isEmpty) Text('Sin productos.', style: muted),
                dashed(),
                pair('Subtotal', st.total.toCurrency()),
                if (st.discount > 0)
                  pair(
                    'Descuento${st.discountReason.trim().isNotEmpty ? ' (${st.discountReason.trim()})' : ''}',
                    '−${st.discount.toCurrency()}',
                  ),
                pair('TOTAL', st.totalWithDiscount.toCurrency(), bold: true),
                dashed(),
                pair('A cuenta${method != null ? ' ($method)' : ''}', st.account.toCurrency()),
                pair(st.rest > 0 ? 'SALDO' : 'PAGADA', st.rest.toCurrency(), bold: true),
                dashed(),
                Text('··· vista previa, no es el recibo ···', textAlign: TextAlign.center, style: muted),
              ],
            ),
          ),
          if (_error != null) FormError(_error!),
        ],
      ),
      actions: [
        ShadButton.ghost(enabled: !_saving, onPressed: _saving ? null : () => Navigator.of(context).pop(), child: const Text('Seguir editando')),
        ShadButton(enabled: !_saving, onPressed: _saving ? null : _confirm, child: Text(_saving ? 'Creando venta…' : 'Confirmar venta')),
      ],
    );
  }
}

/// "Venta registrada": folio, total y saldo; imprimir recibo o ir a la venta.
/// Devuelve true si se eligió "Ver venta".
Future<bool> showSaleCreatedDialog(BuildContext context, SellSnapshot snapshot) async {
  final r = await showAppDialog<bool>(context, (_) => _SaleCreated(snapshot: snapshot));
  return r ?? false;
}

class _SaleCreated extends StatefulWidget {
  const _SaleCreated({required this.snapshot});
  final SellSnapshot snapshot;

  @override
  State<_SaleCreated> createState() => _SaleCreatedState();
}

class _SaleCreatedState extends State<_SaleCreated> {
  bool _printing = false;

  Future<void> _print() async {
    setState(() => _printing = true);
    await receipt_pdf.loadLibrary();
    await receipt_pdf.ReceiptPdfService.generateAndDownloadReceipt(
      sale: widget.snapshot.sale,
      details: widget.snapshot.items,
    );
    if (mounted) setState(() => _printing = false);
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final sale = widget.snapshot.sale;
    final rest = sale.rest ?? 0;
    return Container(
      width: 440,
      decoration: BoxDecoration(color: c.card, borderRadius: AppRadius.xl, boxShadow: AppShadows.lg),
      clipBehavior: Clip.antiAlias,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 32, 24, 24),
            child: Column(
              spacing: 12,
              children: [
                Container(
                  width: 56,
                  height: 56,
                  decoration: BoxDecoration(color: c.successSubtle, shape: BoxShape.circle),
                  child: Icon(LucideIcons.check, size: 28, color: c.successSubtleForeground),
                ),
                Text('Venta registrada', style: AppText.heading.copyWith(color: c.foreground)),
                Text.rich(
                  TextSpan(children: [
                    const TextSpan(text: 'Folio '),
                    TextSpan(text: sale.folioSale ?? '', style: AppText.code.copyWith(fontSize: 13, color: c.foreground)),
                    TextSpan(text: ' · ${sale.patient ?? ''}'),
                  ]),
                  textAlign: TextAlign.center,
                  style: AppText.bodySm.copyWith(color: c.mutedForeground),
                ),
                Container(
                  margin: const EdgeInsets.only(top: 8),
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(color: c.muted.withValues(alpha: 0.4), borderRadius: AppRadius.md),
                  child: Column(
                    spacing: 6,
                    children: [
                      Row(children: [
                        Expanded(child: Text('Total', style: AppText.bodySm.copyWith(color: c.mutedForeground))),
                        Text((sale.totalWithDiscount ?? 0).toCurrency(), style: AppText.bodySm.copyWith(fontWeight: FontWeight.w600, color: c.foreground)),
                      ]),
                      if (rest > 0)
                        Row(children: [
                          Expanded(child: Text('Saldo por cobrar', style: AppText.bodySm.copyWith(color: c.warningSubtleForeground))),
                          Text(rest.toCurrency(), style: AppText.bodySm.copyWith(fontWeight: FontWeight.w600, color: c.warningSubtleForeground)),
                        ])
                      else
                        Align(alignment: Alignment.centerLeft, child: Text('Pagada por completo.', style: AppText.bodySm.copyWith(color: c.success))),
                    ],
                  ),
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
            decoration: BoxDecoration(color: c.background, border: Border(top: BorderSide(color: c.border))),
            child: Wrap(
              alignment: WrapAlignment.center,
              spacing: 8,
              runSpacing: 8,
              children: [
                ShadButton.outline(onPressed: () => Navigator.of(context).pop(false), child: const Text('Cerrar')),
                ShadButton.outline(
                  enabled: !(_printing),
                  onPressed: _printing ? null : _print,
                  leading: const Icon(LucideIcons.printer, size: 16),
                  child: Text(_printing ? 'Generando…' : 'Imprimir recibo'),
                ),
                ShadButton(onPressed: () => Navigator.of(context).pop(true), child: const Text('Ver venta')),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
