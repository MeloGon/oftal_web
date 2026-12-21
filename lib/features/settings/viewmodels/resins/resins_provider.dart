import 'package:oftal_web/core/data/providers/infrastructure_providers.dart';
import 'package:oftal_web/features/settings/viewmodels/inventory/inventory_state.dart';
import 'package:oftal_web/shared/models/shared_models.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'resins_provider.g.dart';

/// Inventario de resinas (= `ResinsStore` de Angular).
@riverpod
class Resins extends _$Resins {
  int _lastRequest = 0;

  @override
  InventoryState<ResinModel> build() {
    Future.microtask(load);
    return const InventoryState<ResinModel>();
  }

  Future<void> load() async {
    final request = ++_lastRequest;
    state = state.copyWith(loading: true, clearError: true);
    final repo = ref.read(resinRepositoryProvider);
    final pageF = repo.listInventory(query: state.query, stock: state.stock.name, page: state.page, pageSize: state.pageSize);
    final countsF = repo.countByStock(query: state.query);
    final page = await pageF;
    final counts = await countsF;
    if (request != _lastRequest || !ref.mounted) return;
    page.fold(
      (f) => state = state.copyWith(loading: false, loaded: true, error: f.message),
      (r) => state = state.copyWith(loading: false, loaded: true, items: r.items, total: r.total),
    );
    counts.fold((_) {}, (c) => state = state.copyWith(counts: c));
  }

  void search(String query) {
    state = state.copyWith(query: query.trim(), page: 1);
    load();
  }

  void setStock(StockFilter stock) {
    state = state.copyWith(stock: stock, page: 1);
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

  Map<String, dynamic> _detail(ResinModel r) => {
    'descripcion': r.description,
    'diseno': r.design,
    'linea': r.line,
    'material': r.material,
    'tecnologia': r.technology,
    'precio': r.price,
    'cantidad': r.quantity,
  };

  Future<void> _audit(String action, int id, ResinModel r) async {
    await ref.read(auditLogRepositoryProvider).log(
      action: action,
      entity: 'resin',
      entityId: '$id',
      userEmail: ref.read(supabaseClientProvider).auth.currentUser?.email ?? '',
      detail: _detail(r),
    );
  }

  Future<String?> save(ResinModel resin) async {
    final repo = ref.read(resinRepositoryProvider);
    if (resin.id == 0) {
      final r = await repo.insertResin(resin);
      return r.fold((f) => f.message, (created) {
        _audit('create_resin', created.id, resin);
        load();
        return null;
      });
    }
    final r = await repo.updateResin(resin);
    return r.fold((f) => f.message.replaceFirst(RegExp(r'^Exception: '), ''), (_) {
      _audit('update_resin', resin.id, resin);
      load();
      return null;
    });
  }

  Future<({String? error, String? outcome})> remove(ResinModel resin) async {
    final r = await ref.read(resinRepositoryProvider).deleteResin(resin.id);
    return r.fold((f) => (error: f.message, outcome: null), (outcome) {
      _audit(outcome == 'archived' ? 'archive_resin' : 'delete_resin', resin.id, resin);
      load();
      return (error: null, outcome: outcome);
    });
  }
}
