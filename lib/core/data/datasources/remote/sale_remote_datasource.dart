import 'package:intl/intl.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:oftal_web/shared/models/shared_models.dart';
import 'package:oftal_web/shared/utils/escape_like.dart';

abstract class SaleRemoteDataSource {
  Future<List<SalesModel>> getSalesByDateRange(String from, String to);
  Future<({List<SalesModel> items, bool hasMore})> getSalesPage({
    String? filter,
    String? query,
    bool isDate = false,
    bool onlyPending = false,
    int offset = 0,
    int limit = 20,
  });
  Future<List<SalesModel>> getRecentSales({
    int limit = 20,
    bool onlyPending = false,
  });
  Future<int> countSalesToday({required String authorName});
  Future<int> countPatientsByBranch({required String branch});
  Future<List<String>> getSalesDatesInRange({
    required String branch,
    required String from,
    required String to,
  });
  Future<List<SalesDetailsModel>> getSaleDetails(String saleId);
  Future<SalesModel> createSale({
    required SalesModel sale,
    required List<SalesDetailsModel> items,
    String? discountReason,
    String? paymentMethod,
  });

  /// Elimina la venta por el Edge Function `delete-sale` (transacción en el servidor).
  /// Un vendedor manda las credenciales de un supervisor.
  Future<void> deleteSale(
    String saleId, {
    String? supervisorEmail,
    String? supervisorPassword,
  });

  /// Vendedores con ventas en la empresa (función `sale_sellers`), sin repetir.
  Future<List<({String name, int salesCount})>> listSellers();
  Future<void> updateSaleDate(String saleId, String date);

  /// Historial: paciente o folio, sucursal, fecha (`yyyy-MM-dd`) y estado
  /// (all | balance | paid), paginado con total.
  Future<({List<SalesModel> items, int total})> searchTable({
    String query = '',
    String? branch,
    String? seller,
    String? date,
    String status = 'all',
    int page = 1,
    int pageSize = 25,
  });

  /// Cuántas ventas hay en cada estado con esos mismos filtros.
  Future<({int all, int balance, int paid})> countByStatus({
    String query = '',
    String? branch,
    String? seller,
    String? date,
  });
  Future<({List<SalesModel> items, int total})> getSalesByPatient(
    String patientId, {
    int page = 1,
    int pageSize = 10,
  });
}

class SaleRemoteDataSourceImpl implements SaleRemoteDataSource {
  final SupabaseClient client;
  SaleRemoteDataSourceImpl(this.client);

  @override
  Future<List<SalesModel>> getSalesByDateRange(String from, String to) async {
    final response = await client
        .from('ventas')
        .select(saleColumns)
        .gte('fecha_venta_iso', from)
        .lte('fecha_venta_iso', to)
        .order('autor_nombre', ascending: true)
        .order('fecha_venta_iso', ascending: false);
    return response.map((json) => SalesModel.fromJson(json)).toList();
  }

  /// [filter] es la columna de `ventas` (ver `SalesHistory._getFilter`).
  @override
  Future<({List<SalesModel> items, bool hasMore})> getSalesPage({
    String? filter,
    String? query,
    bool isDate = false,
    bool onlyPending = false,
    int offset = 0,
    int limit = 20,
  }) async {
    var q = client.from('ventas').select(saleColumns);
    if (filter != null && query != null && query.isNotEmpty) {
      if (isDate) {
        q = q.eq(filter, query);
      } else {
        q = q.ilike(filter, '%${escapeLike(query.trim())}%');
      }
    }
    if (onlyPending) q = q.gt('resta', 0);
    final response = await q
        .order('fecha_actualizada', ascending: false)
        // Desempate estable: sin él, dos ventas del mismo día saltan entre páginas.
        .order('id', ascending: false)
        .range(offset, offset + limit);
    final rows = response.map((json) => SalesModel.fromJson(json)).toList();
    final hasMore = rows.length > limit;
    return (
      items: hasMore ? rows.sublist(0, limit) : rows,
      hasMore: hasMore,
    );
  }

  @override
  Future<List<SalesModel>> getRecentSales({
    int limit = 20,
    bool onlyPending = false,
  }) async {
    var q = client.from('ventas').select(saleColumns);
    if (onlyPending) q = q.gt('resta', 0);
    final response = await q.order('fecha_actualizada', ascending: false).order('id', ascending: false).limit(limit);
    return response.map((json) => SalesModel.fromJson(json)).toList();
  }

  @override
  Future<int> countSalesToday({required String authorName}) async {
    final response = await client
        .from('ventas')
        .select('id')
        .eq('autor_nombre', authorName)
        .eq(
          'fecha_actualizada',
          DateFormat('yyyy-MM-dd').format(DateTime.now()),
        )
        .count();
    return response.count;
  }

  @override
  Future<int> countPatientsByBranch({required String branch}) async {
    final response = await client
        .from('pacientes')
        .select('id')
        .eq('sucursal', branch)
        .isFilter('archivado_en', null)
        .count();
    return response.count;
  }

  /// Por `venta_id`, no por folio: en los datos viejos el folio se repite.
  @override
  Future<List<SalesDetailsModel>> getSaleDetails(String saleId) async {
    final response = await client
        .from('venta_items')
        .select(saleItemColumns)
        .eq('venta_id', saleId)
        .order('id', ascending: true);
    return response.map((json) => SalesDetailsModel.fromJson(json)).toList();
  }

  /// Una sola llamada: la DB crea venta, líneas, descuento de stock y pago inicial,
  /// todo o nada. Total, saldo, id y folio los calcula el servidor.
  @override
  Future<SalesModel> createSale({
    required SalesModel sale,
    required List<SalesDetailsModel> items,
    String? discountReason,
    String? paymentMethod,
  }) async {
    final response = await client.rpc(
      'create_sale',
      params: {
        'p_sale': {
          'sucursal': sale.branch,
          'fecha': sale.updatedDate,
          'paciente_id': sale.patientId,
          'paciente_nombre': sale.patient,
          'autor_nombre': sale.authorName,
          'total': sale.total,
          'descuento': sale.discount,
          'motivo_descuento': discountReason,
          'a_cuenta': sale.account,
        },
        'p_items': items.map(_toItemJson).toList(),
        'p_payment': paymentMethod == null ? null : {'metodo_pago': paymentMethod},
      },
    );
    return SalesModel.fromJson(Map<String, Object?>.from(response as Map));
  }

  /// El Edge Function `delete-sale` decide quién puede (supervisor+ directo; vendedor con
  /// supervisor) y llama a `delete_sale`, que devuelve el stock de armazones y borra pagos,
  /// líneas y venta en una sola transacción. Responde `{ error: "mensaje" }` si algo falla.
  @override
  Future<void> deleteSale(
    String saleId, {
    String? supervisorEmail,
    String? supervisorPassword,
  }) async {
    try {
      await client.functions.invoke(
        'delete-sale',
        body: {
          'saleId': saleId,
          'supervisorEmail': ?supervisorEmail,
          'supervisorPassword': ?supervisorPassword,
        },
      );
    } on FunctionException catch (e) {
      final details = e.details;
      if (details is Map && details['error'] is String) {
        throw Exception(details['error']);
      }
      rethrow;
    }
  }

  @override
  Future<List<({String name, int salesCount})>> listSellers() async {
    final rows = await client.rpc('sale_sellers') as List;
    return [
      for (final r in rows.cast<Map>()) (name: r['name'] as String, salesCount: (r['sales_count'] as num).toInt()),
    ];
  }

  @override
  Future<List<String>> getSalesDatesInRange({
    required String branch,
    required String from,
    required String to,
  }) async {
    final response = await client
        .from('ventas')
        .select('fecha_actualizada')
        .eq('sucursal', branch)
        .gte('fecha_actualizada', from)
        .lte('fecha_actualizada', to);
    return response.map((r) => r['fecha_actualizada']?.toString() ?? '').where((d) => d.isNotEmpty).toList();
  }

  /// Igual que Angular: solo `fecha_actualizada`. El trigger de auditoría registra
  /// el cambio y la DB revisa el permiso de cambiar fecha.
  @override
  Future<void> updateSaleDate(String saleId, String date) async {
    final rows = await client.from('ventas').update({'fecha_actualizada': date}).eq('id', saleId).select('id');
    if (rows.isEmpty) {
      throw Exception(
        'La venta ya no existe o no tienes permiso para cambiarla.',
      );
    }
  }

  @override
  Future<({List<SalesModel> items, int total})> getSalesByPatient(
    String patientId, {
    int page = 1,
    int pageSize = 10,
  }) async {
    final from = (page - 1) * pageSize;
    final response = await client
        .from('ventas')
        .select(saleColumns)
        .eq('paciente_id', patientId)
        .order('fecha_actualizada', ascending: false)
        .order('id', ascending: false)
        .range(from, from + pageSize - 1)
        .count(CountOption.exact);
    return (
      items: response.data.map((json) => SalesModel.fromJson(json)).toList(),
      total: response.count,
    );
  }

  PostgrestFilterBuilder<T> _filters<T>(
    PostgrestFilterBuilder<T> q, {
    required String query,
    String? branch,
    String? seller,
    String? date,
  }) {
    final text = query.trim();
    if (text.isNotEmpty) {
      final e = escapeLikeInOr(text);
      q = q.or('paciente_nombre.ilike.%$e%,folio.ilike.%$e%');
    }
    if (branch != null) q = q.eq('sucursal', branch);
    // ilike sin comodines = igual sin distinguir mayúsculas ("MITZI" = "Mitzi").
    if (seller != null) q = q.ilike('autor_nombre', escapeLike(seller));
    if (date != null) q = q.eq('fecha_actualizada', date);
    return q;
  }

  @override
  Future<({List<SalesModel> items, int total})> searchTable({
    String query = '',
    String? branch,
    String? seller,
    String? date,
    String status = 'all',
    int page = 1,
    int pageSize = 25,
  }) async {
    var q = _filters(
      client.from('ventas').select(saleColumns),
      query: query,
      branch: branch,
      seller: seller,
      date: date,
    );
    if (status == 'balance') q = q.gt('resta', 0);
    if (status == 'paid') q = q.eq('resta', 0);
    final from = (page - 1) * pageSize;
    final response = await q
        .order('fecha_actualizada', ascending: false)
        .order('id', ascending: false)
        .range(from, from + pageSize - 1)
        .count(CountOption.exact);
    return (
      items: response.data.map((json) => SalesModel.fromJson(json)).toList(),
      total: response.count,
    );
  }

  @override
  Future<({int all, int balance, int paid})> countByStatus({
    String query = '',
    String? branch,
    String? seller,
    String? date,
  }) async {
    PostgrestFilterBuilder<PostgrestList> base() =>
        _filters(client.from('ventas').select('id'), query: query, branch: branch, seller: seller, date: date);
    final r = await Future.wait([
      base().count(CountOption.exact),
      base().gt('resta', 0).count(CountOption.exact),
      base().eq('resta', 0).count(CountOption.exact),
    ]);
    return (all: r[0].count, balance: r[1].count, paid: r[2].count);
  }
}

/// Una línea nueva con las columnas que acepta `create_sale` (id, venta, folio,
/// paciente y fecha los pone el servidor). Cada línea es una unidad.
Map<String, Object?> _toItemJson(SalesDetailsModel item) {
  if (item.idMount != null && item.idMount!.isNotEmpty) {
    return {
      'id_montura': item.idMount,
      'montura_marca': item.mountBrand,
      'montura_modelo': item.mountModel,
      'montura_color': item.mountColor,
      'montura_texto': item.mountText,
      'montura_cantidad': '1',
      'montura_precio': item.mountPrice,
    };
  }
  return {
    'id_oftalmico': item.idOftalmico,
    'descripcion': item.description,
    'diseno': item.design,
    'linea': item.line,
    'material': item.material,
    'tecnologia': item.technology,
    'texto': item.text,
    'cantidad': '1',
    'precio': item.price,
  };
}
