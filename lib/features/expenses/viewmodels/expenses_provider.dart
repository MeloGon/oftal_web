import 'package:oftal_web/core/data/providers/infrastructure_providers.dart';
import 'package:oftal_web/features/expenses/viewmodels/expenses_state.dart';
import 'package:oftal_web/shared/models/shared_models.dart';
import 'package:oftal_web/shared/providers/providers.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'expenses_provider.g.dart';

/// Egresos (= `ExpensesStore` de Angular): listado paginado, filtros, alta/edición/baja
/// y categorías. Las acciones devuelven el mensaje de error o null si salió bien.
@Riverpod(keepAlive: true)
class Expenses extends _$Expenses {
  int _lastRequest = 0;

  @override
  ExpensesState build() {
    Future.microtask(() {
      load();
      loadCategories();
    });
    return const ExpensesState();
  }

  Future<void> load() async {
    final request = ++_lastRequest;
    state = state.copyWith(loading: true, clearError: true);
    final result = await ref
        .read(expenseRepositoryProvider)
        .searchTable(query: state.query, branch: state.branch, page: state.page, pageSize: state.pageSize);
    if (request != _lastRequest) return;
    result.fold(
      (f) => state = state.copyWith(loading: false, loaded: true, error: f.message),
      (r) => state = state.copyWith(loading: false, loaded: true, items: r.items, total: r.total),
    );
  }

  Future<void> loadCategories() async {
    final result = await ref.read(expenseRepositoryProvider).getCategories();
    result.fold((_) {}, (list) => state = state.copyWith(categories: list));
  }

  void search(String query) {
    state = state.copyWith(query: query.trim(), page: 1);
    load();
  }

  void setBranch(String? branch) {
    state = state.copyWith(branch: branch, clearBranch: branch == null, page: 1);
    load();
  }

  void clearFilters() {
    state = state.copyWith(query: '', clearBranch: true, page: 1);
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

  Future<String?> save(ExpenseModel expense) async {
    final repo = ref.read(expenseRepositoryProvider);
    final result = expense.id == null
        ? await repo.insertExpense(expense.copyWith(registradoPor: ref.read(authProvider).profile?.name))
        : await repo.updateExpense(expense);
    return result.fold((f) => f.message, (_) {
      load();
      return null;
    });
  }

  Future<String?> remove(String id) async {
    final result = await ref.read(expenseRepositoryProvider).deleteExpense(id);
    return result.fold((f) => f.message, (_) {
      load();
      return null;
    });
  }

  Future<String?> addCategory(String name, String color) async {
    final result = await ref
        .read(expenseRepositoryProvider)
        .insertCategory(ExpenseCategoryModel(nombre: name, color: color));
    return result.fold((f) => f.message, (_) {
      loadCategories();
      return null;
    });
  }

  Future<String?> removeCategory(int id) async {
    final result = await ref.read(expenseRepositoryProvider).deleteCategory(id);
    return result.fold((f) => f.message, (_) {
      loadCategories();
      return null;
    });
  }
}
