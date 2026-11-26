import 'package:flutter/material.dart';
import 'package:oftal_web/core/theme/ds_colors.dart';

/// Paleta histórica de Flutter, reasignada a los tokens de Angular (T-01, `ds_colors.dart`)
/// para que todas las pantallas tomen el diseño nuevo sin tocar cada vista. Los nombres
/// se conservan; los valores salen de `AppPalette` / `DsColors.light`.
/// Código nuevo: usar `context.colors` (semántico, con modo oscuro), no esta clase.
abstract final class AppColors {
  static const _c = DsColors.light;

  // Neutros (antes zinc de shadcn)
  static const zinc50 = AppPalette.neutral50;
  static const zinc100 = AppPalette.neutral100;
  static const zinc200 = AppPalette.neutral200;
  static const zinc300 = AppPalette.neutral300;
  static const zinc400 = AppPalette.neutral400;
  static const zinc500 = AppPalette.neutral500;
  static const zinc600 = AppPalette.neutral600;
  static const zinc700 = AppPalette.neutral700;
  static const zinc800 = AppPalette.neutral800;
  static const zinc900 = AppPalette.neutral900;
  static const zinc950 = AppPalette.neutral950;

  // Marca (antes morado #7A6BF5; ahora "Azul óptico")
  static const primary = AppPalette.primary600;
  static const primaryBg = AppPalette.primary50;
  static const primaryLight = AppPalette.primary400;
  static const primaryDark = AppPalette.primary700;
  static const indigo = AppPalette.primary600;

  // Info
  static const sky = Color(0xFF017CB7);
  static const skyBg = Color(0xFFE9F6FF);

  // Emerald → success
  static const emerald = Color(0xFF198044);
  static const emeraldBg = Color(0xFFE5FAEA);

  // Semánticos
  static const success = Color(0xFF198044);
  static const successDark = Color(0xFF07602F);
  static const successBg = Color(0xFFE5FAEA);
  static const successBgLight = Color(0xFFE5FAEA);
  static const successBorder = Color(0xFFB7E9C6);
  static const successDeep = Color(0xFF07602F);
  static const error = Color(0xFFCE2930);
  static const errorDark = Color(0xFFAB1621);
  static const errorBg = Color(0xFFFFEFEE);
  static const warning = Color(0xFFF5A939);
  static const warningDark = Color(0xFF7D5002);
  static const warningBg = Color(0xFFFFF3E5);
  static const warningBgLight = Color(0xFFFFF3E5);

  // Naranja → chart-5
  static const orange = Color(0xFFDF6C32);
  static const orangeBg = Color(0xFFFFF3E5);

  // Azul → primario
  static const blue = AppPalette.primary600;
  static const blueDark = AppPalette.primary700;
  static const blueBg = AppPalette.primary50;
  static const blueBgDark = AppPalette.primary100;
  static const blueBorder = AppPalette.primary200;

  // Violeta → primario suave
  static const violetBg = AppPalette.primary100;
  static const violetBgLight = AppPalette.primary50;

  // Gráficas
  static const pink = Color(0xFFD1375C);
  static const teal = Color(0xFF039580);

  // Grises → neutros
  static const gray400 = AppPalette.neutral400;
  static const gray500 = AppPalette.neutral500;
  static const gray100 = AppPalette.neutral100;

  // Índigo → primario
  static const indigoBorder = AppPalette.primary200;
  static const indigoBg = AppPalette.primary50;

  // Métodos de pago (paleta de gráficas de Angular)
  static const efectivo = Color(0xFF7FB042);
  static const tarjeta = AppPalette.primary500;
  static const transferencia = Color(0xFFE89629);
  static const yape = Color(0xFFD1375C);

  // Layout
  static const layoutBg = AppPalette.neutral50;
  static const lockIcon = AppPalette.neutral300;

  /// Colores semánticos del modo claro, para código que aún no tiene `context`.
  static DsColors get semantic => _c;
}
