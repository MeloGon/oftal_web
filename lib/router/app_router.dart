import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:oftal_web/shared/layouts/dashboard/dashboard_nav.dart';
import 'package:oftal_web/features/settings/views/appearance/appearance_view.dart';
import 'package:oftal_web/features/settings/views/branches/branches_view.dart';
import 'package:oftal_web/features/search_patient/views/patient_detail_view.dart';
import 'package:oftal_web/features/dashboard/views/dashboard_view.dart';
import 'package:oftal_web/features/expenses/views/expenses_view.dart';
import 'package:oftal_web/features/sales_history/views/sales_history_view.dart';
import 'package:oftal_web/features/search_patient/views/search_patient_view.dart';
import 'package:oftal_web/features/sell/views/sell_view.dart';
import 'package:oftal_web/features/settings/views/audit_logs/audit_logs_view.dart';
import 'package:oftal_web/features/settings/views/features/features_view.dart';
import 'package:oftal_web/features/settings/views/mounts/mounts_view.dart';
import 'package:oftal_web/features/settings/views/payments_report/payments_report_view.dart';
import 'package:oftal_web/features/settings/views/resins/resins_view.dart';
import 'package:oftal_web/features/settings/views/sales_by_seller/sales_by_seller_view.dart';
import 'package:oftal_web/features/settings/views/users_management/users_management_view.dart';
import 'package:oftal_web/features/views.dart';
import 'package:oftal_web/router/router_name.dart';
import 'package:oftal_web/shared/layouts/auth/auth_layout.dart';
import 'package:oftal_web/shared/layouts/dashboard/dashboard_layout.dart';
import 'package:oftal_web/shared/layouts/splash/splash_layout.dart';
import 'package:oftal_web/shared/providers/providers.dart';
import 'package:oftal_web/shared/views/no_page_found_view.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'app_router.g.dart';

@riverpod
GoRouter appRouter(Ref ref) {
  return GoRouter(
    initialLocation: RouterName.login,
    debugLogDiagnostics: false,
    redirect: (context, state) {
      final status = ref.watch(authProvider).status;
      final loc = state.matchedLocation;

      final inAuth = loc.startsWith('/auth');
      final inDashboard = loc.startsWith('/dashboard');

      // 1) Mientras verifica, no redirijas
      if (status == AuthStatus.checking) return RouterName.splash;

      // 2) Autenticado: permite /dashboard y subrutas; solo bloquea /auth/*
      if (status == AuthStatus.authenticated) {
        if (inAuth) return RouterName.dashboard;
        // Guard por rol (= `roleGuard` de Angular): mismos permisos que el menú.
        final role = ref.read(authProvider).profile?.role;
        final item = dashboardNav
            .expand((s) => s.items)
            .where((i) => !i.exact && i.isActive(loc))
            .firstOrNull;
        if (item != null && role != null && !hasRole(role, item.minRole)) return RouterName.dashboard;
        return null;
      }

      // 3) No autenticado: permite /auth/*; bloquea /dashboard/*
      if (status == AuthStatus.notAuthenticated) {
        return inDashboard ? RouterName.login : null;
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
                // Sin pantalla propia (igual que Angular): cada opción está en el menú.
                redirect: (context, state) => state.uri.path == RouterName.settings ? RouterName.dashboard : null,
                routes: [
                  GoRoute(
                    path: 'resins',
                    pageBuilder: (context, state) => _fadeRoute(const ResinsView()),
                  ),
                  GoRoute(
                    path: 'mounts',
                    pageBuilder: (context, state) => _fadeRoute(const MountsView()),
                  ),
                  GoRoute(
                    path: 'payments-report',
                    pageBuilder: (context, state) => _fadeRoute(const PaymentsReportView()),
                  ),
                  GoRoute(
                    path: 'features',
                    pageBuilder: (context, state) => _fadeRoute(const FeaturesView()),
                  ),
                  GoRoute(
                    path: 'audit-logs',
                    pageBuilder: (context, state) => _fadeRoute(const AuditLogsView()),
                  ),
                  GoRoute(
                    path: 'sales-by-seller',
                    pageBuilder: (context, state) => _fadeRoute(const SalesBySellerView()),
                    routes: [
                      GoRoute(
                        path: ':name',
                        pageBuilder: (context, state) => _fadeRoute(
                          SellerSalesView(sellerName: state.pathParameters['name']!),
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
                    pageBuilder: (context, state) => _fadeRoute(const BranchesView()),
                  ),
                  GoRoute(
                    path: 'users-management',
                    pageBuilder: (context, state) => _fadeRoute(const UsersManagementView()),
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
}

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
