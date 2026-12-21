import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:oftal_web/core/domain/module_permissions.dart';
import 'package:oftal_web/core/theme/theme.dart';
import 'package:oftal_web/router/router_name.dart';
import 'package:oftal_web/shared/layouts/dashboard/app_sidebar.dart';
import 'package:oftal_web/shared/layouts/dashboard/app_topbar.dart';
import 'package:oftal_web/shared/layouts/dashboard/dashboard_nav.dart';
import 'package:oftal_web/shared/providers/providers.dart';

/// Marco del panel: sidebar + topbar + contenido + controlador de re-bloqueo híbrido.
/// ≥1280 px: sidebar colapsable; 768–1279: solo íconos; <768: menú superpuesto.
class DashboardLayout extends ConsumerStatefulWidget {
  const DashboardLayout({super.key, required this.location, required this.child});

  final String location;
  final Widget child;

  @override
  ConsumerState<DashboardLayout> createState() => _DashboardLayoutState();
}

class _DashboardLayoutState extends ConsumerState<DashboardLayout> {
  /// Preferencia del usuario en pantallas anchas.
  static bool _collapsedPref = false;
  bool _overlayOpen = false;
  String? _lastUserId;

  @override
  void initState() {
    super.initState();
    _lastUserId = ref.read(authProvider).profile?.id;
    HardwareKeyboard.instance.addHandler(_handleKeyEvent);
  }

  @override
  void dispose() {
    HardwareKeyboard.instance.removeHandler(_handleKeyEvent);
    super.dispose();
  }

  bool _handleKeyEvent(KeyEvent _) {
    ref.read(securityLockProvider.notifier).touch();
    return false;
  }

  @override
  void didUpdateWidget(DashboardLayout old) {
    super.didUpdateWidget(old);
    if (old.location != widget.location) {
      _overlayOpen = false;
      _enforceHybridAutoLock(widget.location);
    }
  }

  /// Re-bloqueo inmediato al navegar a cualquier pantalla operativa fuera de la zona protegida.
  void _enforceHybridAutoLock(String location) {
    final lockState = ref.read(securityLockProvider);
    if (!lockState.unlocked) return;
    final profile = ref.read(authProvider).profile;
    if (!isPathInProtectedZone(location, profile)) {
      Future.microtask(() {
        if (mounted) ref.read(securityLockProvider.notifier).lock();
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final width = MediaQuery.sizeOf(context).width;
    final isWide = width >= 1280;
    final isTablet = width >= 768;
    final collapsed = isWide ? _collapsedPref : true;

    final profile = ref.watch(authProvider.select((s) => s.profile));
    final role = profile?.role;

    // Si cambia el usuario autenticado (o cierra sesión), reseteamos el desbloqueo.
    if (_lastUserId != profile?.id) {
      _lastUserId = profile?.id;
      Future.microtask(() {
        if (mounted) ref.read(securityLockProvider.notifier).lock();
      });
    }

    final overrides =
        ref.watch(currentModuleOverridesProvider).value ??
        const <ModulePermissionOverride>[];
    final lockState = ref.watch(securityLockProvider);
    final settingsLocked =
        isSettingsHubProtectedForProfile(profile) && !lockState.unlocked;
    final isMegadmin = hasRole(role, 'megadmin');

    final sections = getVisibleNavSections(role, overrides, settingsLocked);
    final page = pageData(widget.location);
    final showSettingsBack =
        !isMegadmin && isSettingsHubChildPath(widget.location);

    void toggleMenu() => setState(() {
      if (isWide) {
        _collapsedPref = !_collapsedPref;
      } else {
        _overlayOpen = !_overlayOpen;
      }
    });

    return Listener(
      behavior: HitTestBehavior.translucent,
      onPointerDown: (_) => ref.read(securityLockProvider.notifier).touch(),
      onPointerSignal: (_) => ref.read(securityLockProvider.notifier).touch(),
      child: Scaffold(
        backgroundColor: c.background,
        body: Stack(
          children: [
            Row(
              children: [
                if (isTablet)
                  AppSidebar(
                    sections: sections,
                    location: widget.location,
                    collapsed: collapsed,
                    onToggle: toggleMenu,
                  ),
                Expanded(
                  child: Column(
                    children: [
                      AppTopbar(
                        title: page.title,
                        description: page.description,
                        branch: profile?.branchName,
                        userName: profile?.name,
                        userRole: roleLabels[role],
                        backLabel: showSettingsBack ? 'Volver a Configuración' : null,
                        onBack: showSettingsBack
                            ? () => context.go(RouterName.settings)
                            : null,
                        onToggleMenu: toggleMenu,
                        onLogout: () async {
                          await ref.read(authProvider.notifier).logout();
                          if (context.mounted) {
                            context.go(RouterName.login);
                          }
                        },
                      ),
                      Expanded(
                        child: SafeArea(
                          top: false,
                          child: widget.child,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            if (_overlayOpen) ...[
              Positioned.fill(
                child: GestureDetector(
                  onTap: () => setState(() => _overlayOpen = false),
                  child: ColoredBox(color: c.overlay),
                ),
              ),
              Positioned(
                left: 0,
                top: 0,
                bottom: 0,
                child: DecoratedBox(
                  decoration: const BoxDecoration(boxShadow: AppShadows.lg),
                  child: AppSidebar(
                    sections: sections,
                    location: widget.location,
                    overlay: true,
                    onToggle: () => setState(() => _overlayOpen = false),
                    onNavigate: () => setState(() => _overlayOpen = false),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
