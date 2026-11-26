import 'package:flutter/material.dart';
import 'package:oftal_web/shared/providers/providers.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:oftal_web/core/enums/enums.dart';
import 'package:oftal_web/core/theme/theme.dart';
import 'package:oftal_web/features/expenses/viewmodels/expenses_provider.dart';
import 'package:oftal_web/shared/models/shared_models.dart';
import 'package:oftal_web/shared/ui/ui.dart';
import 'package:shadcn_ui/shadcn_ui.dart';

/// Nuevo o editar egreso. Devuelve true si se guardó.
Future<bool> showExpenseFormDialog(BuildContext context, {ExpenseModel? expense}) async {
  final ok = await showAppDialog<bool>(context, (_) => _ExpenseForm(expense: expense));
  if (ok == true && context.mounted) {
    showToast(context, tone: ToastTone.success, title: expense == null ? 'Egreso registrado' : 'Egreso actualizado');
  }
  return ok ?? false;
}

class _ExpenseForm extends ConsumerStatefulWidget {
  const _ExpenseForm({this.expense});
  final ExpenseModel? expense;

  @override
  ConsumerState<_ExpenseForm> createState() => _ExpenseFormState();
}

class _ExpenseFormState extends ConsumerState<_ExpenseForm> {
  final _form = GlobalKey<ShadFormState>();
  late final e = widget.expense;
  late DateTime _date = DateTime.tryParse(e?.fecha ?? '') ?? DateTime.now();
  late final _amount = TextEditingController(text: e == null ? '' : e!.monto.toStringAsFixed(2));
  late final _description = TextEditingController(text: e?.descripcion ?? '');
  late final _receipt = TextEditingController(text: e?.comprobante ?? '');
  late final _notes = TextEditingController(text: e?.notas ?? '');
  late int? _categoryId = e?.categoriaId;
  late String _method = e?.metodoPago ?? 'efectivo';
  late String _branch = e?.sucursal ?? '';
  bool _saving = false;
  String? _error;

  @override
  void dispose() {
    for (final c in [_amount, _description, _receipt, _notes]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _submit() async {
    if (!(_form.currentState?.validate() ?? false)) return;
    setState(() {
      _saving = true;
      _error = null;
    });
    final d = _date;
    final model = ExpenseModel(
      id: e?.id,
      fecha: '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}',
      categoriaId: _categoryId,
      descripcion: _description.text.trim(),
      monto: double.tryParse(_amount.text) ?? 0,
      metodoPago: _method,
      comprobante: _receipt.text.trim(),
      sucursal: _branch.isEmpty ? null : _branch,
      registradoPor: e?.registradoPor,
      notas: _notes.text.trim(),
    );
    final error = await ref.read(expensesProvider.notifier).save(model);
    if (!mounted) return;
    if (error == null) {
      Navigator.of(context).pop(true);
    } else {
      setState(() {
        _saving = false;
        _error = error;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final categories = ref.watch(expensesProvider).categories;

    Widget labeled(String label, Widget field) => Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 6,
      children: [Text(label, style: AppText.label.copyWith(color: c.foreground)), field],
    );
    Widget pair(Widget a, Widget b) => Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 16,
      children: [Expanded(child: a), Expanded(child: b)],
    );

    return AppDialogFrame(
      title: e == null ? 'Nuevo egreso' : 'Editar egreso',
      body: ShadForm(
        key: _form,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 16,
          children: [
            pair(
              AppDateField(label: 'Fecha *', value: _date, onChanged: (d) => setState(() => _date = d)),
              ShadInputFormField(
                label: const Text('Monto *'),
                placeholder: const Text('0.00'),
                controller: _amount,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[0-9.]'))],
                validator: (v) => v.trim().isEmpty
                    ? 'Ingresa un monto.'
                    : (double.tryParse(v) ?? 0) <= 0
                    ? 'El monto debe ser mayor a 0.'
                    : null,
              ),
            ),
            pair(
              labeled(
                'Categoría',
                ShadSelect<int>(
                  initialValue: _categoryId ?? -1,
                  selectedOptionBuilder: (context, v) =>
                      Text(v == -1 ? 'Sin categoría' : categories.where((x) => x.id == v).firstOrNull?.nombre ?? ''),
                  onChanged: (v) => setState(() => _categoryId = v == null || v == -1 ? null : v),
                  options: [
                    const ShadOption(value: -1, child: Text('Sin categoría')),
                    for (final cat in categories) ShadOption(value: cat.id!, child: Text(cat.nombre)),
                  ],
                ),
              ),
              labeled(
                'Método de pago',
                ShadSelect<String>(
                  initialValue: _method,
                  selectedOptionBuilder: (context, v) =>
                      Text(PaymentMethodEnum.values.where((m) => m.value == v).firstOrNull?.label ?? v),
                  onChanged: (v) => setState(() => _method = v ?? 'efectivo'),
                  options: [for (final m in PaymentMethodEnum.values) ShadOption(value: m.value, child: Text(m.label))],
                ),
              ),
            ),
            ShadInputFormField(
              label: const Text('Descripción *'),
              placeholder: const Text('Ej. Pago de luz'),
              controller: _description,
              validator: (v) => v.trim().isEmpty ? 'Describe el gasto.' : null,
            ),
            pair(
              ShadInputFormField(
                label: const Text('Comprobante (opcional)'),
                placeholder: const Text('N.° de factura o recibo'),
                controller: _receipt,
              ),
              labeled(
                'Sucursal',
                ShadSelect<String>(
                  initialValue: _branch,
                  selectedOptionBuilder: (context, v) => Text(v.isEmpty ? 'Global' : v),
                  onChanged: (v) => setState(() => _branch = v ?? ''),
                  options: [
                    const ShadOption(value: '', child: Text('Global')),
                    for (final b in ref.watch(openBranchNamesProvider)) ShadOption(value: b, child: Text(b)),
                  ],
                ),
              ),
            ),
            ShadInputFormField(label: const Text('Notas (opcional)'), controller: _notes, minLines: 2, maxLines: 2),
            if (_error != null) FormError(_error!),
          ],
        ),
      ),
      actions: [
        ShadButton.ghost(onPressed: () => Navigator.of(context).pop(false), child: const Text('Cancelar')),
        ShadButton(
          enabled: !_saving,
          onPressed: _saving ? null : _submit,
          child: Text(_saving ? 'Guardando…' : e == null ? 'Registrar' : 'Guardar cambios'),
        ),
      ],
    );
  }
}
