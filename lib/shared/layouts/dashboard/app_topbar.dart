// C-21 Topbar
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:oftal_web/core/theme/theme.dart';
import 'package:oftal_web/shared/ui/row_menu.dart';
import 'package:shadcn_ui/shadcn_ui.dart';

/// Barra superior: botón del menú, título y descripción de la página, sucursal y menú
/// del usuario (= `topbar.html` de Angular).
class AppTopbar extends StatelessWidget {
  const AppTopbar({
    super.key,
    required this.title,
    this.description,
    this.branch,
    this.userName,
    this.userRole,
    this.backLabel,
    this.onBack,
    required this.onToggleMenu,
    required this.onLogout,
  });

  final String title;
  final String? description;
  final String? branch;
  final String? userName;
  final String? userRole;
  final String? backLabel;
  final VoidCallback? onBack;
  final VoidCallback onToggleMenu;
  final VoidCallback onLogout;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final width = MediaQuery.sizeOf(context).width;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: isDark ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: c.card,
          border: Border(bottom: BorderSide(color: c.sidebarBorder)),
        ),
        child: SafeArea(
          bottom: false,
          child: SizedBox(
            height: AppSizes.topbar,
            child: Padding(
              padding: EdgeInsets.symmetric(horizontal: width >= 768 ? 24 : 16),
              child: Row(
                children: [
                  ShadIconButton.ghost(
                    width: 32,
                    height: 32,
                    onPressed: onToggleMenu,
                    icon: Icon(LucideIcons.panelLeft, size: 16, color: c.foreground),
                  ),
                  if (onBack != null) ...[
                    const SizedBox(width: AppSpace.s2),
                    Tooltip(
                      message: backLabel ?? 'Volver',
                      child: ShadIconButton.outline(
                        width: 32,
                        height: 32,
                        onPressed: onBack,
                        icon: Icon(LucideIcons.arrowLeft, size: 15, color: c.foreground),
                      ),
                    ),
                  ],
                  const SizedBox(width: AppSpace.s4),
                  Expanded(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppText.heading.copyWith(
                            fontSize: 18,
                            letterSpacing: -0.27,
                            color: c.foreground,
                          ),
                        ),
                        if (description != null && width >= 768)
                          Text(
                            description!,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppText.bodySm.copyWith(color: c.mutedForeground),
                          ),
                      ],
                    ),
                  ),
                  if (branch != null && branch!.isNotEmpty && width >= 640) ...[
                    _BranchPill(branch: branch!),
                    const SizedBox(width: AppSpace.s2),
                  ],
                  const _ThemeToggle(),
                  const SizedBox(width: AppSpace.s2),
                  Container(width: 1, height: 24, color: c.border),
                  const SizedBox(width: AppSpace.s2),
                  if (userName != null && userName!.isNotEmpty)
                    _UserMenu(name: userName!, role: userRole, onLogout: onLogout),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _BranchPill extends StatelessWidget {
  const _BranchPill({required this.branch});
  final String branch;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Container(
      height: 36,
      padding: const EdgeInsets.only(left: 8, right: 10),
      decoration: BoxDecoration(
        border: Border.all(color: c.border),
        borderRadius: AppRadius.md,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 22,
            height: 22,
            decoration: BoxDecoration(
              color: c.primarySubtle,
              borderRadius: AppRadius.sm,
            ),
            child: Icon(
              LucideIcons.store,
              size: 13,
              color: c.primarySubtleForeground,
            ),
          ),
          const SizedBox(width: AppSpace.s2),
          Text(branch, style: AppText.label.copyWith(color: c.foreground)),
        ],
      ),
    );
  }
}

class _UserMenu extends StatefulWidget {
  const _UserMenu({required this.name, this.role, required this.onLogout});
  final String name;
  final String? role;
  final VoidCallback onLogout;

  @override
  State<_UserMenu> createState() => _UserMenuState();
}

class _UserMenuState extends State<_UserMenu> {
  final _controller = ShadPopoverController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  String get _initials {
    final parts = widget.name.trim().split(RegExp(r'\s+'));
    return parts.take(2).map((p) => p.isEmpty ? '' : p[0].toUpperCase()).join();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final wide = MediaQuery.sizeOf(context).width >= 1024;
    return ShadPopover(
      controller: _controller,
      anchor: menuAnchorEnd,
      padding: const EdgeInsets.all(4),
      popover: (context) => IntrinsicWidth(
        child: ConstrainedBox(
          constraints: const BoxConstraints(minWidth: 192),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (!wide)
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(widget.name, style: AppText.label.copyWith(fontWeight: FontWeight.w600)),
                      if (widget.role != null)
                        Text(widget.role!, style: AppText.caption.copyWith(color: c.mutedForeground)),
                    ],
                  ),
                ),
              ShadButton.ghost(
                height: 32,
                mainAxisAlignment: MainAxisAlignment.start,
                padding: const EdgeInsets.symmetric(horizontal: 10),
                leading: Icon(LucideIcons.logOut, size: 16, color: c.mutedForeground),
                onPressed: () {
                  _controller.hide();
                  widget.onLogout();
                },
                child: Text('Cerrar sesión', style: AppText.body.copyWith(color: c.foreground)),
              ),
            ],
          ),
        ),
      ),
      child: ShadButton.ghost(
        height: 42,
        padding: const EdgeInsets.only(left: 4, right: 8),
        onPressed: _controller.toggle,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 32,
              height: 32,
              alignment: Alignment.center,
              decoration: BoxDecoration(color: c.primarySubtle, shape: BoxShape.circle),
              child: Text(
                _initials,
                style: AppText.caption.copyWith(
                  fontWeight: FontWeight.w600,
                  color: c.primarySubtleForeground,
                ),
              ),
            ),
            if (wide) ...[
              const SizedBox(width: 10),
              Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    widget.name,
                    style: AppText.label.copyWith(
                      fontWeight: FontWeight.w600,
                      height: 1.2,
                      color: c.foreground,
                    ),
                  ),
                  if (widget.role != null)
                    Text(
                      widget.role!,
                      style: AppText.caption.copyWith(
                        fontWeight: FontWeight.w400,
                        color: c.mutedForeground,
                      ),
                    ),
                ],
              ),
              const SizedBox(width: 8),
              Icon(LucideIcons.chevronDown, size: 16, color: c.mutedForeground),
            ],
          ],
        ),
      ),
    );
  }
}

/// Luna/sol: alterna claro y oscuro (si estaba en "Sistema", fija el contrario del actual).
class _ThemeToggle extends ConsumerWidget {
  const _ThemeToggle();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return ShadIconButton.ghost(
      width: 36,
      height: 36,
      icon: Icon(dark ? LucideIcons.sun : LucideIcons.moon, size: 16, color: context.colors.foreground),
      onPressed: () => ref.read(themeControllerProvider.notifier).setMode(dark ? ThemeMode.light : ThemeMode.dark),
    );
  }
}
