import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:oftal_web/core/data/providers/infrastructure_providers.dart';
import 'package:oftal_web/core/theme/theme.dart';
import 'package:oftal_web/shared/models/shared_models.dart';
import 'package:oftal_web/shared/providers/providers.dart';
import 'package:oftal_web/shared/ui/ui.dart';
import 'package:shadcn_ui/shadcn_ui.dart';

const patientGenders = ['Masculino', 'Femenino', 'Otro'];

/// Teléfono válido: de 6 a 15 dígitos (se ignoran espacios, guiones y paréntesis).
String? validatePhone(String value, {bool required = false}) {
  final digits = value.replaceAll(RegExp(r'[\s\-()+]'), '');
  if (digits.isEmpty) return required ? 'Escribe un teléfono.' : null;
  if (!RegExp(r'^\d{6,15}$').hasMatch(digits)) {
    return 'Escribe un teléfono válido (de 6 a 15 dígitos).';
  }
  return null;
}

/// Agregar paciente como diálogo (= `add-patient-dialog` de Angular). Devuelve el
/// nombre del paciente creado, o null si se canceló.
Future<String?> showAddPatientDialog(BuildContext context) =>
    showAppDialog<String>(context, (_) => const _PatientDialog());

/// Editar paciente (= `edit-patient-dialog` de Angular): mismos campos, ya llenos.
/// Devuelve el nombre guardado, o null si se canceló.
Future<String?> showEditPatientDialog(BuildContext context, PatientModel patient) async {
  final name = await showAppDialog<String>(context, (_) => _PatientDialog(patient: patient));
  if (name != null && context.mounted) showToast(context, tone: ToastTone.success, title: 'Paciente actualizado', text: name);
  return name;
}

DateTime? _parseDdMmYyyy(String s) {
  final m = RegExp(r'^(\d{2})[-/](\d{2})[-/](\d{4})$').firstMatch(s.trim());
  return m == null ? null : DateTime(int.parse(m[3]!), int.parse(m[2]!), int.parse(m[1]!));
}

class _PatientDialog extends ConsumerStatefulWidget {
  const _PatientDialog({this.patient});
  final PatientModel? patient;

  @override
  ConsumerState<_PatientDialog> createState() => _PatientDialogState();
}

class _PatientDialogState extends ConsumerState<_PatientDialog> {
  final _form = GlobalKey<ShadFormState>();
  late final p = widget.patient;
  late final _name = TextEditingController(text: p?.name ?? '');
  late final _phone = TextEditingController(text: p?.phone ?? '');
  late final _phone2 = TextEditingController(text: p?.secondaryPhone ?? '');
  late final _notes = TextEditingController(text: p?.observations ?? '');
  late String _gender = patientGenders.contains(p?.gender) ? p!.gender : '';
  late DateTime? _birthDate = p == null ? null : _parseDdMmYyyy(p!.birthDate);
  late String? _branch = p != null ? (p!.branch.isEmpty ? null : p!.branch) : ref.read(authProvider).profile?.branchName;
  bool _saving = false;
  String? _error;

  @override
  void dispose() {
    for (final c in [_name, _phone, _phone2, _notes]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _submit() async {
    if (!(_form.currentState?.validate() ?? false)) return;
    if (_branch == null || _branch!.isEmpty) {
      setState(() => _error = 'Elige una sucursal.');
      return;
    }
    setState(() {
      _saving = true;
      _error = null;
    });
    final name = _name.text.trim().toUpperCase();
    final birthDate = _birthDate == null
        ? ''
        : '${_birthDate!.day.toString().padLeft(2, '0')}-${_birthDate!.month.toString().padLeft(2, '0')}-${_birthDate!.year}';
    final repo = ref.read(patientRepositoryProvider);
    final result = p == null
        ? await repo.insertPatient(PatientModel(
            branch: _branch!,
            name: name,
            birthDate: birthDate,
            phone: _phone.text.trim(),
            secondaryPhone: _phone2.text.trim(),
            observations: _notes.text.trim().toUpperCase(),
            gender: _gender,
          ))
        : await repo.updatePatient(p!.copyWith(
            branch: _branch!,
            name: name,
            birthDate: birthDate,
            phone: _phone.text.trim(),
            secondaryPhone: _phone2.text.trim(),
            observations: _notes.text.trim().toUpperCase(),
            gender: _gender,
          ));
    if (!mounted) return;
    result.fold(
      (f) => setState(() {
        _saving = false;
        _error = f.message.replaceFirst(RegExp(r'^Exception: '), '');
      }),
      (_) => Navigator.of(context).pop(name),
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final wide = MediaQuery.sizeOf(context).width >= 640;
    final today = DateTime.now();

    Widget row(List<Widget> children) => wide
        ? Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: AppSpace.s4,
            children: [for (final w in children) Expanded(child: w)],
          )
        : Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: AppSpace.s4,
            children: children,
          );

    Widget labeled(String label, Widget field) => Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 6,
      children: [Text(label, style: AppText.label.copyWith(color: c.foreground)), field],
    );

    return AppDialogFrame(
      title: p == null ? 'Agregar paciente' : 'Editar paciente',
      description: 'Los campos con * son obligatorios.',
      body: ShadForm(
        key: _form,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: AppSpace.s4,
          children: [
            ShadInputFormField(
              label: const Text('Apellidos y nombres *'),
              placeholder: const Text('Ej. María Alejandra González'),
              controller: _name,
              validator: (v) => v.trim().isEmpty ? 'Escribe el nombre del paciente.' : null,
            ),
            row([
              ShadInputFormField(
                label: Text(p == null ? 'Teléfono *' : 'Teléfono'),
                placeholder: const Text('999 123 456'),
                controller: _phone,
                keyboardType: TextInputType.phone,
                // Al editar no se valida (= Angular): hay datos viejos como "00".
                validator: (v) => p == null ? validatePhone(v, required: true) : null,
              ),
              ShadInputFormField(
                label: const Text('Teléfono secundario'),
                controller: _phone2,
                keyboardType: TextInputType.phone,
                validator: (v) => p == null ? validatePhone(v) : null,
              ),
            ]),
            row([
              labeled(
                'Género',
                ShadSelect<String>(
                  initialValue: _gender,
                  selectedOptionBuilder: (context, v) => Text(v.isEmpty ? 'Sin especificar' : v),
                  onChanged: (v) => setState(() => _gender = v ?? ''),
                  options: [
                    const ShadOption(value: '', child: Text('Sin especificar')),
                    for (final g in patientGenders) ShadOption(value: g, child: Text(g)),
                  ],
                ),
              ),
              labeled(
                'Fecha de nacimiento',
                ShadDatePicker(
                  selected: _birthDate,
                  allowDeselection: true,
                  fromMonth: DateTime(1900),
                  toMonth: today,
                  selectableDayPredicate: (d) => !d.isAfter(today),
                  placeholder: const Text('dd/mm/aaaa'),
                  formatDate: (d) =>
                      '${d.day.toString().padLeft(2, '0')}/${d.month.toString().padLeft(2, '0')}/${d.year}',
                  onChanged: (d) => setState(() => _birthDate = d),
                ),
              ),
              labeled(
                'Sucursal *',
                ShadSelect<String>(
                  initialValue: _branch,
                  placeholder: const Text('Seleccione'),
                  selectedOptionBuilder: (context, v) => Text(v),
                  onChanged: (v) => setState(() => _branch = v),
                  options: [
                    // Las abiertas, más la actual del paciente aunque esté cerrada.
                    if (p != null && p!.branch.isNotEmpty && !ref.watch(openBranchNamesProvider).contains(p!.branch))
                      ShadOption(value: p!.branch, child: Text(p!.branch)),
                    for (final b in ref.watch(openBranchNamesProvider)) ShadOption(value: b, child: Text(b)),
                  ],
                ),
              ),
            ]),
            ShadInputFormField(
              label: const Text('Observaciones'),
              controller: _notes,
              minLines: 3,
              maxLines: 3,
            ),
            if (_error != null) FormError(_error!),
          ],
        ),
      ),
      actions: [
        ShadButton.ghost(onPressed: () => Navigator.of(context).pop(), child: const Text('Cancelar')),
        ShadButton(
          enabled: !(_saving),
          onPressed: _saving ? null : _submit,
          child: Text(_saving ? 'Guardando…' : p == null ? 'Guardar paciente' : 'Guardar cambios'),
        ),
      ],
    );
  }
}
