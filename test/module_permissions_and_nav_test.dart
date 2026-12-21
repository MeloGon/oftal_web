import 'package:flutter_test/flutter_test.dart';
import 'package:oftal_web/core/domain/module_permissions.dart';
import 'package:oftal_web/router/router_name.dart';
import 'package:oftal_web/shared/layouts/dashboard/dashboard_nav.dart';

void main() {
  group('Permisos dinámicos por rol y navegación (F-001 & F-006)', () {
    test('respeta defaults y overrides por empresa; megadmin siempre tiene acceso', () {
      expect(hasModuleAccess('vendedor', 'resins'), isFalse);
      expect(hasModuleAccess('admin', 'sellers'), isTrue);
      expect(hasModuleAccess('supervisor', 'sellers'), isFalse);

      const overrides = [
        ModulePermissionOverride(
          organizationId: 'org-1',
          role: 'vendedor',
          module: 'resins',
          enabled: true,
        ),
        ModulePermissionOverride(
          organizationId: 'org-1',
          role: 'vendedor',
          module: 'dashboard',
          enabled: false,
        ),
      ];

      expect(hasModuleAccess('vendedor', 'resins', overrides), isTrue);
      expect(hasModuleAccess('vendedor', 'dashboard', overrides), isFalse);
      expect(hasModuleAccess('megadmin', 'dashboard', overrides), isTrue);
      expect(countCustomizedPermissions(overrides), 2);
    });

    test('agrupa Inventario, Reportes y Administración bajo Configuración para no-megadmin', () {
      final adminSections = getVisibleNavSections('admin', const [], true);
      expect(adminSections.map((s) => s.title).toList(), ['Menú', 'Gestión']);
      final settingsItem = adminSections[1].items.single;
      expect(settingsItem.path, RouterName.settings);
      expect(settingsItem.locked, isTrue);

      final megadminSections = getVisibleNavSections('megadmin');
      expect(
        megadminSections.map((s) => s.title).toList(),
        ['Menú', 'Inventario', 'Reportes', 'Administración', 'Súper administración'],
      );
    });

    test('getFirstAllowedPath salta dashboard si está desactivado y evita bucle', () {
      const overrides = [
        ModulePermissionOverride(
          organizationId: 'org-1',
          role: 'vendedor',
          module: 'dashboard',
          enabled: false,
        ),
      ];

      expect(getFirstAllowedPath('vendedor', overrides), RouterName.searchPatient);

      final allDisabled = [
        for (final m in appModules)
          ModulePermissionOverride(
            organizationId: 'org-1',
            role: 'vendedor',
            module: m,
            enabled: false,
          ),
      ];
      expect(getFirstAllowedPath('vendedor', allDisabled), isNull);
    });
  });
}
