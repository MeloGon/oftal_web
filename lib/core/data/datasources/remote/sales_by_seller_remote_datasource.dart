import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:oftal_web/shared/models/shared_models.dart';
import 'package:oftal_web/shared/utils/db_date.dart';

typedef SellerAggregate = ({String name, int salesCount, double total, double account, double rest});

typedef SellerDetail = ({List<SalesModel> sales, int totalCount, double total, double account, double rest});

/// "Ventas por vendedor": la DB agrupa y pagina (`sales_by_seller_summary` /
/// `sales_by_seller_detail`), en vez de traer todo el mes al navegador. Solo admin+.
class SalesBySellerRemoteDataSource {
  SalesBySellerRemoteDataSource(this.client);
  final SupabaseClient client;

  static double _n(Object? v) => (v as num?)?.toDouble() ?? 0;

  Future<List<SellerAggregate>> summary({required String from, required String to, String? branch}) async {
    final r = Map<String, dynamic>.from(
      await client.rpc('sales_by_seller_summary', params: {'p_from': from, 'p_to': to, 'p_branch': branch}) as Map,
    );
    return [
      for (final s in (r['sellers'] as List<dynamic>? ?? []))
        (
          name: s['name'] as String? ?? '',
          salesCount: (s['sales_count'] as num?)?.toInt() ?? 0,
          total: _n(s['total']),
          account: _n(s['account']),
          rest: _n(s['rest']),
        ),
    ];
  }

  Future<SellerDetail> detail({
    required String from,
    required String to,
    required String sellerName,
    String? branch,
    int page = 1,
    int pageSize = 25,
  }) async {
    final r = Map<String, dynamic>.from(
      await client.rpc(
            'sales_by_seller_detail',
            params: {
              'p_from': from,
              'p_to': to,
              'p_seller_name': sellerName,
              'p_branch': branch,
              'p_page': page,
              'p_page_size': pageSize,
            },
          )
          as Map,
    );
    return (
      sales: [
        for (final s in (r['sales'] as List<dynamic>? ?? []))
          SalesModel(
            id: s['id'] as String?,
            folioSale: s['folio'] as String?,
            branch: s['branch'] as String?,
            date: dbDateToLegacy(s['date']),
            updatedDate: s['date'] as String?,
            patient: s['patient_name'] as String?,
            patientId: s['patient_id'] as String?,
            authorName: s['seller_name'] as String?,
            total: _n(s['total']),
            discount: _n(s['discount']),
            totalWithDiscount: _n(s['total_with_discount']),
            account: _n(s['account']),
            rest: _n(s['rest']),
          ),
      ],
      totalCount: (r['total_count'] as num?)?.toInt() ?? 0,
      total: _n(r['total']),
      account: _n(r['account']),
      rest: _n(r['rest']),
    );
  }
}
