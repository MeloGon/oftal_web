import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:oftal_web/shared/models/shared_models.dart';

typedef ManagedSeller = ({
  int id,
  String name,
  bool active,
  String companyId,
  String companyName,
});

abstract class SellerRemoteDataSource {
  /// Vendedores activos de la empresa (usado en Nueva venta y filtro principal de Historial).
  Future<List<SellerModel>> getSellers();

  /// Catálogo completo de vendedores (activos e inactivos) para Administración y Hub de Empresas.
  Future<List<ManagedSeller>> listManaged();

  Future<void> createSeller({required String name, String? companyId});

  Future<void> updateSeller({required int id, String? name, bool? active});

  /// Exclusivo de `megadmin` (validado en servidor con `es_megadmin()`).
  Future<void> deleteSeller(int id);
}

class SellerRemoteDataSourceImpl implements SellerRemoteDataSource {
  final SupabaseClient client;
  SellerRemoteDataSourceImpl(this.client);

  @override
  Future<List<SellerModel>> getSellers() async {
    final response = await client
        .from('vendedores')
        .select('id, nombre')
        .eq('activo', true)
        .order('nombre', ascending: true);
    return response.map((json) => SellerModel.fromJson(json)).toList();
  }

  @override
  Future<List<ManagedSeller>> listManaged() async {
    final rows = await client
        .from('vendedores')
        .select('id, nombre, activo, organizacion_id, organizaciones(nombre)')
        .order('nombre', ascending: true);
    return [
      for (final r in rows)
        (
          id: (r['id'] as num).toInt(),
          name: r['nombre'] as String? ?? '',
          active: r['activo'] as bool? ?? true,
          companyId: r['organizacion_id'] as String? ?? '',
          companyName: _extractCompanyName(r['organizaciones']),
        ),
    ];
  }

  @override
  Future<void> createSeller({required String name, String? companyId}) async {
    await client.rpc(
      'crear_vendedor',
      params: {'p_nombre': name, 'p_organizacion': companyId},
    );
  }

  @override
  Future<void> updateSeller({
    required int id,
    String? name,
    bool? active,
  }) async {
    await client.rpc(
      'editar_vendedor',
      params: {'p_id': id, 'p_nombre': name, 'p_activo': active},
    );
  }

  @override
  Future<void> deleteSeller(int id) async {
    await client.rpc('eliminar_vendedor', params: {'p_id': id});
  }

  static String _extractCompanyName(Object? raw) {
    if (raw is Map) return raw['nombre'] as String? ?? '';
    if (raw is List && raw.isNotEmpty && raw.first is Map) {
      return (raw.first as Map)['nombre'] as String? ?? '';
    }
    return '';
  }
}
