import 'package:flutter/material.dart';
import 'package:oftal_web/shared/providers/providers.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:oftal_web/core/enums/enums.dart';
import 'package:oftal_web/core/theme/theme.dart';
import 'package:oftal_web/features/sell/viewmodels/sell_provider.dart';
import 'package:oftal_web/features/sell/viewmodels/sell_state.dart';
import 'package:oftal_web/features/sell/views/steps/patient_step.dart';
import 'package:oftal_web/shared/extensions/extensions.dart';
import 'package:oftal_web/shared/ui/ui.dart';
import 'package:shadcn_ui/shadcn_ui.dart';

const _methodIcons = {
  'efectivo': LucideIcons.banknote,
  'tarjeta': LucideIcons.creditCard,
  'transferencia': LucideIcons.landmark,
  'yape': LucideIcons.smartphone,
  'nomina': LucideIcons.briefcase,
  'otro': LucideIcons.circleDashed,
};

/// Campo de dinero "S/. 0.00" (32 px) que avisa en cada cambio.
class MoneyInput extends StatefulWidget {
  const MoneyInput({super.key, required this.value, required this.onChanged, this.width = 128});
  final double value;
  final ValueChanged<double> onChanged;
  final double width;

  @override
  State<MoneyInput> createState() => _MoneyInputState();
}

class _MoneyInputState extends State<MoneyInput> {
  late final _ctrl = TextEditingController(text: _fmt(widget.value));
  final _focus = FocusNode();

  static String _fmt(double v) => v == 0 ? '0' : v.toStringAsFixed(v.truncateToDouble() == v ? 0 : 2);

  @override
  void didUpdateWidget(MoneyInput old) {
    super.didUpdateWidget(old);
    // Si el valor cambió desde afuera (p. ej. se reseteó) y no se está escribiendo, se refleja.
    if (!_focus.hasFocus && (double.tryParse(_ctrl.text) ?? 0) != widget.value) {
      _ctrl.text = _fmt(widget.value);
    }
  }

  @override
  void dispose() {
    _ctrl.dispose();
    _focus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return SizedBox(
      width: widget.width,
      height: 32,
      child: ShadInput(
        controller: _ctrl,
        focusNode: _focus,
        textAlign: TextAlign.right,
        keyboardType: const TextInputType.numberWithOptions(decimal: true),
        inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[0-9.]'))],
        padding: const EdgeInsets.symmetric(horizontal: 8),
        leading: Text('S/.', style: AppText.caption.copyWith(color: c.mutedForeground)),
        onChanged: (v) => widget.onChanged(double.tryParse(v) ?? 0),
      ),
    );
  }
}

class CheckoutStep extends ConsumerStatefulWidget {
  const CheckoutStep({super.key});

  @override
  ConsumerState<CheckoutStep> createState() => _CheckoutStepState();
}

class _CheckoutStepState extends ConsumerState<CheckoutStep> {
  late final _reason = TextEditingController(text: ref.read(sellProvider).discountReason);

  @override
  void dispose() {
    _reason.dispose();
    super.dispose();
  }

  Future<void> _askAuthorization() async {
    final n = ref.read(sellProvider.notifier);
    final amount = ref.read(sellProvider).discount;
    final ok = await showSupervisorAuthDialog(
      context,
      description: 'Descuento de ${amount.toCurrency()} en esta venta.',
      confirmLabel: 'Autorizar descuento',
      authorize: n.authorizeDiscount,
    );
    if (ok && mounted) showToast(context, tone: ToastTone.success, title: 'Descuento autorizado');
  }

  @override
  Widget build(BuildContext context) {
    final st = ref.watch(sellProvider);
    final n = ref.read(sellProvider.notifier);
    final c = context.colors;
    final wide = MediaQuery.sizeOf(context).width >= 1024;
    final small = AppText.bodySm.copyWith(color: c.mutedForeground);

    Widget label(String text, {bool required = false}) => Text.rich(
      TextSpan(children: [
        TextSpan(text: text),
        if (required) TextSpan(text: ' *', style: TextStyle(color: c.dangerSubtleForeground)),
      ]),
      style: AppText.label.copyWith(color: c.foreground),
    );

    Widget field(Widget l, Widget input) =>
        Column(crossAxisAlignment: CrossAxisAlignment.stretch, spacing: 6, children: [l, input]);

    // ─── Nota de venta ─────────────────────────────────────
    final note = StepPanel(
      title: 'Nota de venta',
      subtitle: 'El precio unitario se puede editar.',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 16,
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 4,
            children: [label('Paciente'), Text(st.patient?.name ?? '', style: AppText.body.copyWith(fontWeight: FontWeight.w500, color: c.foreground))],
          ),
          Wrap(
            spacing: 12,
            runSpacing: 12,
            children: [
              SizedBox(
                width: 180,
                child: field(
                  label('Vendedor', required: true),
                  ShadSelect<int>(
                    placeholder: const Text('Elige...'),
                    initialValue: st.seller?.id,
                    selectedOptionBuilder: (context, id) => Text(st.sellers.firstWhere((s) => s.id == id).name),
                    onChanged: (id) => n.setSeller(st.sellers.where((s) => s.id == id).firstOrNull),
                    options: [for (final s in st.sellers) ShadOption(value: s.id, child: Text(s.name))],
                  ),
                ),
              ),
              SizedBox(
                width: 180,
                child: field(
                  label('Sucursal', required: true),
                  ShadSelect<String>(
                    initialValue: st.branch.isEmpty ? null : st.branch,
                    placeholder: const Text('Elige...'),
                    selectedOptionBuilder: (context, v) => Text(v),
                    onChanged: (v) => v == null ? null : n.setBranch(v),
                    options: [for (final b in ref.watch(openBranchNamesProvider)) ShadOption(value: b, child: Text(b))],
                  ),
                ),
              ),
              SizedBox(
                width: 240,
                child: field(
                  label('Fecha'),
                  ShadDatePicker(
                    selected: st.date,
                    formatDate: (d) => '${d.day.toString().padLeft(2, '0')}/${d.month.toString().padLeft(2, '0')}/${d.year}',
                    onChanged: (d) => d == null ? null : n.setDate(d),
                  ),
                ),
              ),
            ],
          ),
          if (st.cart.isEmpty)
            Text('No agregaste productos todavía.', style: small)
          else
            Container(
              clipBehavior: Clip.antiAlias,
              decoration: BoxDecoration(border: Border.all(color: c.border), borderRadius: AppRadius.md),
              child: Column(
                children: [
                  Container(
                    height: 36,
                    color: c.muted,
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: Row(
                      children: [
                        Expanded(flex: 4, child: Text('Producto', style: AppText.caption.copyWith(color: c.mutedForeground))),
                        SizedBox(width: 150, child: Text('Precio unit.', textAlign: TextAlign.right, style: AppText.caption.copyWith(color: c.mutedForeground))),
                        Expanded(flex: 2, child: Text('Importe', textAlign: TextAlign.right, style: AppText.caption.copyWith(color: c.mutedForeground))),
                        const SizedBox(width: 48),
                      ],
                    ),
                  ),
                  for (final l in st.cart) _CartRow(line: l),
                ],
              ),
            ),
          if (st.selectedReview != null) ReviewRx(review: st.selectedReview!),
        ],
      ),
    );

    // ─── Resumen de cobro ──────────────────────────────────
    Widget line(String l, String value, {TextStyle? style, String? hint}) => Row(
      crossAxisAlignment: CrossAxisAlignment.baseline,
      textBaseline: TextBaseline.alphabetic,
      children: [
        Expanded(
          child: Text.rich(
            TextSpan(children: [TextSpan(text: l), if (hint != null) TextSpan(text: ' · $hint', style: AppText.caption)]),
            style: small,
          ),
        ),
        Text(value, style: style ?? AppText.bodySm.copyWith(color: c.foreground)),
      ],
    );

    final needsAuth = n.discountNeedsAuth && st.discount > 0;
    final paid = st.rest == 0;
    final summary = StepPanel(
      title: 'Resumen de cobro',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 16,
        children: [
          line('Importe bruto', st.total.toCurrency(), hint: '${st.cart.length} ${st.cart.length == 1 ? 'producto' : 'productos'}'),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(color: c.muted.withValues(alpha: 0.4), borderRadius: AppRadius.md),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 8,
              children: [
                line('Descuento especial', '−${st.discount.toCurrency()}', style: AppText.bodySm.copyWith(color: c.success)),
                Row(
                  spacing: 8,
                  children: [
                    Expanded(
                      child: SizedBox(
                        height: 32,
                        child: ShadInput(
                          controller: _reason,
                          placeholder: const Text('Motivo'),
                          padding: const EdgeInsets.symmetric(horizontal: 8),
                          onChanged: (v) => n.setDiscount(st.discount, v),
                        ),
                      ),
                    ),
                    MoneyInput(
                      width: 112,
                      value: st.discount,
                      onChanged: (v) => n.setDiscount(v, _reason.text),
                    ),
                  ],
                ),
                if (needsAuth)
                  n.discountAuthorized
                      ? Row(
                          spacing: 6,
                          children: [
                            Icon(LucideIcons.circleCheck, size: 13, color: c.success),
                            Text('Descuento autorizado por un supervisor', style: AppText.caption.copyWith(color: c.success)),
                          ],
                        )
                      : Wrap(
                          alignment: WrapAlignment.spaceBetween,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              spacing: 6,
                              children: [
                                Icon(LucideIcons.lock, size: 13, color: c.mutedForeground),
                                Text('Este descuento necesita la autorización de un supervisor', style: AppText.caption.copyWith(color: c.mutedForeground)),
                              ],
                            ),
                            ShadButton.outline(height: 32, onPressed: _askAuthorization, child: const Text('Pedir autorización')),
                          ],
                        ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.only(top: 10),
            decoration: BoxDecoration(border: Border(top: BorderSide(color: c.borderStrong))),
            child: Row(
              children: [
                Expanded(child: Text('Total', style: AppText.heading.copyWith(color: c.foreground))),
                Text(st.totalWithDiscount.toCurrency(), style: AppText.heading.copyWith(color: c.foreground)),
              ],
            ),
          ),
          Row(
            children: [
              Expanded(child: Text.rich(TextSpan(children: [const TextSpan(text: 'A cuenta'), TextSpan(text: ' · abono inicial', style: AppText.caption)]), style: small)),
              MoneyInput(value: st.account, onChanged: n.setAccount),
            ],
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(color: paid ? c.successSubtle : c.warningSubtle, borderRadius: AppRadius.md),
            child: Row(
              spacing: 6,
              children: [
                Icon(paid ? LucideIcons.circleCheck : LucideIcons.clock, size: 15, color: paid ? c.successSubtleForeground : c.warningSubtleForeground),
                Expanded(
                  child: Text('Saldo por cobrar', style: AppText.body.copyWith(fontWeight: FontWeight.w500, color: paid ? c.successSubtleForeground : c.warningSubtleForeground)),
                ),
                Text(st.rest.toCurrency(), style: AppText.body.copyWith(fontWeight: FontWeight.w500, color: paid ? c.successSubtleForeground : c.warningSubtleForeground)),
              ],
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 6,
            children: [
              label('Método de pago del abono', required: st.account > 0),
              LayoutBuilder(
                builder: (context, box) {
                  final cols = box.maxWidth >= 360 ? 3 : 2;
                  final w = (box.maxWidth - 8 * (cols - 1)) / cols;
                  return Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final m in PaymentMethodEnum.values)
                        SizedBox(width: w, child: _MethodButton(method: m, selected: st.paymentMethod == m.value, onTap: () => n.setPaymentMethod(m.value))),
                    ],
                  );
                },
              ),
            ],
          ),
        ],
      ),
    );

    return wide
        ? Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 16,
            children: [Expanded(child: note), SizedBox(width: 420, child: summary)],
          )
        : Column(crossAxisAlignment: CrossAxisAlignment.stretch, spacing: 16, children: [note, summary]);
  }
}

class _CartRow extends ConsumerWidget {
  const _CartRow({required this.line});
  final CartLine line;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colors;
    final n = ref.read(sellProvider.notifier);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      decoration: BoxDecoration(border: Border(top: BorderSide(color: c.border))),
      child: Row(
        children: [
          Expanded(
            flex: 4,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(line.label, style: AppText.body.copyWith(fontWeight: FontWeight.w500, color: c.foreground)),
                Text(line.isMount ? 'Armazón' : 'Resina', style: AppText.caption.copyWith(fontWeight: FontWeight.w400, color: c.mutedForeground)),
              ],
            ),
          ),
          SizedBox(
            width: 150,
            child: Align(
              alignment: Alignment.centerRight,
              child: MoneyInput(value: line.price, onChanged: (v) => n.updatePrice(line.localId, v)),
            ),
          ),
          Expanded(flex: 2, child: Text(line.price.toCurrency(), textAlign: TextAlign.right, style: AppText.body.copyWith(color: c.foreground))),
          SizedBox(
            width: 48,
            child: Align(
              alignment: Alignment.centerRight,
              child: ShadIconButton.ghost(
                width: 32,
                height: 32,
                hoverBackgroundColor: c.dangerSubtle,
                onPressed: () => n.removeLine(line.localId),
                icon: Icon(LucideIcons.trash2, size: 15, color: c.mutedForeground),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _MethodButton extends StatelessWidget {
  const _MethodButton({required this.method, required this.selected, required this.onTap});
  final PaymentMethodEnum method;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final fg = selected ? c.primarySubtleForeground : c.mutedForeground;
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
          decoration: BoxDecoration(
            color: selected ? c.primarySubtle : null,
            border: Border.all(color: selected ? c.primary : c.input),
            borderRadius: AppRadius.md,
          ),
          child: Column(
            spacing: 4,
            children: [
              Icon(_methodIcons[method.value] ?? LucideIcons.circleDashed, size: 18, color: fg),
              Text(method.label, style: AppText.caption.copyWith(color: fg)),
            ],
          ),
        ),
      ),
    );
  }
}
