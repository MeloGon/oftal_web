class RouterName {
  static const String dashboard = '/dashboard';
  static const String settings = '/dashboard/settings';
  static const String resins = '/dashboard/settings/resins';
  static const String mounts = '/dashboard/settings/mounts';
  static const String paymentsReport = '/dashboard/settings/payments-report';
  static const String salesBySeller = '/dashboard/settings/sales-by-seller';
  static const String features = '/dashboard/settings/features';
  static const String sellers = '/dashboard/settings/sellers';
  static const String auditLogs = '/dashboard/settings/audit-logs';
  static const String appearance = '/dashboard/settings/appearance';
  static const String branches = '/dashboard/settings/branches';
  static const String organizations = '/dashboard/settings/organizations';
  static const String usersManagement = '/dashboard/settings/users-management';
  static const String rolePermissions = '/dashboard/settings/role-permissions';
  static const String sell = '/dashboard/sell';
  static const String salesHistory = '/dashboard/sales-history';
  static const String expenses = '/dashboard/expenses';
  static const String searchPatient = '/dashboard/search-patient';
  static const String noModules = '/dashboard/no-modules';
  static const String login = '/auth/login';
  static const String splash = '/';

  static String organizationDetail(String orgId, {String? tab}) {
    final base = '$organizations/$orgId';
    return tab != null && tab.isNotEmpty ? '$base?tab=$tab' : base;
  }
}
