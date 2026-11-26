import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:oftal_web/core/theme/theme.dart';
import 'package:oftal_web/features/sales_history/views/dialogs/sale_status.dart';
import 'package:oftal_web/shared/extensions/extensions.dart';
import 'package:oftal_web/shared/models/shared_models.dart';
import 'package:oftal_web/shared/ui/ui.dart';
import 'package:shadcn_ui/shadcn_ui.dart';

/// Fila del historial: la estructura del Flutter anterior (ícono de estado, folio ·
/// sucursal · estado, paciente, fecha · vendedor · descuento, avance del pago y total)
/// con los badges del diseño nuevo (= `sales-history.page.html` de Angular).
/// ≥900 px muestra la barra de avance; más angosto, "Abonó"/"Debe" pasan a badges.
class SaleHistoryTile extends StatefulWidget {
  const SaleHistoryTile({
    super.key,
    required this.sale,
    required this.onDetails,
    required this.onPay,
    required this.menu,
    this.first = false,
  });

  final SalesModel sale;
  final VoidCallback onDetails;
  final VoidCallback onPay;
  final List<RowMenuItem> menu;

  /// La primera fila no lleva borde arriba.
  final bool first;

  @override
  State<SaleHistoryTile> createState() => _SaleHistoryTileState();
}

class _SaleHistoryTileState extends State<SaleHistoryTile> {
  bool _hover = false;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final s = widget.sale;
    final width = MediaQuery.sizeOf(context).width;
    final showIcon = width >= 640;
    final showProgress = width >= 900;
    final status = saleStatus(s);
    final total = s.totalWithDiscount ?? s.total ?? 0;
    final account = s.account ?? 0;
    final rest = s.rest ?? 0;
    final discount = s.discount ?? 0;
    final totalText = Text(
      total.toCurrency(),
      style: AppText.body.copyWith(fontSize: 15, fontWeight: FontWeight.w700, color: c.foreground),
    );
    final payButton = ShadButton.outline(
      height: 26,
      padding: const EdgeInsets.symmetric(horizontal: 8),
      onPressed: widget.onPay,
      leading: const Icon(LucideIcons.plus, size: 13),
      child: const Text('Abonar', style: TextStyle(fontSize: 12)),
    );

    return MouseRegion(
      onEnter: (_) => setState(() => _hover = true),
      onExit: (_) => setState(() => _hover = false),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: AppSpace.s4, vertical: 12),
        decoration: BoxDecoration(
          color: _hover ? c.subtle : null,
          border: widget.first ? null : Border(top: BorderSide(color: c.border)),
        ),
        child: Row(
          spacing: 14,
          children: [
            if (showIcon) _StatusIcon(tone: status.tone, icon: status.icon),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: 6,
                children: [
                  Wrap(
                    spacing: 6,
                    runSpacing: 4,
                    children: [
                      _FolioBadge(folio: s.folioSale ?? ''),
                      AppBadge(
                        (s.branch ?? '').isEmpty ? '—' : s.branch!,
                        tone: BadgeTone.outline,
                        icon: LucideIcons.mapPin,
                      ),
                      AppBadge(status.label, tone: status.tone, icon: status.icon),
                    ],
                  ),
                  Text(
                    (s.patient ?? '').isEmpty ? '—' : s.patient!,
                    overflow: TextOverflow.ellipsis,
                    style: AppText.body.copyWith(fontWeight: FontWeight.w600, color: c.foreground),
                  ),
                  Wrap(
                    spacing: 6,
                    runSpacing: 4,
                    children: [
                      AppBadge(ddmmyyyy(s.updatedDate), label: 'Fecha', icon: LucideIcons.calendar),
                      AppBadge(
                        (s.authorName ?? '').isEmpty ? '—' : s.authorName!,
                        label: 'Vendedor',
                        icon: LucideIcons.user,
                      ),
                      if (discount > 0)
                        AppBadge(
                          '-${discount.toCurrency()}',
                          label: 'Descuento',
                          tone: BadgeTone.primary,
                          icon: LucideIcons.tag,
                        ),
                      if (!showProgress) ...[
                        AppBadge(account.toCurrency(), label: 'Abonó', tone: BadgeTone.success),
                        if (rest > 0) AppBadge(rest.toCurrency(), label: 'Debe', tone: BadgeTone.warning),
                      ],
                    ],
                  ),
                  // Celular: total y "Abonar" en su propia línea, así los badges usan todo el ancho.
                  if (!showIcon)
                    Row(
                      children: [
                        totalText,
                        const Spacer(),
                        if (rest > 0) payButton,
                      ],
                    ),
                ],
              ),
            ),
            if (showProgress) _PaymentProgress(total: total, account: account, rest: rest),
            if (showIcon)
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                mainAxisSize: MainAxisSize.min,
                spacing: 6,
                children: [totalText, if (rest > 0) payButton],
              ),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (showIcon)
                  ShadIconButton.ghost(
                    width: 32,
                    height: 32,
                    onPressed: widget.onDetails,
                    icon: Icon(LucideIcons.eye, size: 16, color: c.mutedForeground),
                  ),
                RowMenu(items: widget.menu),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _StatusIcon extends StatelessWidget {
  const _StatusIcon({required this.tone, required this.icon});
  final BadgeTone tone;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final (bg, fg) = badgeColors(context, tone);
    return Container(
      width: 38,
      height: 38,
      decoration: BoxDecoration(color: bg, borderRadius: AppRadius.md),
      child: Icon(icon, size: 18, color: fg),
    );
  }
}

/// Folio en badge; un clic lo copia al portapapeles.
class _FolioBadge extends StatelessWidget {
  const _FolioBadge({required this.folio});
  final String folio;

  @override
  Widget build(BuildContext context) {
    final badge = AppBadge(folio.isEmpty ? '—' : folio, label: 'Folio', icon: LucideIcons.hash);
    if (folio.isEmpty) return badge;
    return Tooltip(
      message: 'Clic para copiar el folio',
      waitDuration: const Duration(milliseconds: 500),
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        child: GestureDetector(
          onTap: () async {
            await Clipboard.setData(ClipboardData(text: folio));
            if (context.mounted) showToast(context, tone: ToastTone.success, title: 'Folio $folio copiado');
          },
          child: badge,
        ),
      ),
    );
  }
}

/// "Abonó S/ x · 80%", barra y "Resta S/ y" o "Liquidada".
class _PaymentProgress extends StatelessWidget {
  const _PaymentProgress({required this.total, required this.account, required this.rest});
  final double total;
  final double account;
  final double rest;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final paid = rest <= 0;
    final percent = total > 0 ? (account / total).clamp(0.0, 1.0) : 1.0;
    final caption = AppText.caption.copyWith(color: c.mutedForeground);
    return SizedBox(
      width: 168,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        spacing: 4,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('Abonó ${account.toCurrency()}', style: caption),
              Text(
                '${(percent * 100).round()}%',
                style: caption.copyWith(
                  fontWeight: FontWeight.w600,
                  color: paid ? c.successSubtleForeground : c.warningSubtleForeground,
                ),
              ),
            ],
          ),
          Container(
            height: 5,
            decoration: BoxDecoration(color: c.muted, borderRadius: AppRadius.full),
            child: FractionallySizedBox(
              alignment: Alignment.centerLeft,
              widthFactor: percent,
              child: Container(
                decoration: BoxDecoration(
                  color: paid ? c.success : c.warning,
                  borderRadius: AppRadius.full,
                ),
              ),
            ),
          ),
          Text(
            paid ? 'Liquidada' : 'Resta ${rest.toCurrency()}',
            style: caption.copyWith(
              fontWeight: FontWeight.w600,
              color: paid ? c.successSubtleForeground : c.warningSubtleForeground,
            ),
          ),
        ],
      ),
    );
  }
}
