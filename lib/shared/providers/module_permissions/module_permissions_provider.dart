import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:oftal_web/core/data/providers/infrastructure_providers.dart';
import 'package:oftal_web/core/domain/module_permissions.dart';
import 'package:oftal_web/shared/providers/auth_general/auth_provider.dart';
import 'package:oftal_web/shared/providers/auth_general/auth_state.dart';

/// Overrides de permisos para la empresa del usuario autenticado (Riverpod 3 manual, sin codegen).
final currentModuleOverridesProvider =
    FutureProvider<List<ModulePermissionOverride>>((ref) async {
  final session = ref.watch(
    authProvider.select(
      (s) => (
        status: s.status,
        userId: s.profile?.id,
        role: s.profile?.role,
        orgId: s.profile?.organizationId,
      ),
    ),
  );
  if (session.status != AuthStatus.authenticated) return const [];
  if (session.userId == null || session.role == 'megadmin') return const [];
  return ref
      .read(modulePermissionsRemoteDataSourceProvider)
      .listOverrides(organizationId: session.orgId);
});

/// Lista de organizaciones visibles (todas para `megadmin`, solo la propia para otros roles).
final organizationsListProvider = FutureProvider<List<OrganizationSummary>>((ref) async {
  final session = ref.watch(
    authProvider.select((s) => (status: s.status, userId: s.profile?.id)),
  );
  if (session.status != AuthStatus.authenticated || session.userId == null) {
    return const [];
  }
  return ref.read(modulePermissionsRemoteDataSourceProvider).listOrganizations();
});

/// Todos los overrides visibles (útil para métricas del Hub de Empresas de `megadmin`).
final allModuleOverridesProvider =
    FutureProvider<List<ModulePermissionOverride>>((ref) async {
  final session = ref.watch(
    authProvider.select((s) => (status: s.status, userId: s.profile?.id)),
  );
  if (session.status != AuthStatus.authenticated || session.userId == null) {
    return const [];
  }
  return ref.read(modulePermissionsRemoteDataSourceProvider).listOverrides();
});

/// Overrides de una organización concreta (para `RolePermissionsPanel`).
final organizationModuleOverridesProvider =
    FutureProvider.family<List<ModulePermissionOverride>, String>((ref, orgId) async {
  return ref
      .read(modulePermissionsRemoteDataSourceProvider)
      .listOverrides(organizationId: orgId);
});
