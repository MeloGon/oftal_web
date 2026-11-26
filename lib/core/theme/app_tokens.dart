// T-02 Tipografía, T-03 Espacio, T-04 Radios, T-05 Sombras — `optinova-web/src/styles.css`.
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// Escala tipográfica (Geist). Equivale a las clases `text-*` de Angular.
abstract final class AppText {
  static TextStyle _geist(double size, double height, FontWeight weight,
          [double letterSpacing = 0]) =>
      GoogleFonts.geist(
        fontSize: size,
        height: height / size,
        fontWeight: weight,
        letterSpacing: letterSpacing * size,
      );

  static final display = _geist(30, 36, FontWeight.w600, -0.02);
  static final title = _geist(22, 28, FontWeight.w600, -0.015);
  static final heading = _geist(16, 24, FontWeight.w600, -0.01);
  static final subheading = _geist(14, 20, FontWeight.w600);
  static final body = _geist(14, 20, FontWeight.w400);
  static final bodySm = _geist(13, 18, FontWeight.w400);
  static final label = _geist(13, 18, FontWeight.w500);
  static final caption = _geist(12, 16, FontWeight.w500);
  static final overline = _geist(11, 16, FontWeight.w600, 0.06);
  static final kpi = _geist(28, 32, FontWeight.w600, -0.02);
  static final amount = _geist(14, 20, FontWeight.w500);
  static final total = _geist(18, 24, FontWeight.w600);
  static final rx = _geist(15, 22, FontWeight.w500);
  static final code = GoogleFonts.geistMono(fontSize: 12, height: 16 / 12);
}

/// Espacios en px (`--spacing-*`).
abstract final class AppSpace {
  static const s1 = 4.0;
  static const s2 = 8.0;
  static const s3 = 12.0;
  static const s4 = 16.0;
  static const s5 = 20.0;
  static const s6 = 24.0;
  static const s8 = 32.0;
  static const s10 = 40.0;
  static const s12 = 48.0;
}

/// Radios (`--radius-*`).
abstract final class AppRadius {
  static const xs = BorderRadius.all(Radius.circular(4));
  static const sm = BorderRadius.all(Radius.circular(6));
  static const md = BorderRadius.all(Radius.circular(8));
  static const lg = BorderRadius.all(Radius.circular(12));
  static const xl = BorderRadius.all(Radius.circular(16));
  static const full = BorderRadius.all(Radius.circular(9999));
}

/// Sombras (`--shadow-*`, modo claro).
abstract final class AppShadows {
  static const xs = [
    BoxShadow(color: Color(0x0D0C0E13), offset: Offset(0, 1), blurRadius: 2),
  ];
  static const sm = [
    BoxShadow(color: Color(0x0A0C0E13), offset: Offset(0, 1), blurRadius: 2),
    BoxShadow(color: Color(0x140C0E13), offset: Offset(0, 1), blurRadius: 3),
  ];
  static const md = [
    BoxShadow(color: Color(0x0D0C0E13), offset: Offset(0, 2), blurRadius: 4),
    BoxShadow(
      color: Color(0x1F0C0E13),
      offset: Offset(0, 4),
      blurRadius: 12,
      spreadRadius: -2,
    ),
  ];
  static const lg = [
    BoxShadow(color: Color(0x120C0E13), offset: Offset(0, 4), blurRadius: 8),
    BoxShadow(
      color: Color(0x290C0E13),
      offset: Offset(0, 12),
      blurRadius: 28,
      spreadRadius: -4,
    ),
  ];
}

/// Medidas de layout (`--size-*`).
abstract final class AppSizes {
  static const sidebar = 256.0;
  static const sidebarCollapsed = 64.0;
  static const topbar = 64.0;
  static const contentMax = 1600.0;
  static const controlSm = 32.0;
  static const controlMd = 36.0;
  static const controlLg = 40.0;
  static const row = 44.0;
  static const icon = 16.0;
  static const iconLg = 20.0;
}
