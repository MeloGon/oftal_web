import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:oftal_web/core/theme/theme.dart';
import 'package:oftal_web/router/router_name.dart';
import 'package:oftal_web/shared/layouts/dashboard/app_sidebar.dart';
import 'package:oftal_web/shared/layouts/dashboard/app_topbar.dart';
import 'package:oftal_web/shared/layouts/dashboard/dashboard_nav.dart';
import 'package:oftal_web/shared/providers/providers.dart';

/// Marco del panel (= `dashboard-layout` de Angular): sidebar + topbar + contenido.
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

  @override
  void didUpdateWidget(DashboardLayout old) {
    super.didUpdateWidget(old);
    if (old.location != widget.location) _overlayOpen = false;
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final width = MediaQuery.sizeOf(context).width;
    final isWide = width >= 1280;
    final isTablet = width >= 768;
    final collapsed = isWide ? _collapsedPref : true;

    final profile = ref.watch(authProvider).profile;
    final role = profile?.role;
    final sections = [
      for (final s in dashboardNav)
        NavSection(s.title, [
          for (final i in s.items)
            if (hasRole(role, i.minRole)) i,
        ]),
    ].where((s) => s.items.isNotEmpty).toList();
    final page = pageData(widget.location);

    void toggleMenu() => setState(() {
      if (isWide) {
        _collapsedPref = !_collapsedPref;
      } else {
        _overlayOpen = !_overlayOpen;
      }
    });

    return Scaffold(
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
                      onToggleMenu: toggleMenu,
                      onLogout: () {
                        ref.read(authProvider.notifier).logout();
                        context.go(RouterName.login);
                      },
                    ),
                    Expanded(child: widget.child),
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
    );
  }
}
