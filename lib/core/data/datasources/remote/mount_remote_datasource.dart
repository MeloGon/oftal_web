import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:oftal_web/shared/models/shared_models.dart';
import 'package:oftal_web/shared/utils/escape_like.dart';

abstract class MountRemoteDataSource {
  Future<List<MountModel>> searchMounts(String query);
  Future<({List<MountModel> items, bool hasMore})> fetchPage({
    required int offset,
    required int limit,
  });
  Future<MountModel> insertMount(MountModel mount);
  Future<void> updateMount(MountModel mount);
  /// 'deleted' o 'archived'.
  Future<String> deleteMount(String id);
  Future<void> incrementStock(String id);
  /// Para Vender: solo con stock, opcionalmente de una sucursal, paginado con total.
  /// Inventario: stock 'all' | 'low' (1–2) | 'out' (0), los de menos stock primero.
  Future<({List<MountModel> items, int total})> listInventory({
    String query = '',
    String? branch,
    String stock = 'all',
    int page = 1,
    int pageSize = 25,
  });
  Future<({int all, int low, int out})> countByStock({String query = '', String? branch});
  Future<({List<MountModel> items, int total})> searchForSale({
    String query = '',
    String? branch,
    int page = 1,
    int pageSize = 10,
  });
}

class MountRemoteDataSourceImpl implements MountRemoteDataSource {
  final SupabaseClient client;
  MountRemoteDataSourceImpl(this.client);

  /// Armazones activos: los archivados (ya vendidos y dados de baja) no salen.
  PostgrestFilterBuilder<List<Map<String, dynamic>>> _activeMounts() =>
      client.from('armazones').select(mountColumns).isFilter('archivado_en', null);

  @override
  Future<List<MountModel>> searchMounts(String query) async {
    final escaped = escapeLikeInOr(query.trim());
    final response = await _activeMounts()
        .or('marca.ilike.%$escaped%,modelo.ilike.%$escaped%')
        .order('marca', ascending: true)
        .limit(50);
    return response.map((json) => MountModel.fromJson(json)).toList();
  }

  @override
  Future<({List<MountModel> items, bool hasMore})> fetchPage({
    required int offset,
    required int limit,
  }) async {
    final end = offset + limit - 1;
    final response = await _activeMounts()
        .order('creado_el', ascending: false)
        .order('id', ascending: false)
        .range(offset, end);
    final items = response.map((json) => MountModel.fromJson(json)).toList();
    return (items: items, hasMore: items.length == limit);
  }

  @override
  Future<MountModel> insertMount(MountModel mount) async {
    // Sin id: lo asigna la secuencia; se devuelve el creado (la auditoría usa su id).
    final row = await client.from('armazones').insert(mount.toJson()).select(mountColumns).single();
    return MountModel.fromJson(row);
  }

  @override
  Future<void> updateMount(MountModel mount) async {
    final rows = await client
        .from('armazones')
        .update(mount.toJson())
        .eq('id', mount.id)
        .select('id');
    if (rows.isEmpty) {
      throw Exception(
        'El armazón ya no existe o no tienes permiso para editarlo.',
      );
    }
  }

  /// La DB impide borrar un armazón ya vendido: `remove_mount` lo borra si nunca se
  /// vendió y lo archiva si ya se vendió.
  @override
  Future<String> deleteMount(String id) async {
    final r = await client.rpc('remove_mount', params: {'p_id': id});
    return r == 'archived' ? 'archived' : 'deleted';
  }

  /// Devuelve una unidad al eliminar una venta.
  @override
  Future<void> incrementStock(String id) async {
    final response = await client
        .from('armazones')
        .select('existencias')
        .eq('id', id)
        .maybeSingle();
    if (response == null) return;
    final current = (response['existencias'] as int?) ?? 0;
    await client
        .from('armazones')
        .update({'existencias': current + 1})
        .eq('id', id);
  }

  @override
  Future<({List<MountModel> items, int total})> searchForSale({
    String query = '',
    String? branch,
    int page = 1,
    int pageSize = 10,
  }) async {
    var q = _activeMounts().gt('existencias', 0);
    final text = query.trim();
    if (text.isNotEmpty) {
      final escaped = escapeLikeInOr(text);
      q = q.or('marca.ilike.%$escaped%,modelo.ilike.%$escaped%');
    }
    if (branch != null) q = q.eq('sucursal', branch);
    final from = (page - 1) * pageSize;
    final response = await q
        .order('marca', ascending: true)
        .range(from, from + pageSize - 1)
        .count(CountOption.exact);
    return (
      items: response.data.map((json) => MountModel.fromJson(json)).toList(),
      total: response.count,
    );
  }

  PostgrestFilterBuilder<T> _inventoryFilters<T>(PostgrestFilterBuilder<T> q, String query, String? branch) {
    final text = query.trim();
    if (text.isNotEmpty) {
      final e = escapeLikeInOr(text);
      q = q.or('marca.ilike.%$e%,modelo.ilike.%$e%');
    }
    if (branch != null) q = q.eq('sucursal', branch);
    return q;
  }

  @override
  Future<({List<MountModel> items, int total})> listInventory({
    String query = '',
    String? branch,
    String stock = 'all',
    int page = 1,
    int pageSize = 25,
  }) async {
    var q = _inventoryFilters(_activeMounts(), query, branch);
    if (stock == 'low') q = q.gte('existencias', 1).lte('existencias', 2);
    if (stock == 'out') q = q.eq('existencias', 0);
    final from = (page - 1) * pageSize;
    final response = await q
        .order('existencias', ascending: true)
        .order('marca', ascending: true)
        .range(from, from + pageSize - 1)
        .count(CountOption.exact);
    return (items: response.data.map((j) => MountModel.fromJson(j)).toList(), total: response.count);
  }

  @override
  Future<({int all, int low, int out})> countByStock({String query = '', String? branch}) async {
    PostgrestFilterBuilder<PostgrestList> base() => _inventoryFilters(
      client.from('armazones').select('id').isFilter('archivado_en', null),
      query,
      branch,
    );
    final r = await Future.wait([
      base().count(CountOption.exact),
      base().gte('existencias', 1).lte('existencias', 2).count(CountOption.exact),
      base().eq('existencias', 0).count(CountOption.exact),
    ]);
    return (all: r[0].count, low: r[1].count, out: r[2].count);
  }
}
