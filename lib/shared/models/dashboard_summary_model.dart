import 'package:oftal_web/shared/models/sales_model.dart';
import 'package:oftal_web/shared/utils/db_date.dart';

/// Ventana de tiempo del resumen (= `DashboardPeriod` de Angular).
enum DashboardPeriod {
  today('today', 'Hoy', 'vs ayer', 'hoy', 'de hoy'),
  week('week', '7 días', 'vs los 7 días previos', 'en 7 días', 'de los últimos 7 días'),
  month('month', 'Mes', 'vs el mes anterior', 'en el mes', 'del mes');

  const DashboardPeriod(this.value, this.label, this.compareLabel, this.noun, this.of);
  final String value;
  final String label;
  /// Contra qué se compara ("vs ayer").
  final String compareLabel;
  /// Dentro de una frase ("ventas en 7 días").
  final String noun;
  /// Detrás de "de" ("Métodos de pago de hoy").
  final String of;

  static DashboardPeriod parse(String? v) =>
      values.firstWhere((p) => p.value == v, orElse: () => today);
}

/// Un indicador con su comparación y su tendencia (mini gráfica).
class KpiTrend {
  const KpiTrend(this.total, this.previousTotal, this.series, [this.count = 0]);
  final double total;
  final double previousTotal;
  final List<double> series;
  final int count;

  factory KpiTrend.fromJson(Map<String, dynamic> j) => KpiTrend(
    _num(j['total']),
    _num(j['previous_total']),
    [for (final p in (j['series'] as List<dynamic>? ?? [])) _num(p['total'])],
    _num(j['count']).toInt(),
  );

  /// Cambio % frente al periodo anterior; null si no hay base de comparación.
  ({int percent, int direction})? get variation {
    if (previousTotal <= 0) return null;
    final p = ((total - previousTotal) / previousTotal * 100).round();
    return (percent: p.abs(), direction: p.sign);
  }
}

class DashboardDay {
  const DashboardDay(this.date, this.count, this.total);
  final String date;
  final int count;
  final double total;
}

class LabeledAmount {
  const LabeledAmount(this.label, this.total, {this.count = 0, this.units = 0, this.color});
  final String label;
  final double total;
  final int count;
  final int units;
  /// `#RRGGBB` (categorías de egresos).
  final String? color;
}

class CollectionBucket {
  const CollectionBucket(this.key, this.count, this.total);
  /// recent (0–7 días), mid (8–30), old (31+).
  final String key;
  final int count;
  final double total;
}

class DashboardDebt {
  const DashboardDebt(this.sale, this.days);
  final SalesModel sale;
  /// Días desde la venta; null si no tiene fecha.
  final int? days;
}

class LowStockItem {
  const LowStockItem({
    required this.id,
    required this.brand,
    required this.model,
    required this.color,
    required this.description,
    required this.code,
    required this.branch,
    required this.stock,
  });
  final String id;
  final String brand;
  final String model;
  final String color;
  final String description;
  final String code;
  final String branch;
  final int stock;

  /// "OAKLEY MOD-014"; sin marca ni modelo usa la descripción.
  String get name {
    final n = '$brand $model'.trim();
    if (n.isNotEmpty) return n;
    return description.trim().isNotEmpty ? description.trim() : 'Armazón sin nombre';
  }
}

/// Resumen que arma `dashboard_summary()` en la DB, ya filtrado por rol. Un campo `null`
/// significa "este rol no lo puede ver": la tarjeta no se dibuja.
class DashboardSummaryModel {
  const DashboardSummaryModel({
    required this.scope,
    required this.branch,
    required this.today,
    required this.period,
    required this.mySales,
    required this.income,
    required this.receivable,
    required this.patients,
    required this.collectionsTotal,
    required this.collectionsCount,
    required this.buckets,
    required this.topDebts,
    required this.lowStockCount,
    required this.outOfStockCount,
    required this.lowStock,
    required this.topBrands,
    required this.topModels,
    required this.sellerRanking,
    required this.salesByDay,
    required this.paymentMethods,
    required this.expensesMonth,
    required this.recentSales,
  });

  /// mine | branch | all
  final String scope;
  final String? branch;
  /// Hoy en la zona de la empresa (`yyyy-MM-dd`).
  final String today;
  final DashboardPeriod period;
  final KpiTrend mySales;
  final KpiTrend? income;
  final double receivable;
  final int patients;
  final double collectionsTotal;
  final int collectionsCount;
  final List<CollectionBucket> buckets;
  final List<DashboardDebt> topDebts;
  final int lowStockCount;
  final int outOfStockCount;
  final List<LowStockItem> lowStock;
  final List<LabeledAmount> topBrands;
  final List<LabeledAmount> topModels;
  final List<LabeledAmount>? sellerRanking;
  final List<DashboardDay> salesByDay;
  final List<LabeledAmount>? paymentMethods;
  final List<LabeledAmount>? expensesMonth;
  final List<SalesModel> recentSales;

  /// "Tus ventas y las de tu cuenta" / "Sucursal MEDILENT" / "Todas las sucursales".
  String get scopeLabel {
    if (scope == 'mine') return 'Tus ventas y las de tu cuenta';
    if (scope == 'branch') return 'Sucursal ${branch ?? ''}'.trim();
    return branch != null ? 'Sucursal $branch' : 'Todas las sucursales';
  }

  factory DashboardSummaryModel.fromJson(Map<String, dynamic> j) {
    final kpis = j['kpis'] as Map<String, dynamic>;
    final collections = j['collections'] as Map<String, dynamic>? ?? const {};
    final low = j['low_stock'] as Map<String, dynamic>? ?? const {};
    final top = j['top_products'] as Map<String, dynamic>? ?? const {};
    List<dynamic> list(Object? v) => v as List<dynamic>? ?? const [];
    List<LabeledAmount> ranked(Object? v) => [
      for (final r in list(v))
        LabeledAmount(
          r['name'] as String? ?? '',
          _num(r['total']),
          units: _num(r['units']).toInt(),
        ),
    ];

    return DashboardSummaryModel(
      scope: j['scope'] as String? ?? 'mine',
      branch: j['branch'] as String?,
      today: j['today'] as String? ?? '',
      period: DashboardPeriod.parse(j['period'] as String?),
      mySales: KpiTrend.fromJson(kpis['my_sales'] as Map<String, dynamic>),
      income: kpis['income'] == null
          ? null
          : KpiTrend.fromJson(kpis['income'] as Map<String, dynamic>),
      receivable: _num(kpis['receivable']),
      patients: _num(kpis['patients']).toInt(),
      collectionsTotal: _num(collections['total']),
      collectionsCount: _num(collections['count']).toInt(),
      buckets: [
        for (final b in list(collections['buckets']))
          CollectionBucket(b['key'] as String, _num(b['count']).toInt(), _num(b['total'])),
      ],
      topDebts: [
        for (final d in list(collections['top']))
          DashboardDebt(
            SalesModel(
              id: d['id'] as String?,
              folioSale: d['folio'] as String?,
              branch: d['branch'] as String?,
              date: dbDateToLegacy(d['date']),
              updatedDate: d['date'] as String?,
              patient: d['patient'] as String?,
              patientId: d['patient_id'] as String?,
              authorName: d['seller'] as String?,
              total: _num(d['total']),
              discount: _num(d['discount']),
              totalWithDiscount: _num(d['total_with_discount']),
              account: _num(d['account']),
              rest: _num(d['rest']),
            ),
            (d['age_days'] as num?)?.toInt(),
          ),
      ],
      lowStockCount: _num(low['count']).toInt(),
      outOfStockCount: _num(low['out_count']).toInt(),
      lowStock: [
        for (final i in list(low['items']))
          LowStockItem(
            id: '${i['id']}',
            brand: i['brand'] as String? ?? '',
            model: i['model'] as String? ?? '',
            color: i['color'] as String? ?? '',
            description: i['description'] as String? ?? '',
            code: i['code'] as String? ?? '',
            branch: i['branch'] as String? ?? '',
            stock: _num(i['stock']).toInt(),
          ),
      ],
      topBrands: ranked(top['brands']),
      topModels: ranked(top['models']),
      sellerRanking: j['seller_ranking'] == null
          ? null
          : [
              for (final s in list(j['seller_ranking']))
                LabeledAmount(
                  s['name'] as String? ?? '',
                  _num(s['total']),
                  count: _num(s['count']).toInt(),
                ),
            ],
      salesByDay: [
        for (final d in list(j['sales_by_day']))
          DashboardDay(d['date'] as String, _num(d['count']).toInt(), _num(d['total'])),
      ],
      paymentMethods: j['payment_methods'] == null
          ? null
          : [
              for (final m in list(j['payment_methods']))
                LabeledAmount(m['method'] as String? ?? 'otro', _num(m['total'])),
            ],
      expensesMonth: j['expenses_month'] == null
          ? null
          : [
              for (final e in list(j['expenses_month']))
                LabeledAmount(
                  e['category'] as String? ?? '',
                  _num(e['total']),
                  color: e['color'] as String?,
                ),
            ],
      recentSales: [
        for (final s in list(j['recent_sales']))
          SalesModel(
            id: s['id'] as String?,
            folioSale: s['folio'] as String?,
            branch: null,
            date: dbDateToLegacy(s['fecha']),
            updatedDate: s['fecha'] as String?,
            patient: s['patient'] as String?,
            authorName: s['seller'] as String?,
            total: _num(s['total']),
            discount: null,
            totalWithDiscount: null,
            account: null,
            rest: _num(s['rest']),
          ),
      ],
    );
  }
}

/// Una línea de `audit_logs` (solo admin o superior).
class ActivityEntry {
  const ActivityEntry(this.action, this.entityId, this.userEmail, this.detail, this.createdAt);
  final String action;
  final String entityId;
  final String userEmail;
  final Map<String, dynamic> detail;
  final DateTime createdAt;

  factory ActivityEntry.fromJson(Map<String, dynamic> j) => ActivityEntry(
    j['action'] as String? ?? '',
    '${j['entity_id'] ?? ''}',
    j['user_email'] as String? ?? '',
    Map<String, dynamic>.from(j['detail'] as Map? ?? const {}),
    DateTime.parse(j['created_at'] as String).toLocal(),
  );
}

double _num(Object? value) => (value as num?)?.toDouble() ?? 0;
