import 'package:oftal_web/shared/models/shared_models.dart';

/// all | balance (con saldo) | paid (pagadas)
enum SaleStatusFilter { all, balance, paid }

/// Estado del Historial de ventas (= `SalesHistoryStore` de Angular).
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
    this.sellers = const [],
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

  /// Opciones del filtro de vendedor (función `sale_sellers`).
  final List<({String name, int salesCount})> sellers;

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
    List<({String name, int salesCount})>? sellers,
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
    sellers: sellers ?? this.sellers,
  );
}
