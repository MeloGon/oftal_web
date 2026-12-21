// C-15 Dropdown menu
import 'package:flutter/material.dart';
import 'package:oftal_web/core/theme/theme.dart';
import 'package:shadcn_ui/shadcn_ui.dart';

class RowMenuItem {
  const RowMenuItem(this.label, this.onTap, {this.icon, this.danger = false, this.dividerBefore = false});
  final String label;
  final VoidCallback onTap;
  final IconData? icon;
  final bool danger;
  final bool dividerBefore;
}

/// Menú alineado al borde derecho del botón: abre hacia abajo y, si no cabe, hacia
/// arriba; nunca se sale por los costados (= posiciones con fallback del cdk overlay).
/// `followerAnchor.x = -1` + `targetAnchor` derecho deja el borde derecho del menú
/// sobre el del botón (shadcn centra el menú en ese punto y lo recorta a la pantalla).
const menuAnchorEnd = ShadAnchorAuto(
  offset: Offset(0, 4),
  targetAnchor: Alignment.bottomRight,
  followerAnchor: Alignment.bottomLeft,
  fallback: ShadAnchorAuto(
    offset: Offset(0, -4),
    targetAnchor: Alignment.topRight,
    followerAnchor: Alignment.topLeft,
  ),
);

/// Botón "⋯" que abre un menú de acciones (`cdkMenu` en Angular).
class RowMenu extends StatefulWidget {
  const RowMenu({super.key, required this.items, this.icon = LucideIcons.ellipsis});
  final List<RowMenuItem> items;
  final IconData icon;

  @override
  State<RowMenu> createState() => _RowMenuState();
}

class _RowMenuState extends State<RowMenu> {
  final _controller = ShadPopoverController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return ShadPopover(
      controller: _controller,
      padding: const EdgeInsets.all(4),
      anchor: menuAnchorEnd,
      // IntrinsicWidth: el menú mide lo que su contenido (si no, `stretch` lo estira al
      // ancho de la pantalla que le da el anclaje automático).
      popover: (context) => IntrinsicWidth(
        child: ConstrainedBox(
          constraints: const BoxConstraints(minWidth: 208),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (final item in widget.items) ...[
                if (item.dividerBefore)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    child: Divider(height: 1, color: c.border),
                  ),
                ShadButton.ghost(
                  height: 32,
                  padding: const EdgeInsets.symmetric(horizontal: 10),
                  mainAxisAlignment: MainAxisAlignment.start,
                  hoverBackgroundColor: item.danger ? c.dangerSubtle : c.muted,
                  leading: item.icon == null
                      ? null
                      : Icon(item.icon, size: 16, color: item.danger ? c.dangerSubtleForeground : c.mutedForeground),
                  onPressed: () {
                    _controller.hide();
                    item.onTap();
                  },
                  child: Text(
                    item.label,
                    style: AppText.body.copyWith(
                      color: item.danger ? c.dangerSubtleForeground : c.foreground,
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
      child: ShadIconButton.ghost(
        width: 32,
        height: 32,
        onPressed: _controller.toggle,
        icon: Icon(widget.icon, size: 16, color: c.mutedForeground),
      ),
    );
  }
}
