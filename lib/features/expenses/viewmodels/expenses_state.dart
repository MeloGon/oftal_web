import 'package:oftal_web/shared/models/expense_category_model.dart';
import 'package:oftal_web/shared/models/expense_model.dart';

/// Estado de Egresos (= `ExpensesStore` de Angular).
class ExpensesState {
  const ExpensesState({
    this.items = const [],
    this.total = 0,
    this.categories = const [],
    this.loading = false,
    this.loaded = false,
    this.error,
    this.query = '',
    this.branch,
    this.page = 1,
    this.pageSize = 25,
  });

  final List<ExpenseModel> items;
  final int total;
  final List<ExpenseCategoryModel> categories;
  final bool loading;
  final bool loaded;
  final String? error;
  final String query;
  final String? branch;
  final int page;
  final int pageSize;

  /// Suma de la página actual (no de todos los egresos), igual que Flutter/Angular.
  double get pageTotal => items.fold(0, (s, e) => s + e.monto);

  ExpensesState copyWith({
    List<ExpenseModel>? items,
    int? total,
    List<ExpenseCategoryModel>? categories,
    bool? loading,
    bool? loaded,
    String? error,
    bool clearError = false,
    String? query,
    String? branch,
    bool clearBranch = false,
    int? page,
    int? pageSize,
  }) => ExpensesState(
    items: items ?? this.items,
    total: total ?? this.total,
    categories: categories ?? this.categories,
    loading: loading ?? this.loading,
    loaded: loaded ?? this.loaded,
    error: clearError ? null : error ?? this.error,
    query: query ?? this.query,
    branch: clearBranch ? null : branch ?? this.branch,
    page: page ?? this.page,
    pageSize: pageSize ?? this.pageSize,
  );
}
