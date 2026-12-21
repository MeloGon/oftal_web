import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:oftal_web/core/data/datasources/remote/seller_remote_datasource.dart';
import 'package:oftal_web/core/data/providers/infrastructure_providers.dart';
import 'package:oftal_web/shared/models/seller_model.dart';
import 'package:oftal_web/shared/providers/auth_general/auth_provider.dart';
import 'package:oftal_web/shared/providers/auth_general/auth_state.dart';

/// Catálogo completo de vendedores (activos + inactivos), Riverpod 3 manual sin codegen.
final managedSellersProvider = FutureProvider<List<ManagedSeller>>((ref) async {
  final session = ref.watch(
    authProvider.select((s) => (status: s.status, userId: s.profile?.id)),
  );
  if (session.status != AuthStatus.authenticated || session.userId == null) {
    return const [];
  }
  return ref.read(sellerRemoteDataSourceProvider).listManaged();
});

/// Solo vendedores activos (`vendedores.activo = true`), útil para Nueva venta e Historial.
final activeSellersProvider = FutureProvider<List<SellerModel>>((ref) async {
  final session = ref.watch(
    authProvider.select((s) => (status: s.status, userId: s.profile?.id)),
  );
  if (session.status != AuthStatus.authenticated || session.userId == null) {
    return const [];
  }
  return ref.read(sellerRemoteDataSourceProvider).getSellers();
});
