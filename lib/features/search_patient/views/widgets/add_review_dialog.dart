import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:oftal_web/features/search_patient/viewmodels/review_form_controllers.dart';
import 'package:oftal_web/features/search_patient/viewmodels/search_patient_provider.dart';
import 'package:oftal_web/features/search_patient/views/widgets/measure_fields.dart';
import 'package:oftal_web/shared/ui/ui.dart';
import 'package:shadcn_ui/shadcn_ui.dart';

/// "Agregar medida" (= `add-review-dialog` de Angular) para el paciente preparado con
/// `prepareMeasure`. Devuelve true si se guardó.
class AddReviewDialog {
  Future<bool> show(BuildContext context, WidgetRef ref) async {
    final saved = await showAppDialog<bool>(context, (_) => const _AddReview());
    if (saved == true && context.mounted) showToast(context, tone: ToastTone.success, title: 'Medida agregada');
    return saved == true;
  }
}

class _AddReview extends ConsumerStatefulWidget {
  const _AddReview();

  @override
  ConsumerState<_AddReview> createState() => _AddReviewState();
}

class _AddReviewState extends ConsumerState<_AddReview> {
  final _form = ReviewFormControllers();
  DateTime _date = DateTime.now();
  bool _saving = false;
  String? _error;

  @override
  void dispose() {
    _form.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    setState(() {
      _saving = true;
      _error = null;
    });
    final error = await ref.read(searchPatientProvider.notifier).createReview(_form, _date);
    if (!mounted) return;
    error == null
        ? Navigator.of(context).pop(true)
        : setState(() {
            _saving = false;
            _error = error;
          });
  }

  @override
  Widget build(BuildContext context) {
    return AppDialogFrame(
      width: 640,
      title: 'Agregar medida',
      description: ref.watch(searchPatientProvider).patientName,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 20,
        children: [
          Align(
            alignment: Alignment.centerLeft,
            child: SizedBox(
              width: 220,
              child: AppDateField(label: 'Fecha de la medida', value: _date, onChanged: (d) => setState(() => _date = d)),
            ),
          ),
          MeasureFields(form: _form),
          if (_error != null) FormError(_error!),
        ],
      ),
      actions: [
        ShadButton.ghost(onPressed: () => Navigator.of(context).pop(false), child: const Text('Cancelar')),
        ShadButton(enabled: !_saving, onPressed: _saving ? null : _save, child: Text(_saving ? 'Guardando…' : 'Guardar medida')),
      ],
    );
  }
}
