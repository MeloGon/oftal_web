import 'package:oftal_web/shared/models/shared_models.dart';

/// all | balance (con saldo) | paid (pagadas)
enum SaleStatusFilter { all, balance, paid }

/// Estado del Historial de ventas.
class SalesHistoryState {
  const SalesHistoryState({
    this.items = const [],
    this.total = 0,
    this.counts = (all: 0, balance: 0, paid: 0),
    this.loading = false,
    this.loaded = false,
    this.error,
    this.query = '',
    this.branch,
    this.seller,
    this.date,
    this.status = SaleStatusFilter.all,
    this.page = 1,
    this.pageSize = 25,
    this.changeDateEnabled = true,
    this.activeSellers = const [],
    this.sellers = const [],
    this.includeHistoricalSellers = false,
  });

  final List<SalesModel> items;
  final int total;
  final ({int all, int balance, int paid}) counts;
  final bool loading;
  final bool loaded;
  final String? error;
  final String query;
  final String? branch;

  /// Vendedor elegido en el filtro (null = todos).
  final String? seller;
  final DateTime? date;
  final SaleStatusFilter status;
  final int page;
  final int pageSize;

  /// `app_config.feature_change_date`: apagado de emergencia para toda la empresa.
  final bool changeDateEnabled;

  /// Vendedores activos del catálogo (`public.vendedores` con `activo = true`).
  final List<String> activeSellers;

  /// Vendedores históricos de `sale_sellers()` (cargados al encender `includeHistoricalSellers`).
  final List<({String name, int salesCount})> sellers;

  /// Si es `true`, el selector de Vendedor agrega nombres históricos de `sale_sellers()`.
  final bool includeHistoricalSellers;

  /// Nombres a mostrar en el selector de vendedor según el switch *Históricos*.
  List<String> get visibleSellerNames {
    final result = <String>[];
    final seen = <String>{};
    for (final name in activeSellers) {
      final trimmed = name.trim();
      if (trimmed.isEmpty) continue;
      if (seen.add(trimmed.toLowerCase())) result.add(trimmed);
    }
    if (includeHistoricalSellers) {
      for (final item in sellers) {
        final trimmed = item.name.trim();
        if (trimmed.isEmpty) continue;
        if (seen.add(trimmed.toLowerCase())) result.add(trimmed);
      }
    }
    return result;
  }

  double get pageTotal => items.fold(0, (s, e) => s + (e.totalWithDiscount ?? e.total ?? 0));
  double get pageRest => items.fold(0, (s, e) => s + (e.rest ?? 0));

  SalesHistoryState copyWith({
    List<SalesModel>? items,
    int? total,
    ({int all, int balance, int paid})? counts,
    bool? loading,
    bool? loaded,
    String? error,
    bool clearError = false,
    String? query,
    String? branch,
    bool clearBranch = false,
    String? seller,
    bool clearSeller = false,
    DateTime? date,
    bool clearDate = false,
    SaleStatusFilter? status,
    int? page,
    int? pageSize,
    bool? changeDateEnabled,
    List<String>? activeSellers,
    List<({String name, int salesCount})>? sellers,
    bool? includeHistoricalSellers,
  }) => SalesHistoryState(
    items: items ?? this.items,
    total: total ?? this.total,
    counts: counts ?? this.counts,
    loading: loading ?? this.loading,
    loaded: loaded ?? this.loaded,
    error: clearError ? null : error ?? this.error,
    query: query ?? this.query,
    branch: clearBranch ? null : branch ?? this.branch,
    seller: clearSeller ? null : seller ?? this.seller,
    date: clearDate ? null : date ?? this.date,
    status: status ?? this.status,
    page: page ?? this.page,
    pageSize: pageSize ?? this.pageSize,
    changeDateEnabled: changeDateEnabled ?? this.changeDateEnabled,
    activeSellers: activeSellers ?? this.activeSellers,
    sellers: sellers ?? this.sellers,
    includeHistoricalSellers: includeHistoricalSellers ?? this.includeHistoricalSellers,
  );
}
