import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:oftal_web/shared/models/shared_models.dart';
import 'package:oftal_web/shared/utils/escape_like.dart';

abstract class ResinRemoteDataSource {
  Future<List<ResinModel>> searchResins(String query);
  Future<({List<ResinModel> items, bool hasMore})> fetchPage({
    required int offset,
    required int limit,
  });
  Future<ResinModel> insertResin(ResinModel resin);
  Future<void> updateResin(ResinModel resin);
  /// 'deleted' o 'archived'.
  Future<String> deleteResin(int id);
  Future<({List<ResinModel> items, int total})> listInventory({
    String query = '',
    String stock = 'all',
    int page = 1,
    int pageSize = 25,
  });
  Future<({int all, int low, int out})> countByStock({String query = ''});
  Future<({List<ResinModel> items, int total})> searchPage({
    String query = '',
    int page = 1,
    int pageSize = 10,
  });
}

class ResinRemoteDataSourceImpl implements ResinRemoteDataSource {
  final SupabaseClient client;
  ResinRemoteDataSourceImpl(this.client);

  /// Resinas activas: las archivadas (ya vendidas y dadas de baja) no salen.
  PostgrestFilterBuilder<List<Map<String, dynamic>>> _activeResins() =>
      client.from('resinas').select(resinColumns).isFilter('archivado_en', null);

  @override
  Future<List<ResinModel>> searchResins(String query) async {
    final escaped = escapeLikeInOr(query.trim());
    final response = await _activeResins()
        .or('descripcion.ilike.%$escaped%,texto.ilike.%$escaped%')
        .order('descripcion', ascending: true)
        .limit(50);
    return response.map((json) => ResinModel.fromJson(json)).toList();
  }

  @override
  Future<({List<ResinModel> items, bool hasMore})> fetchPage({
    required int offset,
    required int limit,
  }) async {
    final end = offset + limit - 1;
    final response = await _activeResins()
        .order('creado_el', ascending: false)
        .order('id_oftalmico', ascending: false)
        .range(offset, end);
    final items = response.map((json) => ResinModel.fromJson(json)).toList();
    return (items: items, hasMore: items.length == limit);
  }

  @override
  Future<ResinModel> insertResin(ResinModel resin) async {
    // Sin id: lo asigna la secuencia; se devuelve la creada (la auditoría usa su id).
    final row = await client.from('resinas').insert(resin.toJson()).select(resinColumns).single();
    return ResinModel.fromJson(row);
  }

  @override
  Future<void> updateResin(ResinModel resin) async {
    final rows = await client
        .from('resinas')
        .update(resin.toJson())
        .eq('id_oftalmico', resin.id)
        .select('id_oftalmico');
    if (rows.isEmpty) {
      throw Exception(
        'La resina ya no existe o no tienes permiso para editarla.',
      );
    }
  }

  /// `remove_resin` la borra si nunca se vendió y la archiva si ya se vendió.
  @override
  Future<String> deleteResin(int id) async {
    final r = await client.rpc('remove_resin', params: {'p_id': id});
    return r == 'archived' ? 'archived' : 'deleted';
  }

  @override
  Future<({List<ResinModel> items, int total})> searchPage({
    String query = '',
    int page = 1,
    int pageSize = 10,
  }) async {
    var q = _activeResins();
    final text = query.trim();
    if (text.isNotEmpty) {
      final escaped = escapeLikeInOr(text);
      q = q.or('descripcion.ilike.%$escaped%,texto.ilike.%$escaped%');
    }
    final from = (page - 1) * pageSize;
    final response = await q
        .order('descripcion', ascending: true)
        .range(from, from + pageSize - 1)
        .count(CountOption.exact);
    return (
      items: response.data.map((json) => ResinModel.fromJson(json)).toList(),
      total: response.count,
    );
  }

  PostgrestFilterBuilder<T> _inventoryFilters<T>(PostgrestFilterBuilder<T> q, String query) {
    final text = query.trim();
    if (text.isEmpty) return q;
    final e = escapeLikeInOr(text);
    return q.or('descripcion.ilike.%$e%,texto.ilike.%$e%');
  }

  @override
  Future<({List<ResinModel> items, int total})> listInventory({
    String query = '',
    String stock = 'all',
    int page = 1,
    int pageSize = 25,
  }) async {
    var q = _inventoryFilters(_activeResins(), query);
    if (stock == 'low') q = q.gte('cantidad', 1).lte('cantidad', 2);
    if (stock == 'out') q = q.eq('cantidad', 0);
    final from = (page - 1) * pageSize;
    final response = await q
        .order('cantidad', ascending: true)
        .order('descripcion', ascending: true)
        .range(from, from + pageSize - 1)
        .count(CountOption.exact);
    return (items: response.data.map((j) => ResinModel.fromJson(j)).toList(), total: response.count);
  }

  @override
  Future<({int all, int low, int out})> countByStock({String query = ''}) async {
    PostgrestFilterBuilder<PostgrestList> base() =>
        _inventoryFilters(client.from('resinas').select('id_oftalmico').isFilter('archivado_en', null), query);
    final r = await Future.wait([
      base().count(CountOption.exact),
      base().gte('cantidad', 1).lte('cantidad', 2).count(CountOption.exact),
      base().eq('cantidad', 0).count(CountOption.exact),
    ]);
    return (all: r[0].count, low: r[1].count, out: r[2].count);
  }
}
