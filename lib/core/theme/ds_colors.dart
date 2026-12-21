// T-01 Color — tokens de `optinova-web/src/styles.css` (Claude Design D-001),
// convertidos de oklch a hex. Si cambia el diseño se regeneran desde ahí.
import 'package:flutter/material.dart';
import 'package:oftal_web/core/theme/primary_scale.dart';

/// Escalas base (no cambian con el modo).
abstract final class AppPalette {
  static const primary50 = Color(0xFFF2F7FF);
  static const primary100 = Color(0xFFE3EEFF);
  static const primary200 = Color(0xFFC6DCFF);
  static const primary300 = Color(0xFFA1C6FF);
  static const primary400 = Color(0xFF70A8FF);
  static const primary500 = Color(0xFF3987FF);
  static const primary600 = Color(0xFF1F6FE5);
  static const primary700 = Color(0xFF0453BC);
  static const primary800 = Color(0xFF004199);
  static const primary900 = Color(0xFF043172);
  static const primary950 = Color(0xFF08224B);

  static const neutral0 = Color(0xFFFFFFFF);
  static const neutral25 = Color(0xFFFAFBFC);
  static const neutral50 = Color(0xFFF6F7F9);
  static const neutral100 = Color(0xFFEEF0F4);
  static const neutral150 = Color(0xFFE7EAEE);
  static const neutral200 = Color(0xFFDDE0E5);
  static const neutral300 = Color(0xFFC7CBD1);
  static const neutral400 = Color(0xFF8C919A);
  static const neutral500 = Color(0xFF656B74);
  static const neutral600 = Color(0xFF4D535D);
  static const neutral700 = Color(0xFF3B404A);
  static const neutral800 = Color(0xFF292E36);
  static const neutral850 = Color(0xFF1F232A);
  static const neutral900 = Color(0xFF161A1F);
  static const neutral925 = Color(0xFF111419);
  static const neutral950 = Color(0xFF0C0E13);
}

/// Colores semánticos: lo que usan las vistas (`context.colors.primary`), nunca la
/// escala directa. Equivale a las variables `--color-*` de Angular.
@immutable
class DsColors extends ThemeExtension<DsColors> {
  final Color background;
  final Color foreground;
  final Color card;
  final Color popover;
  final Color muted;
  final Color mutedForeground;
  final Color subtle;
  final Color secondary;
  final Color secondaryHover;
  final Color border;
  final Color borderStrong;
  final Color input;
  final Color inputBackground;
  final Color disabled;
  final Color disabledForeground;
  final Color sidebar;
  final Color sidebarForeground;
  final Color sidebarBorder;
  final Color overlay;
  final Color primary;
  final Color primaryHover;
  final Color primaryForeground;
  final Color primarySubtle;
  final Color primarySubtleForeground;
  final Color primaryText;
  final Color ring;
  final Color success;
  final Color successForeground;
  final Color successSubtle;
  final Color successSubtleForeground;
  final Color warning;
  final Color warningForeground;
  final Color warningSubtle;
  final Color warningSubtleForeground;
  final Color danger;
  final Color dangerForeground;
  final Color dangerSubtle;
  final Color dangerSubtleForeground;
  final Color info;
  final Color infoForeground;
  final Color infoSubtle;
  final Color infoSubtleForeground;
  final List<Color> chart;

  const DsColors({
    required this.background,
    required this.foreground,
    required this.card,
    required this.popover,
    required this.muted,
    required this.mutedForeground,
    required this.subtle,
    required this.secondary,
    required this.secondaryHover,
    required this.border,
    required this.borderStrong,
    required this.input,
    required this.inputBackground,
    required this.disabled,
    required this.disabledForeground,
    required this.sidebar,
    required this.sidebarForeground,
    required this.sidebarBorder,
    required this.overlay,
    required this.primary,
    required this.primaryHover,
    required this.primaryForeground,
    required this.primarySubtle,
    required this.primarySubtleForeground,
    required this.primaryText,
    required this.ring,
    required this.success,
    required this.successForeground,
    required this.successSubtle,
    required this.successSubtleForeground,
    required this.warning,
    required this.warningForeground,
    required this.warningSubtle,
    required this.warningSubtleForeground,
    required this.danger,
    required this.dangerForeground,
    required this.dangerSubtle,
    required this.dangerSubtleForeground,
    required this.info,
    required this.infoForeground,
    required this.infoSubtle,
    required this.infoSubtleForeground,
    required this.chart,
  });

  static const light = DsColors(
    background: AppPalette.neutral50,
    foreground: AppPalette.neutral900,
    card: AppPalette.neutral0,
    popover: AppPalette.neutral0,
    muted: AppPalette.neutral100,
    mutedForeground: AppPalette.neutral500,
    subtle: AppPalette.neutral50,
    secondary: AppPalette.neutral100,
    secondaryHover: AppPalette.neutral150,
    border: AppPalette.neutral200,
    borderStrong: AppPalette.neutral300,
    input: AppPalette.neutral400,
    inputBackground: AppPalette.neutral0,
    disabled: AppPalette.neutral100,
    disabledForeground: AppPalette.neutral400,
    sidebar: AppPalette.neutral0,
    sidebarForeground: AppPalette.neutral700,
    sidebarBorder: AppPalette.neutral200,
    overlay: Color(0x660C0E13),
    primary: AppPalette.primary600,
    primaryHover: AppPalette.primary700,
    primaryForeground: AppPalette.neutral0,
    primarySubtle: AppPalette.primary50,
    primarySubtleForeground: AppPalette.primary700,
    primaryText: AppPalette.primary700,
    ring: AppPalette.primary600,
    success: Color(0xFF198044),
    successForeground: AppPalette.neutral0,
    successSubtle: Color(0xFFE5FAEA),
    successSubtleForeground: Color(0xFF07602F),
    warning: Color(0xFFF5A939),
    warningForeground: AppPalette.neutral950,
    warningSubtle: Color(0xFFFFF3E5),
    warningSubtleForeground: Color(0xFF7D5002),
    danger: Color(0xFFCE2930),
    dangerForeground: AppPalette.neutral0,
    dangerSubtle: Color(0xFFFFEFEE),
    dangerSubtleForeground: Color(0xFFAB1621),
    info: Color(0xFF017CB7),
    infoForeground: AppPalette.neutral0,
    infoSubtle: Color(0xFFE9F6FF),
    infoSubtleForeground: Color(0xFF015E8C),
    chart: [
      AppPalette.primary500,
      Color(0xFFE89629),
      Color(0xFF7FB042),
      Color(0xFFD1375C),
      Color(0xFFDF6C32),
      Color(0xFF039580),
    ],
  );

  static const dark = DsColors(
    background: AppPalette.neutral950,
    foreground: AppPalette.neutral50,
    card: AppPalette.neutral900,
    popover: AppPalette.neutral850,
    muted: AppPalette.neutral850,
    mutedForeground: AppPalette.neutral400,
    subtle: AppPalette.neutral850,
    secondary: AppPalette.neutral800,
    secondaryHover: AppPalette.neutral700,
    border: AppPalette.neutral800,
    borderStrong: AppPalette.neutral700,
    input: AppPalette.neutral500,
    inputBackground: AppPalette.neutral925,
    disabled: AppPalette.neutral850,
    disabledForeground: AppPalette.neutral600,
    sidebar: AppPalette.neutral925,
    sidebarForeground: AppPalette.neutral300,
    sidebarBorder: AppPalette.neutral850,
    overlay: Color(0xA6000000),
    primary: AppPalette.primary500,
    primaryHover: AppPalette.primary400,
    primaryForeground: AppPalette.primary950,
    primarySubtle: AppPalette.primary950,
    primarySubtleForeground: AppPalette.primary200,
    primaryText: AppPalette.primary300,
    ring: AppPalette.primary400,
    success: Color(0xFF54C57A),
    successForeground: AppPalette.neutral950,
    successSubtle: Color(0xFF142D1B),
    successSubtleForeground: Color(0xFF92DFA7),
    warning: Color(0xFFF5AE4B),
    warningForeground: AppPalette.neutral950,
    warningSubtle: Color(0xFF37250D),
    warningSubtleForeground: Color(0xFFFAC787),
    danger: Color(0xFFF66D67),
    dangerForeground: AppPalette.neutral950,
    dangerSubtle: Color(0xFF3F1917),
    dangerSubtleForeground: Color(0xFFFDB1AA),
    info: Color(0xFF5CB4EF),
    infoForeground: AppPalette.neutral950,
    infoSubtle: Color(0xFF0B293C),
    infoSubtleForeground: Color(0xFF9BD2FA),
    chart: [
      AppPalette.primary500,
      Color(0xFFC97F14),
      Color(0xFF6D9D2D),
      Color(0xFFDC4B69),
      Color(0xFFCB5A1A),
      Color(0xFF23A28C),
    ],
  );


  /// Mismos colores con los tonos del primario elegido en Apariencia.
  DsColors withPrimary(PrimaryRoles p) => DsColors(
    background: background,
    foreground: foreground,
    card: card,
    popover: popover,
    muted: muted,
    mutedForeground: mutedForeground,
    subtle: subtle,
    secondary: secondary,
    secondaryHover: secondaryHover,
    border: border,
    borderStrong: borderStrong,
    input: input,
    inputBackground: inputBackground,
    disabled: disabled,
    disabledForeground: disabledForeground,
    sidebar: sidebar,
    sidebarForeground: sidebarForeground,
    sidebarBorder: sidebarBorder,
    overlay: overlay,
    primary: p.primary,
    primaryHover: p.hover,
    primaryForeground: p.foreground,
    primarySubtle: p.subtle,
    primarySubtleForeground: p.subtleForeground,
    primaryText: p.text,
    ring: p.ring,
    success: success,
    successForeground: successForeground,
    successSubtle: successSubtle,
    successSubtleForeground: successSubtleForeground,
    warning: warning,
    warningForeground: warningForeground,
    warningSubtle: warningSubtle,
    warningSubtleForeground: warningSubtleForeground,
    danger: danger,
    dangerForeground: dangerForeground,
    dangerSubtle: dangerSubtle,
    dangerSubtleForeground: dangerSubtleForeground,
    info: info,
    infoForeground: infoForeground,
    infoSubtle: infoSubtle,
    infoSubtleForeground: infoSubtleForeground,
    chart: p.chart,
  );

  @override
  DsColors copyWith() => this;

  // Los modos cambian de golpe, igual que en Angular: no se interpola.
  @override
  DsColors lerp(ThemeExtension<DsColors>? other, double t) =>
      t < 0.5 ? this : (other as DsColors? ?? this);
}
