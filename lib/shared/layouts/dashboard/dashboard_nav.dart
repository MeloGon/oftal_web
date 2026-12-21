import 'package:flutter/widgets.dart';
import 'package:oftal_web/core/domain/module_permissions.dart';
import 'package:oftal_web/router/router_name.dart';
import 'package:shadcn_ui/shadcn_ui.dart';

/// Roles de `perfiles.rol`, de menor a mayor permiso.
const roles = ['vendedor', 'supervisor', 'admin', 'megadmin'];

/// ¿[role] tiene al menos los permisos de [min]? (`admin` cumple `supervisor`).
bool hasRole(String? role, String min) =>
    roles.indexOf(role ?? '') >= roles.indexOf(min);

const roleLabels = {
  'vendedor': 'Vendedor',
  'supervisor': 'Supervisor',
  'admin': 'Admin',
  'megadmin': 'Megadmin',
};

class NavItem {
  const NavItem(
    this.label,
    this.icon,
    this.path,
    this.minRole, {
    this.moduleKey,
    this.exact = false,
    this.matchPaths = const [],
    this.locked = false,
  });

  final String label;
  final IconData icon;
  final String path;
  final String minRole;

  /// Clave configurable en `rol_modulo_permisos`. Si es `null`, se rige solo por [minRole].
  final String? moduleKey;

  /// Activo solo si la ruta es exactamente esta (`/dashboard` es prefijo de todo).
  final bool exact;

  /// Prefijos adicionales que marcan este ítem como activo (p. ej. `Configuración` y sus subrutas).
  final List<String> matchPaths;

  /// Muestra un candado sutil en el sidebar cuando la sección exige contraseña para abrirse.
  final bool locked;

  bool isActive(String location) {
    if (matchPaths.isNotEmpty) {
      return matchPaths.any(
        (prefix) => prefix == RouterName.settings
            ? location == RouterName.settings
            : location == prefix || location.startsWith('$prefix/'),
      );
    }
    return exact ? location == path : location == path || location.startsWith('$path/');
  }
}

class NavSection {
  const NavSection(this.title, this.items);
  final String title;
  final List<NavItem> items;
}

/// Menú lateral completo, sincronizado con `oftal_react/src/layouts/dashboard-nav.ts`.
const dashboardNav = [
  NavSection('Menú', [
    NavItem('Dashboard', LucideIcons.layoutDashboard, RouterName.dashboard, 'vendedor', moduleKey: 'dashboard', exact: true),
    NavItem('Buscar paciente', LucideIcons.search, RouterName.searchPatient, 'vendedor', moduleKey: 'search_patient'),
    NavItem('Nueva venta', LucideIcons.shoppingCart, RouterName.sell, 'vendedor', moduleKey: 'sell'),
    NavItem('Historial de ventas', LucideIcons.receipt, RouterName.salesHistory, 'vendedor', moduleKey: 'sales_history'),
    NavItem('Egresos', LucideIcons.wallet, RouterName.expenses, 'vendedor', moduleKey: 'expenses'),
    NavItem('Apariencia', LucideIcons.palette, RouterName.appearance, 'vendedor', moduleKey: 'appearance'),
  ]),
  NavSection('Inventario', [
    NavItem('Resinas', LucideIcons.glasses, RouterName.resins, 'admin', moduleKey: 'resins'),
    NavItem('Armazones', LucideIcons.scanEye, RouterName.mounts, 'admin', moduleKey: 'mounts'),
  ]),
  NavSection('Reportes', [
    NavItem('Ingresos y egresos', LucideIcons.handCoins, RouterName.paymentsReport, 'supervisor', moduleKey: 'payments_report'),
    NavItem('Ventas por vendedor', LucideIcons.chartColumn, RouterName.salesBySeller, 'admin', moduleKey: 'sales_by_seller'),
  ]),
  NavSection('Administración', [
    NavItem('Funcionalidades', LucideIcons.slidersHorizontal, RouterName.features, 'supervisor', moduleKey: 'features'),
    NavItem('Vendedores', LucideIcons.userCheck, RouterName.sellers, 'admin', moduleKey: 'sellers'),
    NavItem('Sucursales', LucideIcons.store, RouterName.branches, 'admin', moduleKey: 'branches'),
    NavItem('Auditoría', LucideIcons.shieldCheck, RouterName.auditLogs, 'admin', moduleKey: 'audit_logs'),
  ]),
  NavSection('Súper administración', [
    NavItem('Empresas', LucideIcons.building2, RouterName.organizations, 'megadmin'),
    NavItem('Usuarios', LucideIcons.users, RouterName.usersManagement, 'megadmin'),
  ]),
];

const settingsHubChildPaths = <String>[
  RouterName.resins,
  RouterName.mounts,
  RouterName.paymentsReport,
  RouterName.salesBySeller,
  RouterName.features,
  RouterName.sellers,
  RouterName.branches,
  RouterName.auditLogs,
];

bool isSettingsHubChildPath(String location) =>
    settingsHubChildPaths.contains(location);

/// Secciones que viven dentro del hub `Configuración` (`/dashboard/settings`):
/// Inventario, Reportes y Administración, filtradas por permisos efectivos del rol.
List<NavSection> getVisibleSettingsHubSections(
  String? role, [
  List<ModulePermissionOverride> overrides = const [],
]) {
  return [
    for (final s in dashboardNav)
      NavSection(s.title, [
        for (final item in s.items)
          if (item.moduleKey != null &&
              isSettingsHubModule(item.moduleKey!) &&
              hasModuleAccess(role, item.moduleKey!, overrides))
            item,
      ]),
  ].where((s) => s.items.isNotEmpty).toList();
}

/// Filtra secciones e ítems visibles según el rol y los overrides de la empresa.
/// - `megadmin` conserva todas las secciones directas en el sidebar.
/// - El resto de roles agrupa Inventario, Reportes y Administración en un único ítem `Configuración`.
List<NavSection> getVisibleNavSections(
  String? role, [
  List<ModulePermissionOverride> overrides = const [],
  bool settingsLocked = false,
]) {
  if (role == null || role.isEmpty) return const [];

  if (role == 'megadmin') {
    return [
      for (final s in dashboardNav)
        NavSection(s.title, [
          for (final item in s.items)
            if (item.moduleKey != null
                ? hasModuleAccess(role, item.moduleKey!, overrides)
                : hasRole(role, item.minRole))
              item,
        ]),
    ].where((s) => s.items.isNotEmpty).toList();
  }

  final menuSection = dashboardNav.first;
  final visibleMenuItems = [
    for (final item in menuSection.items)
      if (item.moduleKey != null
          ? hasModuleAccess(role, item.moduleKey!, overrides)
          : hasRole(role, item.minRole))
        item,
  ];

  final settingsHubSections = getVisibleSettingsHubSections(role, overrides);
  final visibleSettingsPaths = [
    for (final s in settingsHubSections)
      for (final item in s.items) item.path,
  ];

  final result = <NavSection>[];
  if (visibleMenuItems.isNotEmpty) {
    result.add(NavSection(menuSection.title, visibleMenuItems));
  }
  if (visibleSettingsPaths.isNotEmpty) {
    result.add(
      NavSection('Gestión', [
        NavItem(
          'Configuración',
          LucideIcons.settings,
          RouterName.settings,
          'vendedor',
          matchPaths: [RouterName.settings, ...visibleSettingsPaths],
          locked: settingsLocked,
        ),
      ]),
    );
  }
  return result;
}

/// Primera ruta accesible para un rol (evita bucles si `dashboard` está desactivado).
String? getFirstAllowedPath(
  String? role, [
  List<ModulePermissionOverride> overrides = const [],
]) {
  final sections = getVisibleNavSections(role, overrides);
  if (sections.isEmpty || sections.first.items.isEmpty) return null;
  return sections.first.items.first.path;
}

/// Resuelve el `NavItem` correspondiente a una ruta (si existe en `dashboardNav`).
NavItem? findNavItemForLocation(String location) {
  for (final section in dashboardNav) {
    for (final item in section.items) {
      if (item.isActive(location)) return item;
    }
  }
  return null;
}

/// Título y descripción de cada pantalla.
({String title, String? description}) pageData(String location) {
  final exact = _pages[location];
  if (exact != null) return exact;
  if (location.startsWith('${RouterName.organizations}/')) {
    return (
      title: 'Empresa',
      description: 'Sucursales, vendedores y permisos por rol de la empresa seleccionada.',
    );
  }
  if (location.startsWith('${RouterName.salesBySeller}/')) {
    return (
      title: 'Ventas por vendedor',
      description: 'Ventas de un vendedor en el mes elegido.',
    );
  }
  if (location.startsWith('${RouterName.searchPatient}/')) {
    return (
      title: 'Paciente',
      description: 'Ficha del paciente: revisiones, ventas y pagos.',
    );
  }
  return (title: 'Dashboard', description: 'Resumen de tu sucursal.');
}

const _pages = <String, ({String title, String? description})>{
  RouterName.dashboard: (
    title: 'Dashboard',
    description: 'Resumen de tu sucursal.',
  ),
  RouterName.searchPatient: (
    title: 'Buscar paciente',
    description: 'Busca y gestiona los registros de pacientes.',
  ),
  RouterName.expenses: (
    title: 'Egresos',
    description: 'Registra y consulta los gastos de la sucursal.',
  ),
  RouterName.salesHistory: (
    title: 'Historial de ventas',
    description: 'Consulta y filtra las ventas registradas.',
  ),
  RouterName.sell: (
    title: 'Nueva venta',
    description: 'Registra una venta en 3 pasos.',
  ),
  RouterName.settings: (
    title: 'Configuración',
    description: 'Inventario, reportes y administración de tu óptica.',
  ),
  RouterName.resins: (
    title: 'Resinas',
    description: 'Inventario de resinas y sus precios.',
  ),
  RouterName.mounts: (
    title: 'Armazones',
    description: 'Inventario de armazones.',
  ),
  RouterName.paymentsReport: (
    title: 'Ingresos y egresos',
    description: 'Reporte de pagos y gastos por periodo.',
  ),
  RouterName.salesBySeller: (
    title: 'Ventas por vendedor',
    description: 'Ventas agrupadas por vendedor.',
  ),
  RouterName.features: (
    title: 'Funcionalidades',
    description: 'Permisos de vendedores y funciones de la app.',
  ),
  RouterName.sellers: (
    title: 'Vendedores',
    description: 'Activa, desactiva o agrega vendedores disponibles para ventas e historial.',
  ),
  RouterName.auditLogs: (
    title: 'Auditoría',
    description: 'Historial de cambios en ventas, pagos y catálogo.',
  ),
  RouterName.appearance: (
    title: 'Apariencia',
    description: 'Color primario, tema y densidad de la interfaz.',
  ),
  RouterName.branches: (
    title: 'Sucursales',
    description: 'Crea, renombra y cierra las sucursales de tu empresa.',
  ),
  RouterName.organizations: (
    title: 'Empresas',
    description: 'Administra organizaciones, sus sucursales, vendedores y permisos por rol.',
  ),
  RouterName.usersManagement: (
    title: 'Usuarios',
    description: 'Crea, edita y desactiva usuarios; restablece su contraseña.',
  ),
  RouterName.rolePermissions: (
    title: 'Permisos por rol',
    description: 'Activa o desactiva a qué módulos puede acceder cada rol en cada empresa.',
  ),
  RouterName.noModules: (
    title: 'Sin acceso',
    description: 'No hay módulos habilitados para tu rol.',
  ),
};
