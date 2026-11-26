import 'package:oftal_web/core/data/datasources/remote/settings_remote_datasource.dart';
import 'package:oftal_web/core/data/providers/infrastructure_providers.dart';
import 'package:oftal_web/shared/layouts/dashboard/dashboard_nav.dart';
import 'package:oftal_web/shared/providers/providers.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'app_features_provider.g.dart';

class AppFeaturesState {
  const AppFeaturesState({
    this.features = const [],
    this.featuresLoaded = false,
    this.featuresError,
    this.authBranches = const [],
    this.branchesLoaded = false,
    this.branchesError,
    this.vendors = const [],
    this.vendorsLoaded = false,
    this.vendorsError,
    this.saving,
  });

  final List<AppFeature> features;
  final bool featuresLoaded;
  final String? featuresError;
  /// Sucursales donde el descuento de un vendedor exige autorización.
  final List<String> authBranches;
  final bool branchesLoaded;
  final String? branchesError;
  final List<TeamVendor> vendors;
  final bool vendorsLoaded;
  final String? vendorsError;
  /// Clave del interruptor que se está guardando (feature, sucursal o vendedor).
  final String? saving;

  AppFeaturesState copyWith({
    List<AppFeature>? features,
    bool? featuresLoaded,
    String? featuresError,
    List<String>? authBranches,
    bool? branchesLoaded,
    String? branchesError,
    List<TeamVendor>? vendors,
    bool? vendorsLoaded,
    String? vendorsError,
    String? saving,
    bool clearSaving = false,
  }) => AppFeaturesState(
    features: features ?? this.features,
    featuresLoaded: featuresLoaded ?? this.featuresLoaded,
    featuresError: featuresError ?? this.featuresError,
    authBranches: authBranches ?? this.authBranches,
    branchesLoaded: branchesLoaded ?? this.branchesLoaded,
    branchesError: branchesError ?? this.branchesError,
    vendors: vendors ?? this.vendors,
    vendorsLoaded: vendorsLoaded ?? this.vendorsLoaded,
    vendorsError: vendorsError ?? this.vendorsError,
    saving: clearSaving ? null : saving ?? this.saving,
  );
}

/// Funcionalidades (= `AppFeaturesStore` de Angular). Las acciones devuelven el error o null.
@riverpod
class AppFeatures extends _$AppFeatures {
  SettingsRemoteDataSource get _ds => ref.read(settingsRemoteDataSourceProvider);
  bool get isAdmin => hasRole(ref.read(authProvider).profile?.role, 'admin');

  @override
  AppFeaturesState build() {
    Future.microtask(() {
      if (isAdmin) loadFeatures();
      loadBranches();
      loadVendors();
    });
    return const AppFeaturesState();
  }

  Future<void> loadFeatures() async {
    try {
      final f = await _ds.listFeatures();
      if (ref.mounted) state = state.copyWith(features: f, featuresLoaded: true);
    } catch (e) {
      if (ref.mounted) state = state.copyWith(featuresLoaded: true, featuresError: e.toString());
    }
  }

  Future<void> loadBranches() async {
    try {
      final b = await _ds.branchesRequiringDiscountAuth();
      if (ref.mounted) state = state.copyWith(authBranches: b, branchesLoaded: true);
    } catch (e) {
      if (ref.mounted) state = state.copyWith(branchesLoaded: true, branchesError: e.toString());
    }
  }

  Future<void> loadVendors() async {
    try {
      final v = await _ds.listTeamVendors();
      if (ref.mounted) state = state.copyWith(vendors: v, vendorsLoaded: true);
    } catch (e) {
      if (ref.mounted) state = state.copyWith(vendorsLoaded: true, vendorsError: e.toString());
    }
  }

  Future<String?> _run(String key, Future<void> Function() action, Future<void> Function() reload) async {
    state = state.copyWith(saving: key);
    try {
      await action();
      await reload();
      return null;
    } catch (e) {
      return e.toString().replaceFirst(RegExp(r'^Exception: '), '');
    } finally {
      if (ref.mounted) state = state.copyWith(clearSaving: true);
    }
  }

  Future<String?> toggleFeature(String key, bool value) =>
      _run('f:$key', () => _ds.setFeature(key, value), loadFeatures);

  Future<String?> toggleBranch(String branch, bool value) =>
      _run('b:$branch', () => _ds.setBranchDiscountAuth(branch, value), loadBranches);

  Future<String?> toggleVendor(String id, bool value) =>
      _run('v:$id', () => _ds.setVendorChangeDate(id, value), loadVendors);
}
