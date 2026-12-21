import 'package:oftal_web/core/data/providers/infrastructure_providers.dart';
import 'package:oftal_web/features/sales_history/viewmodels/sales_history_state.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'sales_history_provider.g.dart';

/// Historial de ventas (= `SalesHistoryStore` de Angular): listado con filtros (incluido
/// vendedor), estado con contadores, paginación y eliminar venta. Abonos, detalle y fecha van
/// en sus diálogos.
@Riverpod(keepAlive: true)
class SalesHistory extends _$SalesHistory {
  /// Número de la última búsqueda: una respuesta vieja no pisa a una más nueva.
  int _lastRequest = 0;

  @override
  SalesHistoryState build() {
    Future.microtask(() {
      load();
      _loadChangeDateFlag();
      _loadSellers();
    });
    return const SalesHistoryState();
  }

  String? get _dateIso {
    final d = state.date;
    if (d == null) return null;
    return '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
  }

  Future<void> load() async {
    final request = ++_lastRequest;
    state = state.copyWith(loading: true, clearError: true);
    final repo = ref.read(saleRepositoryProvider);
    // Las dos consultas salen en paralelo; cada una se espera con su propio tipo.
    final pageFuture = repo.searchTable(
      query: state.query,
      branch: state.branch,
      seller: state.seller,
      date: _dateIso,
      status: state.status.name,
      page: state.page,
      pageSize: state.pageSize,
    );
    final countsFuture = repo.countByStatus(
      query: state.query,
      branch: state.branch,
      seller: state.seller,
      date: _dateIso,
    );
    final page = await pageFuture;
    final counts = await countsFuture;
    if (request != _lastRequest) return;
    page.fold(
      (f) => state = state.copyWith(loading: false, loaded: true, error: f.message),
      (r) => state = state.copyWith(loading: false, loaded: true, items: r.items, total: r.total),
    );
    counts.fold((_) {}, (c) => state = state.copyWith(counts: c));
  }

  Future<void> _loadChangeDateFlag() async {
    final result = await ref.read(appConfigRepositoryProvider).getAll();
    result.fold((_) {}, (cfg) {
      final v = cfg['feature_change_date'];
      state = state.copyWith(changeDateEnabled: v == null || v == 'true');
    });
  }

  /// Carga vendedores activos por defecto (`public.vendedores` con `activo = true`).
  Future<void> _loadSellers() async {
    final result = await ref.read(sellerRepositoryProvider).getSellers();
    result.fold(
      (_) {},
      (list) => state = state.copyWith(
        activeSellers: [for (final s in list) if (s.name.trim().isNotEmpty) s.name.trim()],
      ),
    );
  }

  /// Activa o desactiva la inclusión de nombres históricos (`sale_sellers()`) en el selector.
  Future<void> setIncludeHistoricalSellers(bool include) async {
    if (include == state.includeHistoricalSellers) return;
    if (include) {
      state = state.copyWith(includeHistoricalSellers: true);
      if (state.sellers.isEmpty) {
        final result = await ref.read(saleRepositoryProvider).listSellers();
        result.fold((_) {}, (s) => state = state.copyWith(sellers: s));
      }
      return;
    }

    // Al apagar Históricos, si el vendedor seleccionado ya no está entre los activos, se limpia.
    final selected = state.seller;
    final stillActive =
        selected == null ||
        state.activeSellers.any((n) => n.toLowerCase() == selected.toLowerCase());
    state = state.copyWith(
      includeHistoricalSellers: false,
      clearSeller: !stillActive,
      page: stillActive ? state.page : 1,
    );
    if (!stillActive) {
      await load();
    }
  }

  /// Elimina la venta y recarga. Devuelve el mensaje de error, o null si salió bien (forma que
  /// espera `showSupervisorAuthDialog`).
  Future<String?> deleteSale(String saleId, {String? supervisorEmail, String? supervisorPassword}) async {
    final result = await ref
        .read(saleRepositoryProvider)
        .deleteSale(saleId, supervisorEmail: supervisorEmail, supervisorPassword: supervisorPassword);
    return result.fold((f) => f.message, (_) {
      load();
      return null;
    });
  }

  void search(String query) {
    state = state.copyWith(query: query.trim(), page: 1);
    load();
  }

  void setBranch(String? branch) {
    state = state.copyWith(branch: branch, clearBranch: branch == null, page: 1);
    load();
  }

  void setSeller(String? seller) {
    state = state.copyWith(seller: seller, clearSeller: seller == null, page: 1);
    load();
  }

  void setDate(DateTime? date) {
    state = state.copyWith(date: date, clearDate: date == null, page: 1);
    load();
  }

  void setStatus(SaleStatusFilter status) {
    state = state.copyWith(status: status, page: 1);
    load();
  }

  void clearFilters() {
    state = state.copyWith(
      query: '',
      clearBranch: true,
      clearSeller: true,
      clearDate: true,
      status: SaleStatusFilter.all,
      page: 1,
    );
    load();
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
