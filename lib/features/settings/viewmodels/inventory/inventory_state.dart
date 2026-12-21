/// 'all' | 'low' (1 o 2 unidades) | 'out' (agotado)
enum StockFilter { all, low, out }

/// Estado común de los inventarios (armazones y resinas).
class InventoryState<T> {
  const InventoryState({
    this.items = const [],
    this.total = 0,
    this.counts = (all: 0, low: 0, out: 0),
    this.loading = false,
    this.loaded = false,
    this.error,
    this.query = '',
    this.branch,
    this.stock = StockFilter.all,
    this.page = 1,
    this.pageSize = 25,
  });

  final List<T> items;
  final int total;
  final ({int all, int low, int out}) counts;
  final bool loading;
  final bool loaded;
  final String? error;
  final String query;
  final String? branch;
  final StockFilter stock;
  final int page;
  final int pageSize;

  InventoryState<T> copyWith({
    List<T>? items,
    int? total,
    ({int all, int low, int out})? counts,
    bool? loading,
    bool? loaded,
    String? error,
    bool clearError = false,
    String? query,
    String? branch,
    bool clearBranch = false,
    StockFilter? stock,
    int? page,
    int? pageSize,
  }) => InventoryState<T>(
    items: items ?? this.items,
    total: total ?? this.total,
    counts: counts ?? this.counts,
    loading: loading ?? this.loading,
    loaded: loaded ?? this.loaded,
    error: clearError ? null : error ?? this.error,
    query: query ?? this.query,
    branch: clearBranch ? null : branch ?? this.branch,
    stock: stock ?? this.stock,
    page: page ?? this.page,
    pageSize: pageSize ?? this.pageSize,
  );
}
