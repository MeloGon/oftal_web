import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:oftal_web/core/data/providers/infrastructure_providers.dart';
import 'package:oftal_web/core/enums/enums.dart';
import 'package:oftal_web/core/theme/theme.dart';
import 'package:oftal_web/shared/extensions/extensions.dart';
import 'package:oftal_web/shared/models/shared_models.dart';
import 'package:oftal_web/shared/ui/ui.dart';
import 'package:shadcn_ui/shadcn_ui.dart';

const paymentMethodIcons = {
  'efectivo': LucideIcons.banknote,
  'tarjeta': LucideIcons.creditCard,
  'transferencia': LucideIcons.landmark,
  'yape': LucideIcons.smartphone,
  'nomina': LucideIcons.briefcase,
  'otro': LucideIcons.circleDashed,
};

/// Registrar abono (`register_payment`). Devuelve true si se guardó.
Future<bool> showRegisterPaymentDialog(BuildContext context, SalesModel sale) async {
  final saved = await showAppDialog<bool>(context, (_) => _RegisterPayment(sale: sale));
  if (saved == true && context.mounted) {
    showToast(context, tone: ToastTone.success, title: 'Abono registrado', text: sale.patient);
  }
  return saved ?? false;
}

class _RegisterPayment extends ConsumerStatefulWidget {
  const _RegisterPayment({required this.sale});
  final SalesModel sale;

  @override
  ConsumerState<_RegisterPayment> createState() => _RegisterPaymentState();
}

class _RegisterPaymentState extends ConsumerState<_RegisterPayment> {
  late final _amount = TextEditingController(text: (widget.sale.rest ?? 0).toStringAsFixed(2));
  String _method = 'efectivo';
  DateTime _date = DateTime.now();
  bool _saving = false;
  String? _error;

  double get _value => double.tryParse(_amount.text) ?? 0;

  @override
  void dispose() {
    _amount.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_value <= 0) {
      setState(() => _error = 'El monto debe ser mayor a 0.');
      return;
    }
    setState(() {
      _saving = true;
      _error = null;
    });
    final d = _date;
    final result = await ref
        .read(paymentRepositoryProvider)
        .registerPayment(
          saleId: widget.sale.id!,
          amount: _value,
          date: '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}',
          method: _method,
        );
    if (!mounted) return;
    result.fold(
      (f) => setState(() {
        _saving = false;
        _error = f.message;
      }),
      (_) => Navigator.of(context).pop(true),
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final rest = widget.sale.rest ?? 0;
    final remaining = (rest - _value).clamp(0, double.infinity).toDouble();
    return AppDialogFrame(
      width: 480,
      title: 'Registrar abono',
      descriptionWidget: Text.rich(
        TextSpan(
          children: [
            TextSpan(text: widget.sale.folioSale ?? '', style: AppText.code.copyWith(fontSize: 13)),
            const TextSpan(text: ' · saldo actual '),
            TextSpan(
              text: rest.toCurrency(),
              style: TextStyle(fontWeight: FontWeight.w700, color: c.foreground),
            ),
          ],
        ),
        style: AppText.bodySm.copyWith(color: c.mutedForeground),
      ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 16,
        children: [
          ShadInputFormField(
            label: const Text('Importe *'),
            description: const Text('Por defecto, el saldo completo.'),
            controller: _amount,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[0-9.]'))],
            onChanged: (_) => setState(() {}),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 6,
            children: [
              Text('Método de pago', style: AppText.label.copyWith(color: c.foreground)),
              LayoutBuilder(
                builder: (context, box) {
                  final w = (box.maxWidth - 16) / 3;
                  return Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final m in PaymentMethodEnum.values)
                        SizedBox(
                          width: w,
                          child: MethodTile(
                            icon: paymentMethodIcons[m.value] ?? LucideIcons.circleDashed,
                            label: m.label,
                            selected: _method == m.value,
                            onTap: () => setState(() => _method = m.value),
                          ),
                        ),
                    ],
                  );
                },
              ),
            ],
          ),
          AppDateField(label: 'Fecha *', value: _date, onChanged: (d) => setState(() => _date = d)),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(color: c.infoSubtle, borderRadius: AppRadius.md),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 8,
              children: [
                Icon(LucideIcons.circleCheck, size: 16, color: c.infoSubtleForeground),
                Expanded(
                  child: Text.rich(
                    TextSpan(
                      children: [
                        const TextSpan(text: 'Con este pago la venta quedará '),
                        TextSpan(
                          text: remaining <= 0 ? 'Pagada' : '${remaining.toCurrency()} de saldo',
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                        const TextSpan(text: '.'),
                      ],
                    ),
                    style: AppText.bodySm.copyWith(color: c.infoSubtleForeground),
                  ),
                ),
              ],
            ),
          ),
          if (_error != null) FormError(_error!),
        ],
      ),
      actions: [
        ShadButton.ghost(onPressed: () => Navigator.of(context).pop(false), child: const Text('Cancelar')),
        ShadButton(
          enabled: !_saving,
          onPressed: _saving ? null : _submit,
          child: Text(_saving ? 'Guardando…' : 'Registrar ${_value.toCurrency()}'),
        ),
      ],
    );
  }
}

/// Botón de método de pago (ícono + nombre), seleccionado con borde y fondo azul.
class MethodTile extends StatelessWidget {
  const MethodTile({super.key, required this.icon, required this.label, required this.selected, required this.onTap});
  final IconData icon;
  final String label;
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
              Icon(icon, size: 18, color: fg),
              Text(label, style: AppText.caption.copyWith(color: fg)),
            ],
          ),
        ),
      ),
    );
  }
}
