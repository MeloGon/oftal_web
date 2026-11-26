// C-09 Date picker
import 'package:flutter/material.dart';
import 'package:oftal_web/core/theme/theme.dart';
import 'package:shadcn_ui/shadcn_ui.dart';

String formatDdMmYyyy(DateTime d) =>
    '${d.day.toString().padLeft(2, '0')}/${d.month.toString().padLeft(2, '0')}/${d.year}';

/// Etiqueta + selector de fecha "dd/mm/aaaa".
class AppDateField extends StatelessWidget {
  const AppDateField({
    super.key,
    this.label,
    required this.value,
    required this.onChanged,
    this.allowClear = false,
    this.placeholder = 'dd/mm/aaaa',
  });

  final String? label;
  final DateTime? value;
  final ValueChanged<DateTime>? onChanged;
  final bool allowClear;
  final String placeholder;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final picker = ShadDatePicker(
      selected: value,
      allowDeselection: allowClear,
      placeholder: Text(placeholder),
      formatDate: formatDdMmYyyy,
      onChanged: (d) => d == null ? null : onChanged?.call(d),
    );
    if (label == null) return picker;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 6,
      children: [Text(label!, style: AppText.label.copyWith(color: c.foreground)), picker],
    );
  }
}
