import 'package:supabase_flutter/supabase_flutter.dart';

/// Regla de descuentos por sucursal y autorización de un supervisor (P-04).
abstract class DiscountRemoteDataSource {
  /// Sucursales donde el descuento de un vendedor exige autorización.
  Future<List<String>> branchesRequiringAuth();
  /// Autoriza hasta [amount] con el correo y contraseña de un supervisor.
  Future<void> authorize(String email, String password, double amount);
}

class DiscountRemoteDataSourceImpl implements DiscountRemoteDataSource {
  final SupabaseClient client;
  DiscountRemoteDataSourceImpl(this.client);

  @override
  Future<List<String>> branchesRequiringAuth() async {
    final rows = await client
        .from('sucursal_config')
        .select('sucursal, descuento_requiere_autorizacion');
    return [
      for (final r in rows)
        if (r['descuento_requiere_autorizacion'] == true) r['sucursal'] as String,
    ];
  }

  /// Edge Function `authorize-discount`: verifica al supervisor y deja una autorización
  /// de un solo uso que el trigger de `ventas` consume al guardar.
  @override
  Future<void> authorize(String email, String password, double amount) async {
    try {
      await client.functions.invoke(
        'authorize-discount',
        body: {'supervisorEmail': email, 'supervisorPassword': password, 'amount': amount},
      );
    } on FunctionException catch (e) {
      final details = e.details;
      if (details is Map && details['error'] is String) throw Exception(details['error']);
      rethrow;
    }
  }
}
