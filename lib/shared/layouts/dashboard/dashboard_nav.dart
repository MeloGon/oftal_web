import 'package:flutter/widgets.dart';
import 'package:oftal_web/router/router_name.dart';
import 'package:shadcn_ui/shadcn_ui.dart';

/// Roles de `perfiles.rol`, de menor a mayor permiso (= `ROLES` de Angular).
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
  const NavItem(this.label, this.icon, this.path, this.minRole, {this.exact = false});
  final String label;
  final IconData icon;
  final String path;
  final String minRole;
  /// Activo solo si la ruta es exactamente esta (`/dashboard` es prefijo de todo).
  final bool exact;

  bool isActive(String location) =>
      exact ? location == path : location == path || location.startsWith('$path/');
}

class NavSection {
  const NavSection(this.title, this.items);
  final String title;
  final List<NavItem> items;
}

/// Menú lateral (C-20), mismas secciones y permisos que `dashboard-nav.ts` de Angular.
const dashboardNav = [
  NavSection('Menú', [
    NavItem('Dashboard', LucideIcons.layoutDashboard, RouterName.dashboard, 'vendedor', exact: true),
    NavItem('Buscar paciente', LucideIcons.search, RouterName.searchPatient, 'vendedor'),
    NavItem('Nueva venta', LucideIcons.shoppingCart, RouterName.sell, 'vendedor'),
    NavItem('Historial de ventas', LucideIcons.receipt, RouterName.salesHistory, 'vendedor'),
    NavItem('Egresos', LucideIcons.wallet, RouterName.expenses, 'vendedor'),
    NavItem('Apariencia', LucideIcons.palette, RouterName.appearance, 'vendedor'),
  ]),
  NavSection('Inventario', [
    NavItem('Resinas', LucideIcons.glasses, RouterName.resins, 'admin'),
    NavItem('Armazones', LucideIcons.scanEye, RouterName.mounts, 'admin'),
  ]),
  NavSection('Reportes', [
    NavItem('Ingresos y egresos', LucideIcons.handCoins, RouterName.paymentsReport, 'supervisor'),
    NavItem('Ventas por vendedor', LucideIcons.chartColumn, RouterName.salesBySeller, 'admin'),
  ]),
  NavSection('Administración', [
    NavItem('Funcionalidades', LucideIcons.slidersHorizontal, RouterName.features, 'supervisor'),
    NavItem('Sucursales', LucideIcons.store, RouterName.branches, 'admin'),
    NavItem('Auditoría', LucideIcons.shieldCheck, RouterName.auditLogs, 'admin'),
  ]),
  NavSection('Súper administración', [
    NavItem('Usuarios', LucideIcons.users, RouterName.usersManagement, 'megadmin'),
  ]),
];

/// Título y descripción de cada pantalla (los `data` de `app.routes.ts` de Angular).
({String title, String? description}) pageData(String location) {
  for (final entry in _pages.entries) {
    if (location == entry.key) return entry.value;
  }
  if (location.startsWith('${RouterName.salesBySeller}/')) {
    return (title: 'Ventas por vendedor', description: 'Ventas de un vendedor en el mes elegido.');
  }
  if (location.startsWith('${RouterName.searchPatient}/')) {
    return (title: 'Paciente', description: 'Ficha del paciente: revisiones, ventas y pagos.');
  }
  return (title: 'Dashboard', description: 'Resumen de tu sucursal.');
}

const _pages = <String, ({String title, String? description})>{
  RouterName.searchPatient: (title: 'Buscar paciente', description: 'Busca y gestiona los registros de pacientes.'),
  RouterName.expenses: (title: 'Egresos', description: 'Registra y consulta los gastos de la sucursal.'),
  RouterName.salesHistory: (title: 'Historial de ventas', description: 'Consulta y filtra las ventas registradas.'),
  RouterName.sell: (title: 'Nueva venta', description: 'Registra una venta en 3 pasos.'),
  RouterName.resins: (title: 'Resinas', description: 'Inventario de resinas y sus precios.'),
  RouterName.mounts: (title: 'Armazones', description: 'Inventario de armazones.'),
  RouterName.paymentsReport: (title: 'Ingresos y egresos', description: 'Reporte de pagos y gastos por periodo.'),
  RouterName.salesBySeller: (title: 'Ventas por vendedor', description: 'Ventas agrupadas por vendedor.'),
  RouterName.features: (title: 'Funcionalidades', description: 'Permisos de vendedores y funciones de la app.'),
  RouterName.auditLogs: (title: 'Auditoría', description: 'Historial de cambios en ventas, pagos y catálogo.'),
  RouterName.appearance: (title: 'Apariencia', description: 'Color primario, tema y densidad de la interfaz.'),
  RouterName.branches: (title: 'Sucursales', description: 'Crea, renombra y cierra las sucursales de tu empresa.'),
  RouterName.usersManagement: (title: 'Usuarios', description: 'Crea, edita y desactiva usuarios; restablece su contraseña.'),
};
