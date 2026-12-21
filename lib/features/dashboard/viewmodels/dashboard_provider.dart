import 'package:oftal_web/core/data/providers/infrastructure_providers.dart';
import 'package:oftal_web/features/dashboard/viewmodels/dashboard_state.dart';
import 'package:oftal_web/shared/layouts/dashboard/dashboard_nav.dart';
import 'package:oftal_web/shared/models/shared_models.dart';
import 'package:oftal_web/shared/providers/providers.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'dashboard_provider.g.dart';

/// = `DashboardStore` de Angular: resumen por periodo y sucursal + actividad (admin+).
@riverpod
class DashboardProvider extends _$DashboardProvider {
  /// Número de la última carga: una respuesta vieja no pisa a una más nueva.
  int _lastRequest = 0;

  @override
  DashboardState build() {
    Future.microtask(() {
      if (_isDashboardLocked) return;
      load();
      if (isAdmin) loadActivity();
    });
    return const DashboardState();
  }

  bool get _isDashboardLocked {
    final profile = ref.read(authProvider).profile;
    final unlocked = ref.read(securityLockProvider).unlocked;
    return isDashboardProtectedForProfile(profile) && !unlocked;
  }

  bool get isAdmin => hasRole(ref.read(authProvider).profile?.role, 'admin');
  bool get _isVendorOnly => ref.read(authProvider).profile?.role == 'vendedor';

  /// Pide el resumen con la sucursal y el periodo actuales.
  Future<void> load() async {
    if (_isDashboardLocked) return;
    final request = ++_lastRequest;
    final effectivePeriod = _isVendorOnly ? DashboardPeriod.today : state.period;
    state = state.copyWith(isLoading: true, errorMessage: null, period: effectivePeriod);
    final result = await ref
        .read(dashboardRepositoryProvider)
        .getSummary(branch: state.branch, period: effectivePeriod);
    if (request != _lastRequest) return;
    result.fold(
      (f) => state = state.copyWith(isLoading: false, errorMessage: f.message),
      (summary) => state = state.copyWith(isLoading: false, summary: summary),
    );
  }

  Future<void> setPeriod(DashboardPeriod period) async {
    if (_isVendorOnly) return;
    if (period == state.period) return;
    state = state.copyWith(period: period);
    await load();
  }

  /// Solo cambia el resultado para admin o superior; el servidor lo ignora para los demás.
  Future<void> setBranch(String? branch) async {
    if (branch == state.branch) return;
    state = state.copyWith(branch: branch);
    await load();
  }

  Future<void> loadActivity({int limit = 8}) async {
    if (_isDashboardLocked) return;
    final result = await ref
        .read(dashboardRepositoryProvider)
        .getActivity(limit: limit);
    result.fold(
      (f) => state = state.copyWith(activityLoaded: true, activityError: f.message),
      (activity) => state = state.copyWith(
        activity: activity,
        activityLoaded: true,
        activityError: null,
      ),
    );
  }

  Future<void> retry() async {
    await load();
    if (isAdmin) await loadActivity();
  }

  // Called by external refresh button if needed
  Future<void> refresh() => retry();
}
