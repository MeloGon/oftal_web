import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:oftal_web/features/search_patient/viewmodels/review_form_controllers.dart';
import 'package:oftal_web/features/search_patient/viewmodels/search_patient_provider.dart';
import 'package:oftal_web/features/search_patient/views/widgets/measure_fields.dart';
import 'package:oftal_web/shared/models/shared_models.dart';
import 'package:oftal_web/shared/ui/ui.dart';
import 'package:shadcn_ui/shadcn_ui.dart';

/// "Editar medida" (= `edit-review-dialog` de Angular). Paciente, sucursal y fecha no se
/// editan. Devuelve true si se guardó.
class EditReviewDialog {
  Future<bool> show(BuildContext context, WidgetRef ref, ReviewModel review) async {
    final saved = await showAppDialog<bool>(context, (_) => _EditReview(review: review));
    if (saved == true && context.mounted) showToast(context, tone: ToastTone.success, title: 'Medida actualizada');
    return saved == true;
  }
}

class _EditReview extends ConsumerStatefulWidget {
  const _EditReview({required this.review});
  final ReviewModel review;

  @override
  ConsumerState<_EditReview> createState() => _EditReviewState();
}

class _EditReviewState extends ConsumerState<_EditReview> {
  late final _form = ReviewFormControllers()..fill(widget.review);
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
    final error = await ref.read(searchPatientProvider.notifier).saveReview(_form.applyTo(widget.review));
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
    final r = widget.review;
    return AppDialogFrame(
      width: 640,
      title: 'Editar medida',
      description: [r.patientName ?? '', r.date?.replaceAll('-', '/') ?? ''].where((s) => s.isNotEmpty).join(' · '),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 20,
        children: [
          MeasureFields(form: _form),
          if (_error != null) FormError(_error!),
        ],
      ),
      actions: [
        ShadButton.ghost(onPressed: () => Navigator.of(context).pop(false), child: const Text('Cancelar')),
        ShadButton(enabled: !_saving, onPressed: _saving ? null : _save, child: Text(_saving ? 'Guardando…' : 'Guardar cambios')),
      ],
    );
  }
}
