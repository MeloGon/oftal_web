// T-01 Color: escala del color primario (= `core/theme/primary-scale.ts` de Angular).
// A partir de un solo color genera los 11 tonos (50–950) en OKLCH y decide qué tono usar
// en cada rol (botón, hover, fondo tenue…) para modo claro y oscuro.
import 'dart:math' as math;

import 'package:flutter/painting.dart';

const steps = [50, 100, 200, 300, 400, 500, 600, 700, 800, 900, 950];
const _ladder = [0.975, 0.945, 0.89, 0.82, 0.73, 0.64, 0.55, 0.47, 0.4, 0.33, 0.26];
const _chroma = [0.1, 0.22, 0.42, 0.66, 0.88, 1.0, 1.0, 0.92, 0.8, 0.62, 0.42];

/// Colores sugeridos (Angular `PRESETS`).
const primaryPresets = [
  (name: 'Azul óptico', hex: '#1f6fe5'),
  (name: 'Turquesa', hex: '#0b9bb5'),
  (name: 'Verde menta', hex: '#14a37f'),
  (name: 'Violeta', hex: '#7655e6'),
  (name: 'Frambuesa', hex: '#d0336c'),
  (name: 'Coral', hex: '#ec5f45'),
  (name: 'Ámbar', hex: '#e9a21c'),
  (name: 'Grafito', hex: '#4a5263'),
];

/// Paleta de gráficas: se descartan los tonos que chocan con el primario.
const _chartPool = [
  (light: (0.74, 0.15, 68.0), dark: (0.66, 0.14, 68.0)),
  (light: (0.5, 0.19, 295.0), dark: (0.58, 0.17, 295.0)),
  (light: (0.7, 0.15, 130.0), dark: (0.64, 0.15, 130.0)),
  (light: (0.58, 0.19, 12.0), dark: (0.62, 0.18, 12.0)),
  (light: (0.62, 0.13, 235.0), dark: (0.66, 0.12, 235.0)),
  (light: (0.66, 0.16, 45.0), dark: (0.6, 0.16, 45.0)),
  (light: (0.6, 0.11, 178.0), dark: (0.64, 0.11, 178.0)),
];

typedef _V3 = (double, double, double);

double _toLin(double c) => c <= 0.04045 ? c / 12.92 : math.pow((c + 0.055) / 1.055, 2.4).toDouble();
double _toGamma(double c) => c <= 0.0031308 ? 12.92 * c : 1.055 * math.pow(c, 1 / 2.4) - 0.055;
double _cbrt(double x) => x < 0 ? -math.pow(-x, 1 / 3).toDouble() : math.pow(x, 1 / 3).toDouble();

_V3 _rgb(Color c) => (c.r, c.g, c.b);

_V3 _linToOklab(_V3 v) {
  final (r, g, b) = v;
  final l = _cbrt(0.4122214708 * r + 0.5363325363 * g + 0.0514459929 * b);
  final m = _cbrt(0.2119034982 * r + 0.6806995451 * g + 0.1073969566 * b);
  final s = _cbrt(0.0883024619 * r + 0.2817188376 * g + 0.6299787005 * b);
  return (
    0.2104542553 * l + 0.793617785 * m - 0.0040720468 * s,
    1.9779984951 * l - 2.428592205 * m + 0.4505937099 * s,
    0.0259040371 * l + 0.7827717662 * m - 0.808675766 * s,
  );
}

_V3 _oklchToLin(double lum, double c, double h) {
  final hr = h * math.pi / 180;
  final a = c * math.cos(hr), b = c * math.sin(hr);
  final l = math.pow(lum + 0.3963377774 * a + 0.2158037573 * b, 3).toDouble();
  final m = math.pow(lum - 0.1055613458 * a - 0.0638541728 * b, 3).toDouble();
  final s = math.pow(lum - 0.0894841775 * a - 1.291485548 * b, 3).toDouble();
  return (
    4.0767416621 * l - 3.3077115913 * m + 0.2309699292 * s,
    -1.2684380046 * l + 2.6097574011 * m - 0.3413193965 * s,
    -0.0041960863 * l - 0.7034186147 * m + 1.707614701 * s,
  );
}

bool _inGamut(_V3 v) => [v.$1, v.$2, v.$3].every((c) => c >= -0.0001 && c <= 1.0001);

_V3 _hexToOklch(Color color) {
  final (r, g, b) = _rgb(color);
  final (lum, a, bb) = _linToOklab((_toLin(r), _toLin(g), _toLin(b)));
  final c = math.sqrt(a * a + bb * bb);
  final h = (math.atan2(bb, a) * 180 / math.pi + 360) % 360;
  return (lum, c, c < 0.0001 ? 0 : h);
}

Color oklchColor(double lum, double c, double h) {
  var chroma = c;
  if (!_inGamut(_oklchToLin(lum, c, h))) {
    var lo = 0.0, hi = c;
    for (var i = 0; i < 24; i++) {
      final mid = (lo + hi) / 2;
      if (_inGamut(_oklchToLin(lum, mid, h))) {
        lo = mid;
      } else {
        hi = mid;
      }
    }
    chroma = lo;
  }
  final (r, g, b) = _oklchToLin(lum, chroma, h);
  int ch(double x) => (_toGamma(x.clamp(0, 1)) * 255).round().clamp(0, 255);
  return Color.fromARGB(255, ch(r), ch(g), ch(b));
}

double _luminance(Color c) => 0.2126 * _toLin(c.r) + 0.7152 * _toLin(c.g) + 0.0722 * _toLin(c.b);

double contrast(Color a, Color b) {
  final x = _luminance(a), y = _luminance(b);
  return (math.max(x, y) + 0.05) / (math.min(x, y) + 0.05);
}

Color hexToColor(String hex) {
  var h = hex.replaceFirst('#', '').trim();
  if (h.length == 3) h = h.split('').map((x) => '$x$x').join();
  return Color(0xFF000000 | int.parse(h.substring(0, 6), radix: 16));
}

/// Tonos que dependen del primario, ya resueltos para un modo.
class PrimaryRoles {
  const PrimaryRoles({
    required this.scale,
    required this.primary,
    required this.hover,
    required this.foreground,
    required this.subtle,
    required this.subtleForeground,
    required this.text,
    required this.ring,
    required this.chart,
  });

  final Map<int, Color> scale;
  final Color primary;
  final Color hover;
  final Color foreground;
  final Color subtle;
  final Color subtleForeground;
  final Color text;
  final Color ring;
  final List<Color> chart;
}

PrimaryRoles primaryRoles(String baseHex, {required bool dark}) {
  final base = hexToColor(baseHex);
  final (l0, c0, h0) = _hexToOklch(base);
  var anchor = 0;
  var best = 9.0;
  for (var i = 0; i < _ladder.length; i++) {
    final d = (_ladder[i] - l0).abs();
    if (d < best) {
      best = d;
      anchor = i;
    }
  }
  final scale = {
    for (var i = 0; i < steps.length; i++) steps[i]: i == anchor ? base : oklchColor(_ladder[i], c0 * _chroma[i], h0),
  };

  // = semanticFor: el tono del botón queda entre 400–700 (claro) o 300–500 (oscuro) y
  // se oscurece hasta tener buen contraste con blanco.
  const white = Color(0xFFFFFFFF);
  final dark950 = scale[950]!;
  var i = anchor.clamp(steps.indexOf(dark ? 300 : 400), steps.indexOf(dark ? 500 : 700));
  while (i < steps.length - 1 && contrast(scale[steps[i]]!, white) < 4.5) {
    i++;
  }
  final fill = scale[steps[i]]!;
  final fg = contrast(fill, white) >= 4.5
      ? white
      : contrast(fill, dark950) >= 4.5
      ? dark950
      : const Color(0xFF0B0D12);
  final dir = fg == white ? 1 : -1;
  Color step(int k) => scale[steps[k.clamp(0, 10)]]!;

  // = chartSeries: primario primero y luego los tonos del pool que no chocan con él.
  final (_, c500, h500) = _hexToOklch(scale[500]!);
  double hueDist(double a, double b) {
    final d = (a - b).abs() % 360;
    return d > 180 ? 360 - d : d;
  }

  final colorful = c500 >= 0.06;
  final pool = colorful ? _chartPool.where((p) => hueDist(p.light.$3, h500) >= 40).take(5) : _chartPool.take(6);
  final chart = [
    if (colorful) scale[500]!,
    for (final p in pool) dark ? oklchColor(p.dark.$1, p.dark.$2, p.dark.$3) : oklchColor(p.light.$1, p.light.$2, p.light.$3),
  ];

  return PrimaryRoles(
    scale: scale,
    primary: fill,
    hover: step(i + dir),
    foreground: fg,
    subtle: scale[dark ? 950 : 50]!,
    subtleForeground: scale[dark ? 200 : 700]!,
    text: scale[dark ? 300 : 700]!,
    ring: scale[dark ? 400 : 600]!,
    chart: chart,
  );
}
