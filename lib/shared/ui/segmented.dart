// C-06 Segmented
import 'package:flutter/material.dart';
import 'package:oftal_web/core/theme/theme.dart';

/// Opciones excluyentes en una sola pieza (`onv-segmented`).
class Segmented<T> extends StatelessWidget {
  const Segmented({
    super.key,
    required this.options,
    required this.value,
    required this.onChanged,
  });

  final List<(T value, String label)> options;
  final T value;
  final ValueChanged<T> onChanged;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Container(
      height: AppSizes.controlMd,
      padding: const EdgeInsets.all(2),
      decoration: BoxDecoration(
        color: c.inputBackground,
        border: Border.all(color: c.input),
        borderRadius: AppRadius.md,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        spacing: 2,
        children: [
          // Flexible: en pantallas angostas los segmentos se encogen y la etiqueta pasa a
          // dos líneas (como Angular) en vez de desbordarse.
          for (final (v, label) in options)
            Flexible(
              child: _SegmentButton(
                label: label,
                selected: v == value,
                onTap: () => onChanged(v),
              ),
            ),
        ],
      ),
    );
  }
}

class _SegmentButton extends StatefulWidget {
  const _SegmentButton({required this.label, required this.selected, required this.onTap});
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  State<_SegmentButton> createState() => _SegmentButtonState();
}

class _SegmentButtonState extends State<_SegmentButton> {
  bool _hover = false;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hover = true),
      onExit: (_) => setState(() => _hover = false),
      child: GestureDetector(
        onTap: widget.onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          decoration: BoxDecoration(
            color: widget.selected ? c.primarySubtle : Colors.transparent,
            borderRadius: AppRadius.sm,
          ),
          // widthFactor: 1 → el segmento mide lo que su texto (sin él se estira al ancho
          // que le da el Flexible).
          child: Align(
            widthFactor: 1,
            child: Text(
              widget.label,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: AppText.bodySm.copyWith(
                height: 1.15,
                fontWeight: FontWeight.w500,
                color: widget.selected
                    ? c.primarySubtleForeground
                    : _hover
                    ? c.foreground
                    : c.mutedForeground,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
