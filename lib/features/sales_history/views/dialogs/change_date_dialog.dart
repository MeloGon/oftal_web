import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:oftal_web/core/data/providers/infrastructure_providers.dart';
import 'package:oftal_web/shared/models/shared_models.dart';
import 'package:oftal_web/shared/ui/ui.dart';
import 'package:shadcn_ui/shadcn_ui.dart';

/// Cambiar la fecha de una venta. Devuelve true si se guardó.
Future<bool> showChangeDateDialog(BuildContext context, SalesModel sale) async {
  final ok = await showAppDialog<bool>(context, (_) => _ChangeDate(sale: sale));
  if (ok == true && context.mounted) {
    showToast(context, tone: ToastTone.success, title: 'Fecha actualizada', text: 'Folio ${sale.folioSale ?? ''}');
  }
  return ok ?? false;
}

class _ChangeDate extends ConsumerStatefulWidget {
  const _ChangeDate({required this.sale});
  final SalesModel sale;

  @override
  ConsumerState<_ChangeDate> createState() => _ChangeDateState();
}

class _ChangeDateState extends ConsumerState<_ChangeDate> {
  late DateTime _date = DateTime.tryParse(widget.sale.updatedDate ?? '') ?? DateTime.now();
  bool _saving = false;
  String? _error;

  Future<void> _submit() async {
    setState(() {
      _saving = true;
      _error = null;
    });
    final d = _date;
    final result = await ref
        .read(saleRepositoryProvider)
        .updateSaleDate(
          widget.sale.id!,
          '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}',
        );
    if (!mounted) return;
    result.fold(
      (f) => setState(() {
        _saving = false;
        _error = f.message.replaceFirst(RegExp(r'^Exception: '), '');
      }),
      (_) => Navigator.of(context).pop(true),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AppDialogFrame(
      width: 420,
      title: 'Cambiar fecha',
      description: 'Folio ${widget.sale.folioSale ?? ''}.',
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 16,
        children: [
          AppDateField(label: 'Fecha nueva *', value: _date, onChanged: (d) => setState(() => _date = d)),
          if (_error != null) FormError(_error!),
        ],
      ),
      actions: [
        ShadButton.ghost(onPressed: () => Navigator.of(context).pop(false), child: const Text('Cancelar')),
        ShadButton(
          enabled: !_saving,
          onPressed: _saving ? null : _submit,
          child: Text(_saving ? 'Guardando…' : 'Guardar'),
        ),
      ],
    );
  }
}
