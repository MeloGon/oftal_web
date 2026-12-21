import 'package:oftal_web/core/data/datasources/remote/users_remote_datasource.dart';
import 'package:oftal_web/core/data/providers/infrastructure_providers.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'users_management_provider.g.dart';

typedef UsersState = ({List<ManagedUser> users, bool loading, bool loaded, String? error});

/// Usuarios (= `UsersStore` de Angular). Las acciones devuelven el error o null.
@riverpod
class UsersManagement extends _$UsersManagement {
  UsersRemoteDataSource get _ds => ref.read(usersRemoteDataSourceProvider);

  @override
  UsersState build() {
    Future.microtask(load);
    return (users: const [], loading: false, loaded: false, error: null);
  }

  Future<void> load() async {
    state = (users: state.users, loading: true, loaded: state.loaded, error: null);
    try {
      final users = await _ds.list()
        ..sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
      if (ref.mounted) state = (users: users, loading: false, loaded: true, error: null);
    } catch (e) {
      if (ref.mounted) state = (users: state.users, loading: false, loaded: true, error: _msg(e));
    }
  }

  static String _msg(Object e) => e.toString().replaceFirst(RegExp(r'^Exception: '), '');

  Future<String?> _run(Future<void> Function() action) async {
    try {
      await action();
      await load();
      return null;
    } catch (e) {
      return _msg(e);
    }
  }

  Future<String?> create({required String name, required String email, required String password, required String branch, required String role}) =>
      _run(() => _ds.create(name: name, email: email, password: password, branch: branch, role: role));

  Future<String?> update(String id, {required String name, required String branch, required String role}) =>
      _run(() => _ds.update(id, name: name, branch: branch, role: role));

  Future<String?> setActive(String id, bool active) => _run(() => _ds.setActive(id, active));

  Future<String?> resetPassword(String id, String password) => _run(() => _ds.resetPassword(id, password));
}
