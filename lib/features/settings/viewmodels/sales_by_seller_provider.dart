import 'package:oftal_web/core/data/datasources/remote/sales_by_seller_remote_datasource.dart';
import 'package:oftal_web/core/data/providers/infrastructure_providers.dart';
import 'package:oftal_web/features/settings/viewmodels/sales_by_seller_state.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'sales_by_seller_provider.g.dart';

/// Primer y último día del mes (`yyyy-MM-dd`).
({String from, String to}) monthRange(DateTime month) {
  String f(DateTime d) => '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
  return (from: f(DateTime(month.year, month.month)), to: f(DateTime(month.year, month.month + 1, 0)));
}

/// Resumen por vendedor del mes (= `SalesBySellerStore` de Angular). keepAlive: el
/// mes y la sucursal elegidos se conservan al entrar y salir del detalle.
@Riverpod(keepAlive: true)
class SalesBySeller extends _$SalesBySeller {
  int _lastRequest = 0;

  @override
  SalesBySellerState build() {
    Future.microtask(load);
    final now = DateTime.now();
    return SalesBySellerState(month: DateTime(now.year, now.month));
  }

  Future<void> load() async {
    final request = ++_lastRequest;
    state = state.copyWith(loading: true, clearError: true);
    final range = monthRange(state.month);
    try {
      final sellers = await ref
          .read(salesBySellerRemoteDataSourceProvider)
          .summary(from: range.from, to: range.to, branch: state.branch);
      if (request != _lastRequest) return;
      state = state.copyWith(loading: false, loaded: true, sellers: sellers);
    } catch (e) {
      if (request != _lastRequest) return;
      state = state.copyWith(loading: false, loaded: true, error: e.toString());
    }
  }

  void setMonth(DateTime month) {
    state = state.copyWith(month: DateTime(month.year, month.month));
    load();
  }

  void setBranch(String? branch) {
    state = state.copyWith(branch: branch, clearBranch: branch == null);
    load();
  }
}

/// Ventas de un vendedor en el mes y sucursal del resumen, paginadas por la DB.
@riverpod
class SellerSales extends _$SellerSales {
  @override
  SellerSalesState build(String sellerName) {
    Future.microtask(load);
    return const SellerSalesState();
  }

  Future<void> load() async {
    final summary = ref.read(salesBySellerProvider);
    final range = monthRange(summary.month);
    state = state.copyWith(loading: true, clearError: true);
    try {
      final SellerDetail d = await ref
          .read(salesBySellerRemoteDataSourceProvider)
          .detail(
            from: range.from,
            to: range.to,
            sellerName: sellerName,
            branch: summary.branch,
            page: state.page,
            pageSize: state.pageSize,
          );
      if (!ref.mounted) return;
      state = state.copyWith(loading: false, loaded: true, detail: d);
    } catch (e) {
      if (!ref.mounted) return;
      state = state.copyWith(loading: false, loaded: true, error: e.toString());
    }
  }

  void goToPage(int page) {
    state = state.copyWith(page: page);
    load();
  }

  void changePageSize(int size) {
    state = state.copyWith(pageSize: size, page: 1);
    load();
  }
}
