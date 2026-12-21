import 'package:oftal_web/core/constants/app_enviroment.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

enum AuthorizationRole { supervisor, admin, adminOrSupervisor, megadmin }

class AuthorizationService {
  /// Verifica credenciales de un supervisor/admin sin afectar la sesión activa.
  /// Crea un cliente Supabase temporal independiente para autenticar.
  static Future<bool> authorize({
    required String email,
    required String password,
    required AuthorizationRole requiredRole,
  }) async {
    final tempClient = SupabaseClient(
      AppEnviroment.url,
      AppEnviroment.publishableKey,
    );

    try {
      final response = await tempClient.auth.signInWithPassword(
        email: email,
        password: password,
      );

      final userId = response.user?.id;
      if (userId == null) return false;

      final profile =
          await tempClient
              .from('perfiles')
              .select('rol')
              .eq('id', userId)
              .single();

      final role = profile['rol'] as String?;

      return switch (requiredRole) {
        AuthorizationRole.supervisor => role == 'supervisor',
        AuthorizationRole.admin => role == 'admin' || role == 'megadmin',
        AuthorizationRole.adminOrSupervisor =>
          role == 'admin' || role == 'supervisor' || role == 'megadmin',
        AuthorizationRole.megadmin => role == 'megadmin',
      };
    } on AuthException {
      return false;
    } catch (_) {
      return false;
    } finally {
      await tempClient.dispose();
    }
  }

  /// Verifica la contraseña de la cuenta actual usando un cliente Supabase efímero
  /// (sin alterar la sesión activa). Usado para desbloquear Configuración / Modo Mostrador.
  static Future<bool> verifyPassword({
    required String email,
    required String password,
  }) async {
    final tempClient = SupabaseClient(
      AppEnviroment.url,
      AppEnviroment.publishableKey,
    );

    try {
      final response = await tempClient.auth.signInWithPassword(
        email: email,
        password: password,
      );
      return response.user != null;
    } on AuthException {
      return false;
    } finally {
      await tempClient.dispose();
    }
  }
}
