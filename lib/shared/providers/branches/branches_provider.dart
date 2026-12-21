import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:oftal_web/core/data/datasources/remote/branches_remote_datasource.dart';
import 'package:oftal_web/core/data/providers/infrastructure_providers.dart';
import 'package:oftal_web/shared/providers/auth_general/auth_provider.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'branches_provider.g.dart';

/// Sucursales de la base (= `BranchesService` de Angular), compartidas por toda la app.
/// Reemplaza a la lista fija `BranchEnum`: una sucursal creada en "Sucursales" aparece
/// en todos los selectores. Se recarga al cambiar de usuario.
@Riverpod(keepAlive: true)
class Branches extends _$Branches {
  @override
  Future<List<Branch>> build() async {
    final userId = ref.watch(authProvider.select((s) => s.profile?.id));
    if (userId == null) return const [];
    return ref.read(branchesRemoteDataSourceProvider).list();
  }

  Future<void> reload() async {
    state = await AsyncValue.guard(() => ref.read(branchesRemoteDataSourceProvider).list());
  }
}

/// Nombres de todas las sucursales (abiertas y cerradas): filtros y reportes.
@Riverpod(keepAlive: true)
List<String> branchNames(Ref ref) =>
    [for (final b in ref.watch(branchesProvider).value ?? const <Branch>[]) b.name];

/// Solo las abiertas: lo que se ofrece al crear ventas, pacientes, egresos o usuarios.
@Riverpod(keepAlive: true)
List<String> openBranchNames(Ref ref) =>
    [for (final b in ref.watch(branchesProvider).value ?? const <Branch>[]) if (b.active) b.name];
