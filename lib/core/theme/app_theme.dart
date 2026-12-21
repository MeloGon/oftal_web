import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:oftal_web/core/theme/app_tokens.dart';
import 'package:oftal_web/core/theme/ds_colors.dart';
import 'package:oftal_web/core/theme/theme_controller.dart';
import 'package:shadcn_ui/shadcn_ui.dart';

export 'ds_colors.dart';
export 'app_tokens.dart';
export 'theme_controller.dart';

/// Tema de la app: los widgets de shadcn_ui toman los tokens de Angular a través del
/// `ShadColorScheme`, y las vistas propias leen `context.colors`.
abstract final class AppTheme {
  static ShadThemeData shad(Brightness brightness, ThemePrefs prefs) {
    final c = prefs.colors(brightness);
    final compact = prefs.density == Density.compact;
    return ShadThemeData(
      brightness: brightness,
      radius: AppRadius.md,
      disableSecondaryBorder: true,
      textTheme: ShadTextTheme.fromGoogleFont(GoogleFonts.geist),
      // Foco en el mismo borde (sin anillo exterior desplazado que se recorta).
      decoration: ShadDecoration(
        focusedBorder: ShadBorder.all(
          color: c.ring,
          radius: AppRadius.md,
          width: 2,
        ),
        errorBorder: ShadBorder.all(
          color: c.danger,
          radius: AppRadius.md,
          width: 1,
          padding: const EdgeInsets.all(1),
        ),
      ),
      inputTheme: ShadInputTheme(
        padding: EdgeInsets.symmetric(horizontal: 12, vertical: compact ? 4 : 6),
        decoration: ShadDecoration(
          color: c.inputBackground,
          border: ShadBorder.all(
            width: 1,
            color: c.border,
            radius: AppRadius.md,
            padding: const EdgeInsets.all(1),
          ),
        ),
      ),
      // Controles de 36 px (32 en densidad compacta), igual que `--onv-control-h`.
      buttonSizesTheme: ShadButtonSizesTheme(
        regular: ShadButtonSizeTheme(
          height: compact ? AppSizes.controlSm : AppSizes.controlMd,
          padding: const EdgeInsets.symmetric(horizontal: 16),
        ),
        sm: const ShadButtonSizeTheme(height: AppSizes.controlSm, padding: EdgeInsets.symmetric(horizontal: 12)),
      ),
      // Botón fantasma de Angular: texto normal, fondo tenue al pasar.
      ghostButtonTheme: ShadButtonTheme(
        foregroundColor: c.foreground,
        hoverForegroundColor: c.foreground,
        hoverBackgroundColor: c.muted,
      ),
      // Botón secundario de Angular: borde fuerte, texto normal, fondo tenue al pasar.
      outlineButtonTheme: ShadButtonTheme(
        foregroundColor: c.foreground,
        hoverForegroundColor: c.foreground,
        hoverBackgroundColor: c.muted,
        decoration: ShadDecoration(border: ShadBorder.all(color: c.borderStrong, radius: AppRadius.md)),
      ),
      colorScheme: ShadColorScheme(
        background: c.background,
        foreground: c.foreground,
        card: c.card,
        cardForeground: c.foreground,
        popover: c.popover,
        popoverForeground: c.foreground,
        primary: c.primary,
        primaryForeground: c.primaryForeground,
        secondary: c.secondary,
        secondaryForeground: c.foreground,
        muted: c.muted,
        mutedForeground: c.mutedForeground,
        accent: c.secondaryHover,
        accentForeground: c.foreground,
        destructive: c.danger,
        destructiveForeground: c.dangerForeground,
        border: c.border,
        input: c.border,
        ring: c.ring,
        selection: c.primarySubtle,
      ),
    );
  }

  /// Ajusta el tema de Material que arma `ShadApp` (Scaffold, diálogos nativos,
  /// date pickers) y le cuelga los colores semánticos.
  static ThemeData material(ThemeData theme, ThemePrefs prefs) {
    final c = prefs.colors(theme.brightness);
    return theme.copyWith(
      scaffoldBackgroundColor: c.background,
      dividerColor: c.border,
      extensions: [c, _DensityExt(prefs.density)],
    );
  }
}

/// La densidad viaja en el tema para que las tablas ajusten el alto de fila.
class _DensityExt extends ThemeExtension<_DensityExt> {
  const _DensityExt(this.density);
  final Density density;
  @override
  _DensityExt copyWith() => this;
  @override
  _DensityExt lerp(ThemeExtension<_DensityExt>? other, double t) => t < 0.5 ? this : (other as _DensityExt? ?? this);
}

extension AppThemeContext on BuildContext {
  /// Colores semánticos del modo actual (= `var(--color-*)` en Angular).
  DsColors get colors => Theme.of(this).extension<DsColors>() ?? DsColors.light;

  /// Densidad elegida en Apariencia.
  bool get compact => Theme.of(this).extension<_DensityExt>()?.density == Density.compact;
}
