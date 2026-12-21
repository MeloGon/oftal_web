// C-20 Sidebar
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:oftal_web/core/theme/theme.dart';
import 'package:oftal_web/shared/layouts/dashboard/dashboard_nav.dart';
import 'package:oftal_web/shared/widgets/brand_mark.dart';
import 'package:shadcn_ui/shadcn_ui.dart';

/// Navegación principal: secciones con ítems, expandida (256 px) o solo íconos (64 px).
/// El ítem activo lleva fondo tenue, texto 600 y una barra de 3 px a la izquierda.
class AppSidebar extends StatelessWidget {
  const AppSidebar({
    super.key,
    required this.sections,
    required this.location,
    this.collapsed = false,
    this.overlay = false,
    required this.onToggle,
    this.onNavigate,
  });

  final List<NavSection> sections;
  final String location;
  final bool collapsed;
  /// Abierto encima del contenido (pantallas angostas): el botón de abajo dice "Cerrar menú".
  final bool overlay;
  final VoidCallback onToggle;
  final VoidCallback? onNavigate;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return AnimatedContainer(
      duration: const Duration(milliseconds: 280),
      curve: const Cubic(0.2, 0, 0, 1),
      width: collapsed ? AppSizes.sidebarCollapsed : AppSizes.sidebar,
      decoration: BoxDecoration(
        color: c.sidebar,
        border: Border(right: BorderSide(color: c.sidebarBorder)),
      ),
      child: ClipRect(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Marca
            DecoratedBox(
              decoration: BoxDecoration(
                border: Border(bottom: BorderSide(color: c.sidebarBorder)),
              ),
              child: SafeArea(
                bottom: false,
                right: false,
                child: SizedBox(
                  height: AppSizes.topbar,
                  child: Padding(
                    padding: EdgeInsets.symmetric(horizontal: collapsed ? 0 : 18),
                    child: Row(
                      mainAxisAlignment: collapsed
                          ? MainAxisAlignment.center
                          : MainAxisAlignment.start,
                      children: [
                        const BrandMark(size: 28),
                        if (!collapsed) ...[
                          const SizedBox(width: 10),
                          Text(
                            'Optinova',
                            style: AppText.heading.copyWith(
                              fontSize: 17,
                              fontWeight: FontWeight.w700,
                              letterSpacing: -0.4,
                              color: c.foreground,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ),
            ),
            Expanded(
              child: MediaQuery.removePadding(
                context: context,
                removeTop: true,
                removeBottom: true,
                child: ListView(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
                  children: [
                    for (final (i, section) in sections.indexed) ...[
                      if (collapsed)
                        i == 0
                            ? const SizedBox.shrink()
                            : Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 10,
                                ),
                                child: Divider(height: 1, color: c.sidebarBorder),
                              )
                      else
                        Padding(
                          padding: EdgeInsets.fromLTRB(10, i == 0 ? 2 : 14, 10, 6),
                          child: Text(
                            section.title.toUpperCase(),
                            maxLines: 1,
                            style: AppText.overline.copyWith(
                              color: c.mutedForeground,
                            ),
                          ),
                        ),
                      for (final item in section.items)
                        _SidebarItem(
                          item: item,
                          active: item.isActive(location),
                          collapsed: collapsed,
                          onTap: () {
                            context.go(item.path);
                            onNavigate?.call();
                          },
                        ),
                    ],
                  ],
                ),
              ),
            ),
            DecoratedBox(
              decoration: BoxDecoration(
                border: Border(top: BorderSide(color: c.sidebarBorder)),
              ),
              child: SafeArea(
                top: false,
                right: false,
                child: Padding(
                  padding: const EdgeInsets.all(10),
                  child: _SidebarButton(
                    icon: overlay
                        ? LucideIcons.x
                        : collapsed
                        ? LucideIcons.panelLeft
                        : LucideIcons.panelLeftClose,
                    label: overlay ? 'Cerrar menú' : 'Colapsar menú',
                    collapsed: collapsed,
                    onTap: onToggle,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SidebarItem extends StatefulWidget {
  const _SidebarItem({
    required this.item,
    required this.active,
    required this.collapsed,
    required this.onTap,
  });

  final NavItem item;
  final bool active;
  final bool collapsed;
  final VoidCallback onTap;

  @override
  State<_SidebarItem> createState() => _SidebarItemState();
}

class _SidebarItemState extends State<_SidebarItem> {
  bool _hover = false;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final active = widget.active;
    final fg = active
        ? c.primarySubtleForeground
        : _hover
        ? c.foreground
        : c.sidebarForeground;
    final tile = MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hover = true),
      onExit: (_) => setState(() => _hover = false),
      child: GestureDetector(
        onTap: widget.onTap,
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            AnimatedContainer(
              duration: const Duration(milliseconds: 80),
              height: 34,
              margin: const EdgeInsets.only(bottom: 2),
              padding: EdgeInsets.symmetric(horizontal: widget.collapsed ? 0 : 10),
              decoration: BoxDecoration(
                color: active
                    ? c.primarySubtle
                    : _hover
                    ? c.subtle
                    : Colors.transparent,
                borderRadius: AppRadius.md,
              ),
              child: Row(
                mainAxisAlignment: widget.collapsed
                    ? MainAxisAlignment.center
                    : MainAxisAlignment.start,
                children: [
                  Icon(
                    widget.item.icon,
                    size: 18,
                    color: active ? c.primarySubtleForeground : c.mutedForeground,
                  ),
                  if (!widget.collapsed) ...[
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        widget.item.label,
                        maxLines: 1,
                        overflow: TextOverflow.clip,
                        style: AppText.body.copyWith(
                          fontWeight: active ? FontWeight.w600 : FontWeight.w500,
                          color: fg,
                        ),
                      ),
                    ),
                    if (widget.item.locked) ...[
                      const SizedBox(width: 6),
                      Icon(
                        LucideIcons.lock,
                        size: 13,
                        color: c.mutedForeground,
                      ),
                    ],
                  ],
                ],
              ),
            ),
            if (active)
              Positioned(
                left: -10,
                top: 8,
                bottom: 10,
                child: Container(
                  width: 3,
                  decoration: BoxDecoration(
                    color: c.primary,
                    borderRadius: const BorderRadius.horizontal(
                      right: Radius.circular(3),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
    return widget.collapsed
        ? Tooltip(message: widget.item.label, child: tile)
        : tile;
  }
}

class _SidebarButton extends StatelessWidget {
  const _SidebarButton({
    required this.icon,
    required this.label,
    required this.collapsed,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final bool collapsed;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return ShadButton.ghost(
      height: 34,
      padding: EdgeInsets.symmetric(horizontal: collapsed ? 0 : 10),
      mainAxisAlignment: collapsed
          ? MainAxisAlignment.center
          : MainAxisAlignment.start,
      onPressed: onTap,
      leading: Icon(icon, size: 18, color: c.mutedForeground),
      child: collapsed
          ? const SizedBox.shrink()
          : Text(
              label,
              style: AppText.body.copyWith(
                fontWeight: FontWeight.w500,
                color: c.sidebarForeground,
              ),
            ),
    );
  }
}
