import 'package:flutter/material.dart';
import 'package:oftal_web/core/theme/theme.dart';

/// Fila clicable de ancho completo con fondo tenue al pasar el mouse (un `<button>` de
/// lista en Angular). A diferencia de `ShadButton`, sí le da ancho fijo a su contenido,
/// así que adentro se puede usar `Expanded`.
class HoverTile extends StatefulWidget {
  const HoverTile({super.key, required this.onTap, required this.child, this.padding = const EdgeInsets.all(10)});
  final VoidCallback onTap;
  final Widget child;
  final EdgeInsets padding;

  @override
  State<HoverTile> createState() => _HoverTileState();
}

class _HoverTileState extends State<HoverTile> {
  bool _hover = false;

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hover = true),
      onExit: (_) => setState(() => _hover = false),
      child: GestureDetector(
        onTap: widget.onTap,
        child: Container(
          padding: widget.padding,
          decoration: BoxDecoration(
            color: _hover ? context.colors.muted : Colors.transparent,
            borderRadius: AppRadius.md,
          ),
          child: widget.child,
        ),
      ),
    );
  }
}
