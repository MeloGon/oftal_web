import 'package:supabase_flutter/supabase_flutter.dart';

typedef ManagedUser = ({
  String id,
  String name,
  String email,
  String branch,
  String role,
  DateTime? lastSignInAt,
  bool active,
});

/// Usuarios (megadmin): todo pasa por el Edge Function `megadmin-users` (service role),
/// que también impide quedarse sin megadmin activo o cambiarse el propio rol.
class UsersRemoteDataSource {
  UsersRemoteDataSource(this.client);
  final SupabaseClient client;

  Future<Map<String, dynamic>> _invoke(Map<String, Object?> body) async {
    try {
      final r = await client.functions.invoke('megadmin-users', body: body);
      return r.data is Map ? Map<String, dynamic>.from(r.data as Map) : const {};
    } on FunctionException catch (e) {
      final d = e.details;
      if (d is Map && d['error'] is String) throw Exception(d['error']);
      rethrow;
    }
  }

  static ManagedUser _user(Map<String, dynamic> r) => (
    id: r['id'] as String,
    name: r['nombre'] as String? ?? '',
    email: r['email'] as String? ?? '',
    branch: r['sucursal'] as String? ?? '',
    role: r['rol'] as String? ?? 'vendedor',
    lastSignInAt: r['last_sign_in_at'] == null ? null : DateTime.tryParse(r['last_sign_in_at'] as String)?.toLocal(),
    active: r['active'] as bool? ?? true,
  );

  Future<List<ManagedUser>> list() async {
    final d = await _invoke({'action': 'list'});
    return [for (final u in (d['users'] as List<dynamic>? ?? [])) _user(Map<String, dynamic>.from(u as Map))];
  }

  Future<void> create({required String name, required String email, required String password, required String branch, required String role}) =>
      _invoke({'action': 'create', 'nombre': name, 'sucursal': branch, 'rol': role, 'email': email, 'password': password});

  Future<void> update(String userId, {required String name, required String branch, required String role}) =>
      _invoke({'action': 'update', 'userId': userId, 'nombre': name, 'sucursal': branch, 'rol': role});

  Future<void> setActive(String userId, bool active) => _invoke({'action': 'set_active', 'userId': userId, 'active': active});

  Future<void> resetPassword(String userId, String newPassword) =>
      _invoke({'action': 'reset_password', 'userId': userId, 'newPassword': newPassword});
}
