import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:oftal_web/core/domain/module_permissions.dart';
import 'package:oftal_web/features/dashboard/views/dashboard_view.dart';
import 'package:oftal_web/features/expenses/views/expenses_view.dart';
import 'package:oftal_web/features/sales_history/views/sales_history_view.dart';
import 'package:oftal_web/features/search_patient/views/patient_detail_view.dart';
import 'package:oftal_web/features/search_patient/views/search_patient_view.dart';
import 'package:oftal_web/features/sell/views/sell_view.dart';
import 'package:oftal_web/features/settings/views/appearance/appearance_view.dart';
import 'package:oftal_web/features/settings/views/audit_logs/audit_logs_view.dart';
import 'package:oftal_web/features/settings/views/branches/branches_view.dart';
import 'package:oftal_web/features/settings/views/features/features_view.dart';
import 'package:oftal_web/features/settings/views/mounts/mounts_view.dart';
import 'package:oftal_web/features/settings/views/organizations/organization_detail_view.dart';
import 'package:oftal_web/features/settings/views/organizations/organizations_view.dart';
import 'package:oftal_web/features/settings/views/payments_report/payments_report_view.dart';
import 'package:oftal_web/features/settings/views/resins/resins_view.dart';
import 'package:oftal_web/features/settings/views/role_permissions/role_permissions_view.dart';
import 'package:oftal_web/features/settings/views/sales_by_seller/sales_by_seller_view.dart';
import 'package:oftal_web/features/settings/views/sellers/sellers_view.dart';
import 'package:oftal_web/features/settings/views/settings_hub/settings_hub_view.dart';
import 'package:oftal_web/features/settings/views/users_management/users_management_view.dart';
import 'package:oftal_web/features/views.dart';
import 'package:oftal_web/router/router_name.dart';
import 'package:oftal_web/shared/layouts/auth/auth_layout.dart';
import 'package:oftal_web/shared/layouts/dashboard/dashboard_layout.dart';
import 'package:oftal_web/shared/layouts/dashboard/dashboard_nav.dart';
import 'package:oftal_web/shared/layouts/splash/splash_layout.dart';
import 'package:oftal_web/shared/providers/providers.dart';
import 'package:oftal_web/shared/views/no_modules_enabled_view.dart';
import 'package:oftal_web/shared/views/no_page_found_view.dart';
import 'package:oftal_web/shared/widgets/module_lock_gate.dart';

class _RouterRefreshNotifier extends ChangeNotifier {
  void refresh() => notifyListeners();
}

/// Router principal de la app (Riverpod 3 manual, sin codegen).
final appRouterProvider = Provider<GoRouter>((ref) {
  final refreshNotifier = _RouterRefreshNotifier();
  ref.onDispose(refreshNotifier.dispose);

  ref.listen<AuthState>(authProvider, (_, _) => refreshNotifier.refresh());
  ref.listen<AsyncValue<List<ModulePermissionOverride>>>(
    currentModuleOverridesProvider,
    (_, _) => refreshNotifier.refresh(),
  );

  return GoRouter(
    initialLocation: RouterName.login,
    debugLogDiagnostics: false,
    refreshListenable: refreshNotifier,
    redirect: (context, state) {
      final auth = ref.read(authProvider);
      final status = auth.status;
      final loc = state.matchedLocation;

      final inAuth = loc.startsWith('/auth');
      final inDashboard = loc.startsWith('/dashboard');

      // 1) Mientras verifica, permanece en splash.
      if (status == AuthStatus.checking) {
        return loc == RouterName.splash ? null : RouterName.splash;
      }

      // 2) No autenticado: permite /auth/*; bloquea /dashboard/* y /.
      if (status == AuthStatus.notAuthenticated) {
        if (inDashboard || loc == RouterName.splash) return RouterName.login;
        return null;
      }

      // 3) Autenticado: aplica permisos dinámicos por rol y empresa (`rol_modulo_permisos`).
      if (status == AuthStatus.authenticated) {
        final role = auth.profile?.role;
        final overrides =
            ref.read(currentModuleOverridesProvider).value ??
            const <ModulePermissionOverride>[];
        final fallbackPath =
            getFirstAllowedPath(role, overrides) ?? RouterName.noModules;

        if (inAuth || loc == RouterName.splash) return fallbackPath;
        if (role == null || role.isEmpty) return null;

        // Pantalla de estado sin módulos habilitados: solo si de verdad no hay ninguno.
        if (loc == RouterName.noModules) {
          return fallbackPath == RouterName.noModules ? null : fallbackPath;
        }

        // Rutas exclusivas de megadmin (Empresas, Permisos por rol, Usuarios).
        if (loc == RouterName.organizations ||
            loc.startsWith('${RouterName.organizations}/') ||
            loc == RouterName.rolePermissions ||
            loc == RouterName.usersManagement) {
          return hasRole(role, 'megadmin') ? null : fallbackPath;
        }

        // Hub Configuración (`/dashboard/settings`): accesible si tiene al menos 1 módulo del hub.
        if (loc == RouterName.settings) {
          return hasAnySettingsHubAccess(role, overrides) ? null : fallbackPath;
        }

        // Módulos configurables en `rol_modulo_permisos`.
        final navItem = findNavItemForLocation(loc);
        if (navItem != null) {
          final allowed = navItem.moduleKey != null
              ? hasModuleAccess(role, navItem.moduleKey!, overrides)
              : hasRole(role, navItem.minRole);
          if (!allowed) return fallbackPath;
        }

        return null;
      }

      return null;
    },
    errorBuilder: (context, state) {
      debugPrint('error: ${state.error}');
      return const NoPageFoundView();
    },
    routes: [
      ShellRoute(
        builder: (context, state, child) => const SplashLayout(),
        routes: [
          GoRoute(
            path: RouterName.splash,
            pageBuilder: (context, state) => _fadeRoute(const SplashLayout()),
          ),
        ],
      ),
      ShellRoute(
        builder: (context, state, child) => AuthLayout(child: child),
        routes: [
          GoRoute(
            path: RouterName.login,
            pageBuilder: (context, state) => _fadeRoute(const LoginView()),
          ),
        ],
      ),
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) =>
            DashboardLayout(location: state.uri.path, child: navigationShell),
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: RouterName.dashboard,
                pageBuilder: (context, state) => _fadeRoute(const DashboardView()),
              ),
              GoRoute(
                path: RouterName.noModules,
                pageBuilder: (context, state) => _fadeRoute(const NoModulesEnabledView()),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: RouterName.searchPatient,
                pageBuilder: (context, state) => _fadeRoute(const SearchPatientView()),
                routes: [
                  GoRoute(
                    path: ':id',
                    pageBuilder: (context, state) => _fadeRoute(
                      PatientDetailView(patientId: state.pathParameters['id']!),
                    ),
                  ),
                ],
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: RouterName.settings,
                pageBuilder: (context, state) => _fadeRoute(
                  const ModuleLockGate.settingsHub(child: SettingsHubView()),
                ),
                routes: [
                  GoRoute(
                    path: 'resins',
                    pageBuilder: (context, state) => _fadeRoute(
                      const ModuleLockGate(moduleKey: 'resins', child: ResinsView()),
                    ),
                  ),
                  GoRoute(
                    path: 'mounts',
                    pageBuilder: (context, state) => _fadeRoute(
                      const ModuleLockGate(moduleKey: 'mounts', child: MountsView()),
                    ),
                  ),
                  GoRoute(
                    path: 'payments-report',
                    pageBuilder: (context, state) => _fadeRoute(
                      const ModuleLockGate(
                        moduleKey: 'payments_report',
                        child: PaymentsReportView(),
                      ),
                    ),
                  ),
                  GoRoute(
                    path: 'features',
                    pageBuilder: (context, state) => _fadeRoute(
                      const ModuleLockGate(
                        moduleKey: 'features',
                        child: FeaturesView(),
                      ),
                    ),
                  ),
                  GoRoute(
                    path: 'sellers',
                    pageBuilder: (context, state) => _fadeRoute(
                      const ModuleLockGate(moduleKey: 'sellers', child: SellersView()),
                    ),
                  ),
                  GoRoute(
                    path: 'audit-logs',
                    pageBuilder: (context, state) => _fadeRoute(
                      const ModuleLockGate(
                        moduleKey: 'audit_logs',
                        child: AuditLogsView(),
                      ),
                    ),
                  ),
                  GoRoute(
                    path: 'sales-by-seller',
                    pageBuilder: (context, state) => _fadeRoute(
                      const ModuleLockGate(
                        moduleKey: 'sales_by_seller',
                        child: SalesBySellerView(),
                      ),
                    ),
                    routes: [
                      GoRoute(
                        path: ':name',
                        pageBuilder: (context, state) => _fadeRoute(
                          ModuleLockGate(
                            moduleKey: 'sales_by_seller',
                            child: SellerSalesView(
                              sellerName: state.pathParameters['name']!,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  GoRoute(
                    path: 'appearance',
                    pageBuilder: (context, state) => _fadeRoute(const AppearanceView()),
                  ),
                  GoRoute(
                    path: 'branches',
                    pageBuilder: (context, state) => _fadeRoute(
                      const ModuleLockGate(moduleKey: 'branches', child: BranchesView()),
                    ),
                  ),
                  GoRoute(
                    path: 'organizations',
                    pageBuilder: (context, state) => _fadeRoute(const OrganizationsView()),
                    routes: [
                      GoRoute(
                        path: ':orgId',
                        pageBuilder: (context, state) => _fadeRoute(
                          OrganizationDetailView(
                            orgId: state.pathParameters['orgId']!,
                            tabParam: state.uri.queryParameters['tab'],
                          ),
                        ),
                      ),
                    ],
                  ),
                  GoRoute(
                    path: 'role-permissions',
                    pageBuilder: (context, state) =>
                        _fadeRoute(const RolePermissionsView()),
                  ),
                  GoRoute(
                    path: 'users-management',
                    pageBuilder: (context, state) =>
                        _fadeRoute(const UsersManagementView()),
                  ),
                ],
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: RouterName.sell,
                pageBuilder: (context, state) => _fadeRoute(const SellView()),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: RouterName.salesHistory,
                pageBuilder: (context, state) => _fadeRoute(const SalesHistoryView()),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: RouterName.expenses,
                pageBuilder: (context, state) => _fadeRoute(const ExpensesView()),
              ),
            ],
          ),
        ],
      ),
    ],
  );
});

CustomTransitionPage _fadeRoute(Widget child) {
  return CustomTransitionPage(
    transitionDuration: const Duration(milliseconds: 200),
    child: child,
    transitionsBuilder: (context, animation, secondaryAnimation, child) {
      return FadeTransition(
        opacity: animation,
        child: child,
      );
    },
  );
}
