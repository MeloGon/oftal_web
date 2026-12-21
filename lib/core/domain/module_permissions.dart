import 'package:oftal_web/shared/layouts/dashboard/dashboard_nav.dart';

/// Roles cuyos permisos de módulos puede personalizar `megadmin` por empresa.
/// `megadmin` conserva siempre acceso total para no poder bloquearse fuera del panel.
const configurableRoles = <String>['vendedor', 'supervisor', 'admin'];

/// Claves estables de módulos configurables (coinciden con el CHECK de `rol_modulo_permisos`).
const appModules = <String>[
  'dashboard',
  'search_patient',
  'sell',
  'sales_history',
  'expenses',
  'appearance',
  'resins',
  'mounts',
  'payments_report',
  'sales_by_seller',
  'features',
  'sellers',
  'branches',
  'audit_logs',
];

/// Módulos agrupados dentro del hub `Configuración` (`/dashboard/settings`) para roles no-`megadmin`.
const settingsHubModules = <String>[
  'resins',
  'mounts',
  'payments_report',
  'sales_by_seller',
  'features',
  'sellers',
  'branches',
  'audit_logs',
];

bool isSettingsHubModule(String moduleKey) => settingsHubModules.contains(moduleKey);

bool hasAnySettingsHubAccess(
  String? role, [
  List<ModulePermissionOverride> overrides = const [],
]) => settingsHubModules.any((m) => hasModuleAccess(role, m, overrides));

class AppModuleMeta {
  const AppModuleMeta({
    required this.key,
    required this.label,
    required this.description,
    required this.section,
    required this.defaultMinRole,
  });

  final String key;
  final String label;
  final String description;
  final String section;
  final String defaultMinRole;
}

const appModuleCatalog = <AppModuleMeta>[
  AppModuleMeta(
    key: 'dashboard',
    label: 'Dashboard',
    description: 'Resumen de ventas, cobranza e indicadores de la sucursal.',
    section: 'Menú',
    defaultMinRole: 'vendedor',
  ),
  AppModuleMeta(
    key: 'search_patient',
    label: 'Buscar paciente',
    description: 'Búsqueda de pacientes, ficha clínica, recetas y pagos.',
    section: 'Menú',
    defaultMinRole: 'vendedor',
  ),
  AppModuleMeta(
    key: 'sell',
    label: 'Nueva venta',
    description: 'Asistente de 3 pasos para registrar ventas y recibos PDF.',
    section: 'Menú',
    defaultMinRole: 'vendedor',
  ),
  AppModuleMeta(
    key: 'sales_history',
    label: 'Historial de ventas',
    description: 'Listado de ventas, detalle, abonos y seguimiento de saldos.',
    section: 'Menú',
    defaultMinRole: 'vendedor',
  ),
  AppModuleMeta(
    key: 'expenses',
    label: 'Egresos',
    description: 'Registro y administración de gastos y categorías.',
    section: 'Menú',
    defaultMinRole: 'vendedor',
  ),
  AppModuleMeta(
    key: 'appearance',
    label: 'Apariencia',
    description: 'Preferencia de tema claro, oscuro o del sistema.',
    section: 'Menú',
    defaultMinRole: 'vendedor',
  ),
  AppModuleMeta(
    key: 'resins',
    label: 'Resinas',
    description: 'Inventario de lentes/resinas y lista de precios.',
    section: 'Inventario',
    defaultMinRole: 'admin',
  ),
  AppModuleMeta(
    key: 'mounts',
    label: 'Armazones',
    description: 'Inventario de armazones, stock y bajas.',
    section: 'Inventario',
    defaultMinRole: 'admin',
  ),
  AppModuleMeta(
    key: 'payments_report',
    label: 'Ingresos y egresos',
    description: 'Reporte consolidado de pagos recibidos y egresos por periodo.',
    section: 'Reportes',
    defaultMinRole: 'supervisor',
  ),
  AppModuleMeta(
    key: 'sales_by_seller',
    label: 'Ventas por vendedor',
    description: 'Resumen de ventas por vendedor, detalle y comisiones.',
    section: 'Reportes',
    defaultMinRole: 'admin',
  ),
  AppModuleMeta(
    key: 'features',
    label: 'Funcionalidades',
    description: 'Interruptores de funciones, descuentos y permisos de vendedores.',
    section: 'Administración',
    defaultMinRole: 'supervisor',
  ),
  AppModuleMeta(
    key: 'sellers',
    label: 'Vendedores',
    description: 'Catálogo de vendedores activos e inactivos para ventas e historial.',
    section: 'Administración',
    defaultMinRole: 'admin',
  ),
  AppModuleMeta(
    key: 'branches',
    label: 'Sucursales',
    description: 'Creación, edición y cierre de sucursales de la empresa.',
    section: 'Administración',
    defaultMinRole: 'admin',
  ),
  AppModuleMeta(
    key: 'audit_logs',
    label: 'Auditoría',
    description: 'Registro histórico de cambios en ventas, pagos y catálogo.',
    section: 'Administración',
    defaultMinRole: 'admin',
  ),
];

final Map<String, AppModuleMeta> _moduleMetaMap = {
  for (final item in appModuleCatalog) item.key: item,
};

class OrganizationSummary {
  const OrganizationSummary({required this.id, required this.name});

  final String id;
  final String name;
}

class ModulePermissionOverride {
  const ModulePermissionOverride({
    required this.organizationId,
    required this.role,
    required this.module,
    required this.enabled,
  });

  final String organizationId;
  final String role;
  final String module;
  final bool enabled;
}

/// Permiso por defecto de un rol antes de aplicar personalizaciones de empresa.
bool getDefaultModuleAccess(String role, String moduleKey) {
  if (role == 'megadmin') return true;
  final meta = _moduleMetaMap[moduleKey];
  return meta != null && hasRole(role, meta.defaultMinRole);
}

/// Construye la matriz efectiva combinando defaults + overrides de la empresa.
Map<String, Map<String, bool>> buildRoleModuleMatrix([
  List<ModulePermissionOverride> overrides = const [],
]) {
  final overrideMap = <String, bool>{
    for (final item in overrides) '${item.role}:${item.module}': item.enabled,
  };
  return {
    for (final role in configurableRoles)
      role: {
        for (final moduleKey in appModules)
          moduleKey:
              overrideMap['$role:$moduleKey'] ??
              getDefaultModuleAccess(role, moduleKey),
      },
  };
}

/// Evalúa si el rol actual tiene acceso al módulo considerando los overrides de su empresa.
bool hasModuleAccess(
  String? role,
  String moduleKey, [
  List<ModulePermissionOverride> overrides = const [],
]) {
  if (role == null || role.isEmpty) return false;
  if (role == 'megadmin') return true;
  for (final item in overrides) {
    if (item.role == role && item.module == moduleKey) {
      return item.enabled;
    }
  }
  return getDefaultModuleAccess(role, moduleKey);
}

/// Cuenta cuántas celdas efectivas difieren de la configuración por defecto.
int countCustomizedPermissions(List<ModulePermissionOverride> overrides) {
  final matrix = buildRoleModuleMatrix(overrides);
  var count = 0;
  for (final role in configurableRoles) {
    for (final moduleKey in appModules) {
      if (matrix[role]![moduleKey] != getDefaultModuleAccess(role, moduleKey)) {
        count++;
      }
    }
  }
  return count;
}
