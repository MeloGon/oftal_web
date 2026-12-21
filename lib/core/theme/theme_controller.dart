import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:oftal_web/core/theme/ds_colors.dart';
import 'package:oftal_web/core/theme/primary_scale.dart';
import 'package:oftal_web/shared/services/local_storage.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'theme_controller.g.dart';

enum Density { comfortable, compact }

class ThemePrefs {
  const ThemePrefs({this.mode = ThemeMode.system, this.density = Density.comfortable, this.primary = '#1f6fe5'});
  final ThemeMode mode;
  final Density density;
  final String primary;

  ThemePrefs copyWith({ThemeMode? mode, Density? density, String? primary}) =>
      ThemePrefs(mode: mode ?? this.mode, density: density ?? this.density, primary: primary ?? this.primary);

  Map<String, String> toJson() => {'mode': mode.name, 'density': density.name, 'primary': primary};

  factory ThemePrefs.fromJson(Map<String, dynamic> j) => ThemePrefs(
    mode: ThemeMode.values.where((m) => m.name == j['mode']).firstOrNull ?? ThemeMode.system,
    density: Density.values.where((d) => d.name == j['density']).firstOrNull ?? Density.comfortable,
    primary: j['primary'] as String? ?? '#1f6fe5',
  );

  /// Colores semánticos del modo pedido con el primario elegido.
  DsColors colors(Brightness b) => (b == Brightness.dark ? DsColors.dark : DsColors.light)
      .withPrimary(primaryRoles(primary, dark: b == Brightness.dark));
}

/// Tema de la app (= `ThemeService` de Angular): modo claro/oscuro/sistema, densidad y
/// color primario. Se guarda por navegador (misma clave que Angular: `optinova.theme`).
@Riverpod(keepAlive: true)
class ThemeController extends _$ThemeController {
  static const _key = 'optinova.theme';

  @override
  ThemePrefs build() {
    try {
      final raw = LocalStorage.prefs.getString(_key);
      return raw == null ? const ThemePrefs() : ThemePrefs.fromJson(jsonDecode(raw) as Map<String, dynamic>);
    } catch (_) {
      return const ThemePrefs();
    }
  }

  void _save(ThemePrefs p) {
    state = p;
    LocalStorage.prefs.setString(_key, jsonEncode(p.toJson()));
  }

  void setMode(ThemeMode mode) => _save(state.copyWith(mode: mode));
  void setDensity(Density density) => _save(state.copyWith(density: density));
  void setPrimary(String hex) => _save(state.copyWith(primary: hex));
}
