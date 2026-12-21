import 'package:supabase_flutter/supabase_flutter.dart';

/// Traduce errores de Supabase / PostgreSQL a mensajes claros en español.
/// Respeta mensajes de negocio escritos en español por las RPCs y traduce solo errores
/// técnicos crudos de PostgreSQL (como `23505`).
String mapSupabaseErrorMessage(
  Object error, {
  String fallback = 'Error al comunicarse con el servidor.',
}) {
  if (error is PostgrestException) {
    if (error.code == 'PGRST116') {
      return 'No se encontró el registro solicitado.';
    }
    if (error.code == '42501') {
      return 'No tienes permisos para realizar esta acción.';
    }
    if (error.code == '23505') {
      final isRawPgDuplicate = error.message
          .toLowerCase()
          .contains('duplicate key value violates unique constraint');
      if (isRawPgDuplicate) {
        return 'Ya existe un registro con ese identificador o valor único. Intenta nuevamente.';
      }
      return error.message.isNotEmpty ? error.message : fallback;
    }
    return error.message.isNotEmpty ? error.message : fallback;
  }

  if (error is AuthException) {
    final normalized = error.message.toLowerCase();
    if (normalized.includesAny(const ['invalid login credentials'])) {
      return 'Correo o contraseña incorrectos.';
    }
    if (normalized.includesAny(const ['too many requests', 'rate limit'])) {
      return 'Demasiados intentos. Espera un momento antes de volver a intentar.';
    }
    return error.message.isNotEmpty ? error.message : fallback;
  }

  final raw = error.toString().replaceFirst(RegExp(r'^Exception:\s*'), '').trim();
  return raw.isNotEmpty ? raw : fallback;
}

extension on String {
  bool includesAny(List<String> patterns) => patterns.any(contains);
}
