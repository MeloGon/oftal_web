import 'package:oftal_web/core/data/datasources/remote/sales_by_seller_remote_datasource.dart';

class SalesBySellerState {
  const SalesBySellerState({
    required this.month,
    this.branch,
    this.sellers = const [],
    this.loading = false,
    this.loaded = false,
    this.error,
  });

  /// Primer día del mes elegido.
  final DateTime month;
  final String? branch;
  final List<SellerAggregate> sellers;
  final bool loading;
  final bool loaded;
  final String? error;

  double get total => sellers.fold(0, (s, e) => s + e.total);
  double get rest => sellers.fold(0, (s, e) => s + e.rest);

  SalesBySellerState copyWith({
    DateTime? month,
    String? branch,
    bool clearBranch = false,
    List<SellerAggregate>? sellers,
    bool? loading,
    bool? loaded,
    String? error,
    bool clearError = false,
  }) => SalesBySellerState(
    month: month ?? this.month,
    branch: clearBranch ? null : branch ?? this.branch,
    sellers: sellers ?? this.sellers,
    loading: loading ?? this.loading,
    loaded: loaded ?? this.loaded,
    error: clearError ? null : error ?? this.error,
  );
}

class SellerSalesState {
  const SellerSalesState({this.detail, this.page = 1, this.pageSize = 25, this.loading = false, this.loaded = false, this.error});

  final SellerDetail? detail;
  final int page;
  final int pageSize;
  final bool loading;
  final bool loaded;
  final String? error;

  SellerSalesState copyWith({SellerDetail? detail, int? page, int? pageSize, bool? loading, bool? loaded, String? error, bool clearError = false}) =>
      SellerSalesState(
        detail: detail ?? this.detail,
        page: page ?? this.page,
        pageSize: pageSize ?? this.pageSize,
        loading: loading ?? this.loading,
        loaded: loaded ?? this.loaded,
        error: clearError ? null : error ?? this.error,
      );
}
