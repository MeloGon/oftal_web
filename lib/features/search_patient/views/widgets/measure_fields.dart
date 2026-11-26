import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:oftal_web/core/theme/theme.dart';
import 'package:oftal_web/features/search_patient/viewmodels/review_form_controllers.dart';
import 'package:shadcn_ui/shadcn_ui.dart';

/// Campos de una medida (= `measure-fields` de Angular), compartidos por "Agregar medida"
/// y "Editar medida": consulta, graduación OD/OI, lentes de contacto y agudeza, y datos extra.
class MeasureFields extends StatelessWidget {
  const MeasureFields({super.key, required this.form});
  final ReviewFormControllers form;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final wide = MediaQuery.sizeOf(context).width >= 640;
    Widget section(String title, List<Widget> children, {double gap = 16}) => Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: gap,
      children: [Text(title, style: AppText.label.copyWith(color: c.mutedForeground)), ...children],
    );
    Widget pair(Widget a, Widget b, {bool always = false, double gap = 12}) => wide || always
        ? Row(crossAxisAlignment: CrossAxisAlignment.start, spacing: gap, children: [Expanded(child: a), Expanded(child: b)])
        : Column(crossAxisAlignment: CrossAxisAlignment.stretch, spacing: 16, children: [a, b]);
    Widget field(String label, TextEditingController ctrl, {int lines = 1}) =>
        ShadInputFormField(label: Text(label), controller: ctrl, minLines: lines, maxLines: lines);

    Widget eye(String title, {required bool od}) => section(title, [
      pair(field('CB LC', od ? form.odCbLc : form.oiCbLc), field('DIAM LC', od ? form.odDiamLc : form.oiDiamLc), always: true),
      pair(
        field('AV sin RX lejos', od ? form.avSinRxOdLejos : form.avSinRxOiLejos),
        field('CV lejos', od ? form.cvOdLejos : form.cvOiLejos),
        always: true,
      ),
      pair(
        field('AV sin RX cerca', od ? form.avSinRxOdCerca : form.avSinRxOiCerca),
        field('AV con RX cerca', od ? form.avConRxOdCerca : form.avConRxOiCerca),
        always: true,
      ),
    ]);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 20,
      children: [
        section('Consulta', [
          field('Motivo de consulta', form.reasonConsult),
          field('Historia clínica', form.clinicHistory, lines: 2),
          pair(field('Tipo de graduación', form.graduationType), field('Diagnóstico optométrico', form.optometricDiagnosis), gap: 16),
        ]),
        section('Graduación', [_RxEditTable(form: form)], gap: 12),
        eye('Ojo derecho (OD)', od: true),
        eye('Ojo izquierdo (OI)', od: false),
        section('Datos adicionales', [
          pair(field('ADD', form.add), field('DIP', form.dip), gap: 16),
          field('Observaciones', form.observationReview, lines: 3),
        ]),
      ],
    );
  }
}

/// Tabla de graduación editable (= `onv-rx-table mode="edit"`): ESF y CIL con flechas de
/// ±0.25, EJE y AV libres. Al salir del campo, ESF/CIL quedan con signo y 2 decimales.
class _RxEditTable extends StatelessWidget {
  const _RxEditTable({required this.form});
  final ReviewFormControllers form;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final head = AppText.caption.copyWith(color: c.mutedForeground, fontWeight: FontWeight.w400);
    TableRow row(String eye, List<TextEditingController> ctrls) => TableRow(
      children: [
        Padding(
          padding: const EdgeInsets.only(left: 12),
          child: Text(eye, style: AppText.label.copyWith(color: c.foreground)),
        ),
        for (var i = 0; i < 4; i++)
          Padding(
            padding: EdgeInsets.fromLTRB(4, 6, i == 3 ? 12 : 4, 6),
            child: Align(alignment: Alignment.centerRight, child: _RxCell(controller: ctrls[i], diopter: i < 2)),
          ),
      ],
    );
    return Container(
      decoration: BoxDecoration(border: Border.all(color: c.border), borderRadius: AppRadius.md),
      child: Table(
        columnWidths: const {0: FixedColumnWidth(56)},
        defaultVerticalAlignment: TableCellVerticalAlignment.middle,
        children: [
          TableRow(
            decoration: BoxDecoration(border: Border(bottom: BorderSide(color: c.border))),
            children: [
              const SizedBox(),
              for (final (i, h) in ['ESF', 'CIL', 'EJE', 'AV'].indexed)
                Padding(
                  padding: EdgeInsets.fromLTRB(4, 6, i == 3 ? 12 : 4, 6),
                  child: Text(h, textAlign: TextAlign.right, style: head),
                ),
            ],
          ),
          row('OD', [form.odEsf, form.odCil, form.odEje, form.odAv]),
          row('OI', [form.oiEsf, form.oiCil, form.oiEje, form.oiAv]),
        ],
      ),
    );
  }
}

class _RxCell extends StatefulWidget {
  const _RxCell({required this.controller, required this.diopter});
  final TextEditingController controller;
  final bool diopter;

  @override
  State<_RxCell> createState() => _RxCellState();
}

class _RxCellState extends State<_RxCell> {
  final _focus = FocusNode();

  @override
  void initState() {
    super.initState();
    _focus.addListener(() {
      if (!_focus.hasFocus && widget.diopter) _normalize();
    });
  }

  @override
  void dispose() {
    _focus.dispose();
    super.dispose();
  }

  String _format(double v) => v == 0 ? '0.00' : '${v > 0 ? '+' : ''}${v.toStringAsFixed(2)}';

  void _normalize() {
    final v = double.tryParse(widget.controller.text.trim().replaceAll(',', '.'));
    if (v != null) widget.controller.text = _format(v);
  }

  void _step(double delta) {
    final v = double.tryParse(widget.controller.text.trim().replaceAll(',', '.')) ?? 0;
    widget.controller.text = _format(v + delta);
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final input = SizedBox(
      width: 64,
      child: ShadInput(
        controller: widget.controller,
        focusNode: _focus,
        textAlign: TextAlign.right,
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
        inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[0-9+\-.,/a-zA-Z° ]'))],
      ),
    );
    if (!widget.diopter) return input;
    Widget arrow(IconData icon, double delta) => InkWell(
      onTap: () => _step(delta),
      child: SizedBox(width: 16, height: 16, child: Icon(icon, size: 10, color: c.mutedForeground)),
    );
    return Row(
      mainAxisSize: MainAxisSize.min,
      spacing: 2,
      children: [
        input,
        Column(mainAxisSize: MainAxisSize.min, children: [arrow(LucideIcons.chevronUp, 0.25), arrow(LucideIcons.chevronDown, -0.25)]),
      ],
    );
  }
}
