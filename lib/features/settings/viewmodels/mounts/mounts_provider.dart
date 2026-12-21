import 'package:oftal_web/core/data/providers/infrastructure_providers.dart';
import 'package:oftal_web/features/settings/viewmodels/inventory/inventory_state.dart';
import 'package:oftal_web/shared/models/shared_models.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'mounts_provider.g.dart';

/// Inventario de armazones (= `MountsStore` de Angular). Las acciones devuelven el
/// mensaje de error o null; alta, edición y baja quedan en la auditoría.
@riverpod
class Mounts extends _$Mounts {
  int _lastRequest = 0;

  @override
  InventoryState<MountModel> build() {
    Future.microtask(load);
    return const InventoryState<MountModel>();
  }

  Future<void> load() async {
    final request = ++_lastRequest;
    state = state.copyWith(loading: true, clearError: true);
    final repo = ref.read(mountRepositoryProvider);
    final pageF = repo.listInventory(query: state.query, branch: state.branch, stock: state.stock.name, page: state.page, pageSize: state.pageSize);
    final countsF = repo.countByStock(query: state.query, branch: state.branch);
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

  void setBranch(String? branch) {
    state = state.copyWith(branch: branch, clearBranch: branch == null, page: 1);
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

  Map<String, dynamic> _detail(MountModel m) => {
    'marca': m.brand,
    'modelo': m.model,
    'color': m.color,
    'precio': m.price,
    'existencias': m.stock,
    'sucursal': m.opticName,
  };

  Future<void> _audit(String action, String id, MountModel m) async {
    await ref.read(auditLogRepositoryProvider).log(
      action: action,
      entity: 'mount',
      entityId: id,
      userEmail: ref.read(supabaseClientProvider).auth.currentUser?.email ?? '',
      detail: _detail(m),
    );
  }

  Future<String?> save(MountModel mount) async {
    final repo = ref.read(mountRepositoryProvider);
    if (mount.id.isEmpty) {
      final r = await repo.insertMount(mount);
      return r.fold((f) => f.message, (created) {
        _audit('create_mount', created.id, mount);
        load();
        return null;
      });
    }
    final r = await repo.updateMount(mount);
    return r.fold((f) => f.message.replaceFirst(RegExp(r'^Exception: '), ''), (_) {
      _audit('update_mount', mount.id, mount);
      load();
      return null;
    });
  }

  /// Devuelve (error, 'deleted' | 'archived').
  Future<({String? error, String? outcome})> remove(MountModel mount) async {
    final r = await ref.read(mountRepositoryProvider).deleteMount(mount.id);
    return r.fold((f) => (error: f.message, outcome: null), (outcome) {
      _audit(outcome == 'archived' ? 'archive_mount' : 'delete_mount', mount.id, mount);
      load();
      return (error: null, outcome: outcome);
    });
  }
}
