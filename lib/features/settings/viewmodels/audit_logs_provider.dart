import 'package:oftal_web/core/data/providers/infrastructure_providers.dart';
import 'package:oftal_web/shared/models/audit_log_model.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'audit_logs_provider.g.dart';

class AuditLogsState {
  const AuditLogsState({
    this.items = const [],
    this.total = 0,
    this.stats,
    this.loading = false,
    this.loaded = false,
    this.error,
    this.query = '',
    this.page = 1,
    this.pageSize = 25,
  });

  final List<AuditLogModel> items;
  final int total;
  final ({int total, DateTime? oldest, int pendingCleanup})? stats;
  final bool loading;
  final bool loaded;
  final String? error;
  final String query;
  final int page;
  final int pageSize;

  AuditLogsState copyWith({
    List<AuditLogModel>? items,
    int? total,
    ({int total, DateTime? oldest, int pendingCleanup})? stats,
    bool? loading,
    bool? loaded,
    String? error,
    bool clearError = false,
    String? query,
    int? page,
    int? pageSize,
  }) => AuditLogsState(
    items: items ?? this.items,
    total: total ?? this.total,
    stats: stats ?? this.stats,
    loading: loading ?? this.loading,
    loaded: loaded ?? this.loaded,
    error: clearError ? null : error ?? this.error,
    query: query ?? this.query,
    page: page ?? this.page,
    pageSize: pageSize ?? this.pageSize,
  );
}

/// Auditoría (= `AuditLogsStore` de Angular): visor de solo lectura de `audit_logs`.
@riverpod
class AuditLogs extends _$AuditLogs {
  int _lastRequest = 0;

  @override
  AuditLogsState build() {
    Future.microtask(() {
      load();
      _loadStats();
    });
    return const AuditLogsState();
  }

  Future<void> load() async {
    final request = ++_lastRequest;
    state = state.copyWith(loading: true, clearError: true);
    try {
      final r = await ref
          .read(settingsRemoteDataSourceProvider)
          .searchAudit(query: state.query, page: state.page, pageSize: state.pageSize);
      if (request != _lastRequest || !ref.mounted) return;
      state = state.copyWith(loading: false, loaded: true, items: r.items, total: r.total);
    } catch (e) {
      if (request != _lastRequest || !ref.mounted) return;
      state = state.copyWith(loading: false, loaded: true, error: e.toString());
    }
  }

  Future<void> _loadStats() async {
    try {
      final s = await ref.read(settingsRemoteDataSourceProvider).auditStats();
      if (ref.mounted) state = state.copyWith(stats: s);
    } catch (_) {}
  }

  void search(String query) {
    state = state.copyWith(query: query.trim(), page: 1);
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
