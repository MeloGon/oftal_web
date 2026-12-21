import 'package:oftal_web/core/domain/module_permissions.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Acceso a `organizaciones` y `rol_modulo_permisos` (RLS en lectura, RPCs en escritura solo `megadmin`).
class ModulePermissionsRemoteDataSource {
  ModulePermissionsRemoteDataSource(this.client);
  final SupabaseClient client;

  Future<List<OrganizationSummary>> listOrganizations() async {
    final rows = await client
        .from('organizaciones')
        .select('id, nombre')
        .order('nombre', ascending: true);
    return [
      for (final r in rows)
        OrganizationSummary(
          id: r['id'] as String,
          name: r['nombre'] as String? ?? '',
        ),
    ];
  }

  Future<List<ModulePermissionOverride>> listOverrides({
    String? organizationId,
  }) async {
    var query = client
        .from('rol_modulo_permisos')
        .select('organizacion_id, rol, modulo, habilitado');
    if (organizationId != null && organizationId.isNotEmpty) {
      query = query.eq('organizacion_id', organizationId);
    }
    final rows = await query;

    final overrides = <ModulePermissionOverride>[];
    for (final r in rows) {
      final orgId = r['organizacion_id'] as String?;
      final role = r['rol'] as String?;
      final module = r['modulo'] as String?;
      final enabled = r['habilitado'] as bool?;
      if (orgId != null &&
          role != null &&
          module != null &&
          enabled != null &&
          configurableRoles.contains(role) &&
          appModules.contains(module)) {
        overrides.add(
          ModulePermissionOverride(
            organizationId: orgId,
            role: role,
            module: module,
            enabled: enabled,
          ),
        );
      }
    }
    return overrides;
  }

  Future<void> setPermission({
    required String organizationId,
    required String role,
    required String module,
    required bool enabled,
  }) async {
    await client.rpc(
      'set_role_module_permission',
      params: {
        'p_organizacion_id': organizationId,
        'p_rol': role,
        'p_modulo': module,
        'p_habilitado': enabled,
      },
    );
  }

  Future<void> resetOrganization(String organizationId) async {
    await client.rpc(
      'reset_role_module_permissions',
      params: {'p_organizacion_id': organizationId},
    );
  }
}
