import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:oftal_web/core/domain/module_permissions.dart';
import 'package:oftal_web/core/theme/app_theme.dart';
import 'package:oftal_web/features/expenses/viewmodels/expenses_provider.dart';
import 'package:oftal_web/features/sales_history/viewmodels/sales_history_provider.dart';
import 'package:oftal_web/features/sell/viewmodels/sell_provider.dart';
import 'package:oftal_web/features/settings/viewmodels/sales_by_seller_provider.dart';
import 'package:oftal_web/router/router_name.dart';
import 'package:oftal_web/shared/layouts/dashboard/app_topbar.dart';
import 'package:oftal_web/shared/models/profile_model.dart';
import 'package:oftal_web/shared/providers/providers.dart';
import 'package:shadcn_ui/shadcn_ui.dart';

class _FakeAuth extends Auth {
  @override
  AuthState build() => const AuthState(
    status: AuthStatus.authenticated,
    profile: ProfileModel(
      id: 'user-1',
      name: 'Admin Test',
      role: 'admin',
      email: 'admin@test.com',
    ),
  );

  @override
  Future<void> logout() async {
    state = const AuthState(status: AuthStatus.notAuthenticated);
    ref.read(securityLockProvider.notifier).lock();
    ref.invalidate(salesHistoryProvider);
    ref.invalidate(expensesProvider);
    ref.invalidate(sellProvider);
    ref.invalidate(salesBySellerProvider);
    ref.invalidate(branchesProvider);
    ref.invalidate(currentModuleOverridesProvider);
    ref.invalidate(organizationsListProvider);
    ref.invalidate(allModuleOverridesProvider);
    ref.invalidate(managedSellersProvider);
    ref.invalidate(activeSellersProvider);
  }
}

class _TestRefreshNotifier extends ChangeNotifier {
  void refresh() => notifyListeners();
}

void main() {
  testWidgets('GoRouter con refreshListenable redirige a /auth/login al cerrar sesión', (
    tester,
  ) async {
    final container = ProviderContainer(
      overrides: [
        authProvider.overrideWith(_FakeAuth.new),
        currentModuleOverridesProvider.overrideWith(
          (ref) async => const <ModulePermissionOverride>[],
        ),
      ],
    );
    addTearDown(container.dispose);

    final refresh = _TestRefreshNotifier();
    addTearDown(refresh.dispose);
    container.listen<AuthState>(authProvider, (_, _) => refresh.refresh());
    container.listen<AsyncValue<List<ModulePermissionOverride>>>(
      currentModuleOverridesProvider,
      (_, _) => refresh.refresh(),
    );

    final router = GoRouter(
      initialLocation: RouterName.dashboard,
      refreshListenable: refresh,
      redirect: (context, state) {
        final status = container.read(authProvider).status;
        final loc = state.uri.path;
        final inAuth = loc.startsWith('/auth');
        if (status == AuthStatus.notAuthenticated) {
          return inAuth ? null : RouterName.login;
        }
        return null;
      },
      routes: [
        GoRoute(
          path: RouterName.login,
          builder: (_, _) => const Scaffold(body: Text('LOGIN_SCREEN')),
        ),
        StatefulShellRoute.indexedStack(
          builder: (_, _, shell) => Scaffold(body: shell),
          branches: [
            StatefulShellBranch(
              routes: [
                GoRoute(
                  path: RouterName.dashboard,
                  builder: (_, _) => const Text('DASHBOARD_SCREEN'),
                ),
              ],
            ),
          ],
        ),
      ],
    );
    addTearDown(router.dispose);

    await tester.pumpWidget(MaterialApp.router(routerConfig: router));
    await tester.pumpAndSettle();
    expect(find.text('DASHBOARD_SCREEN'), findsOneWidget);

    await container.read(authProvider.notifier).logout();
    await tester.pumpAndSettle();

    expect(find.text('LOGIN_SCREEN'), findsOneWidget);
    expect(router.routeInformationProvider.value.uri.path, RouterName.login);

    // Intentar volver a /dashboard sin sesión debe mantenerse en login.
    router.go(RouterName.dashboard);
    await tester.pumpAndSettle();
    expect(find.text('LOGIN_SCREEN'), findsOneWidget);
  });

  testWidgets('AppTopbar dispara onLogout al pulsar Cerrar sesión en el menú de usuario', (
    tester,
  ) async {
    var logoutCalled = false;
    const prefs = ThemePrefs();

    tester.view.devicePixelRatio = 1.0;
    tester.view.physicalSize = const Size(1280, 800);
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      ProviderScope(
        child: ShadApp(
          theme: AppTheme.shad(Brightness.light, prefs),
          materialThemeBuilder: (context, theme) => AppTheme.material(theme, prefs),
          home: Scaffold(
            body: AppTopbar(
              title: 'Dashboard',
              userName: 'Kevyn Melo',
              userRole: 'Admin',
              onToggleMenu: () {},
              onLogout: () => logoutCalled = true,
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Kevyn Melo'));
    await tester.pumpAndSettle();

    expect(find.text('Cerrar sesión'), findsOneWidget);
    await tester.tap(find.text('Cerrar sesión'));
    await tester.pumpAndSettle();

    expect(logoutCalled, isTrue);
  });
}
