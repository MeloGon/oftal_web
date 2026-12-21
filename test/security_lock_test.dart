import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:oftal_web/router/router_name.dart';
import 'package:oftal_web/shared/models/profile_model.dart';
import 'package:oftal_web/shared/providers/security_lock/security_lock_provider.dart';

void main() {
  group('Protección con contraseña y regla anti-trampa (F-006)', () {
    test('megadmin nunca se bloquea aunque tenga banderas en true', () {
      const megadmin = ProfileModel(
        id: '1',
        role: 'megadmin',
        protectSettings: true,
        protectDashboard: true,
      );
      expect(isSettingsHubProtectedForProfile(megadmin), isFalse);
      expect(isDashboardProtectedForProfile(megadmin), isFalse);
      expect(isModuleProtectedForProfile(megadmin, 'features'), isFalse);
      expect(isPathInProtectedZone(RouterName.dashboard, megadmin), isFalse);
    });

    test('regla anti-trampa: activar solo protectDashboard también protege features', () {
      const admin = ProfileModel(
        id: '2',
        role: 'admin',
        protectSettings: false,
        protectDashboard: true,
      );
      expect(isModuleProtectedForProfile(admin, 'dashboard'), isTrue);
      expect(isModuleProtectedForProfile(admin, 'features'), isTrue);
      expect(isModuleProtectedForProfile(admin, 'resins'), isFalse);
      expect(isPathInProtectedZone(RouterName.features, admin), isTrue);
      expect(isPathInProtectedZone(RouterName.sell, admin), isFalse);
    });

    test('SecurityLockNotifier inicia bloqueado, desbloquea y vuelve a bloquear en memoria', () {
      final container = ProviderContainer();
      addTearDown(container.dispose);

      expect(container.read(securityLockProvider).unlocked, isFalse);

      container.read(securityLockProvider.notifier).unlock();
      expect(container.read(securityLockProvider).unlocked, isTrue);
      expect(container.read(securityLockProvider).lastActivityAt, isNotNull);

      container.read(securityLockProvider.notifier).lock();
      expect(container.read(securityLockProvider).unlocked, isFalse);
      expect(container.read(securityLockProvider).lastActivityAt, isNull);
    });
  });
}
