import 'package:supabase_flutter/supabase_flutter.dart';

typedef Branch = ({int id, String name, bool active, String companyId, String companyName});

/// Sucursales (= `SupabaseBranchAdminRepository` de Angular). RLS limita la lista a la
/// empresa del usuario; un megadmin ve todas. Crear y editar pasan por RPC.
class BranchesRemoteDataSource {
  BranchesRemoteDataSource(this.client);
  final SupabaseClient client;

  Future<List<Branch>> list() async {
    final rows = await client
        .from('sucursales')
        .select('id, nombre, activa, organizacion_id, organizaciones(nombre)')
        .order('nombre', ascending: true);
    return [
      for (final r in rows)
        (
          id: r['id'] as int,
          name: r['nombre'] as String,
          active: r['activa'] as bool? ?? true,
          companyId: r['organizacion_id'] as String? ?? '',
          companyName: (r['organizaciones'] as Map?)?['nombre'] as String? ?? '',
        ),
    ];
  }

  Future<void> create(String name, {String? companyId}) =>
      client.rpc('crear_sucursal', params: {'p_nombre': name, 'p_organizacion': companyId});

  Future<void> update(int id, {String? name, bool? active}) =>
      client.rpc('editar_sucursal', params: {'p_id': id, 'p_nombre': name, 'p_activa': active});

  /// Empresa + primera sucursal + su admin en un solo envío (Edge Function, solo megadmin).
  Future<void> createCompany({
    required String name,
    required String branch,
    required String adminName,
    required String adminEmail,
    required String adminPassword,
  }) async {
    try {
      await client.functions.invoke('megadmin-users', body: {
        'action': 'create_organization',
        'nombre': name,
        'sucursal': branch,
        'adminNombre': adminName,
        'adminEmail': adminEmail,
        'adminPassword': adminPassword,
      });
    } on FunctionException catch (e) {
      final d = e.details;
      if (d is Map && d['error'] is String) throw Exception(d['error']);
      rethrow;
    }
  }
}
