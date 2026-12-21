import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:oftal_web/core/domain/module_permissions.dart';
import 'package:oftal_web/router/router_name.dart';
import 'package:oftal_web/shared/layouts/dashboard/dashboard_nav.dart';
import 'package:oftal_web/shared/models/profile_model.dart';

/// Tiempo máximo de inactividad antes de volver a exigir contraseña (5 minutos).
const securityLockInactivityDuration = Duration(minutes: 5);
const _activityThrottle = Duration(seconds: 15);

bool _matchesRoutePrefix(String location, String prefix) =>
    location == prefix || location.startsWith('$prefix/');

/// `true` si el hub `/dashboard/settings` exige contraseña para este perfil.
bool isSettingsHubProtectedForProfile(ProfileModel? profile) =>
    profile != null && profile.role != 'megadmin' && profile.protectSettings;

/// `true` si el Dashboard inicia en Modo Mostrador (cifras protegidas) para este perfil.
bool isDashboardProtectedForProfile(ProfileModel? profile) =>
    profile != null && profile.role != 'megadmin' && profile.protectDashboard;

/// Evalúa si un módulo concreto está protegido por contraseña para el perfil actual.
/// - `megadmin` nunca se bloquea.
/// - Regla anti-trampa: si está activa cualquiera de las dos protecciones (`protectSettings`
///   o `protectDashboard`), `features` (Funcionalidades) siempre exige contraseña.
bool isModuleProtectedForProfile(ProfileModel? profile, String moduleKey) {
  if (profile == null || profile.role == 'megadmin') return false;
  if (moduleKey == 'dashboard') return profile.protectDashboard;
  if (moduleKey == 'features') {
    return profile.protectSettings || profile.protectDashboard;
  }
  if (isSettingsHubModule(moduleKey)) return profile.protectSettings;
  return false;
}

/// Indica si [location] pertenece a la zona protegida activa para el perfil.
/// Al navegar fuera de esta zona (p. ej. a `Nueva venta` o `Buscar paciente`),
/// el re-bloqueo híbrido vuelve a cerrar el candado automáticamente.
bool isPathInProtectedZone(String location, ProfileModel? profile) {
  if (profile == null || profile.role == 'megadmin') return false;
  if (location == RouterName.dashboard) return profile.protectDashboard;
  if (location == RouterName.settings) return profile.protectSettings;
  if (_matchesRoutePrefix(location, RouterName.features)) {
    return profile.protectSettings || profile.protectDashboard;
  }
  if (settingsHubChildPaths.any((p) => _matchesRoutePrefix(location, p))) {
    return profile.protectSettings;
  }
  return false;
}

class SecurityLockState {
  const SecurityLockState({
    this.unlocked = false,
    this.lastActivityAt,
  });

  final bool unlocked;
  final DateTime? lastActivityAt;
}

/// Estado efímero EN MEMORIA (nunca en `SharedPreferences`): al recargar la página (`F5`)
/// vuelve siempre bloqueado. Riverpod 3 manual, sin codegen.
final securityLockProvider =
    NotifierProvider<SecurityLockNotifier, SecurityLockState>(
      SecurityLockNotifier.new,
    );

class SecurityLockNotifier extends Notifier<SecurityLockState> {
  Timer? _timer;
  DateTime? _lastTouchRecorded;

  @override
  SecurityLockState build() {
    ref.onDispose(() {
      _timer?.cancel();
      _timer = null;
    });
    return const SecurityLockState();
  }

  void _scheduleExpiration() {
    _timer?.cancel();
    _timer = Timer(securityLockInactivityDuration, checkExpiration);
  }

  void unlock() {
    final now = DateTime.now();
    _lastTouchRecorded = now;
    state = SecurityLockState(unlocked: true, lastActivityAt: now);
    _scheduleExpiration();
  }

  void touch() {
    if (!state.unlocked) return;
    final now = DateTime.now();
    final last = state.lastActivityAt;
    if (last != null && now.difference(last) >= securityLockInactivityDuration) {
      lock();
      return;
    }
    if (_lastTouchRecorded != null &&
        now.difference(_lastTouchRecorded!) < _activityThrottle) {
      return;
    }
    _lastTouchRecorded = now;
    state = SecurityLockState(unlocked: true, lastActivityAt: now);
    _scheduleExpiration();
  }

  void checkExpiration() {
    if (!state.unlocked || state.lastActivityAt == null) return;
    if (DateTime.now().difference(state.lastActivityAt!) >=
        securityLockInactivityDuration) {
      lock();
    }
  }

  void lock() {
    _timer?.cancel();
    _timer = null;
    _lastTouchRecorded = null;
    if (!state.unlocked && state.lastActivityAt == null) return;
    state = const SecurityLockState();
  }
}
