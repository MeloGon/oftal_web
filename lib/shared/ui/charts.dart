// Gráficas (Angular: shared/ui/charts). Dibujadas a mano, con los colores del tema.
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:oftal_web/core/theme/theme.dart';

/// Máximo "redondo" para el eje (1, 2, 5, 10 × 10^n).
double niceMax(double max) {
  if (max <= 0) return 1;
  final pow = math.pow(10, (math.log(max) / math.ln10).floor()).toDouble();
  final n = max / pow;
  final step = n <= 1 ? 1 : n <= 2 ? 2 : n <= 5 ? 5 : 10;
  return step * pow;
}

/// Mini gráfica de tendencia (área + línea), 32 px de alto.
class Sparkline extends StatelessWidget {
  const Sparkline(this.values, {super.key});
  final List<double> values;

  @override
  Widget build(BuildContext context) {
    if (values.length < 2) return const SizedBox.shrink();
    return SizedBox(
      height: 32,
      width: double.infinity,
      child: CustomPaint(painter: _SparkPainter(values, context.colors.chart.first)),
    );
  }
}

class _SparkPainter extends CustomPainter {
  _SparkPainter(this.values, this.color);
  final List<double> values;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final max = values.reduce(math.max);
    final top = max <= 0 ? 1.0 : max;
    final dx = size.width / (values.length - 1);
    // Deja 2 px abajo y arriba para que la línea no se corte.
    Offset at(int i) => Offset(
      i * dx,
      size.height - 2 - (values[i] / top) * (size.height - 4),
    );
    final line = Path()..moveTo(at(0).dx, at(0).dy);
    for (var i = 1; i < values.length; i++) {
      line.lineTo(at(i).dx, at(i).dy);
    }
    final area = Path.from(line)
      ..lineTo(size.width, size.height)
      ..lineTo(0, size.height)
      ..close();
    canvas.drawPath(area, Paint()..color = color.withValues(alpha: 0.15));
    canvas.drawPath(
      line,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.75
        ..strokeJoin = StrokeJoin.round
        ..strokeCap = StrokeCap.round,
    );
  }

  @override
  bool shouldRepaint(_SparkPainter old) => old.values != values;
}

/// Barras verticales, 220 px de alto, con guías punteadas; la última barra va llena.
class BarChart extends StatelessWidget {
  const BarChart({super.key, required this.data, required this.format});
  final List<({String label, double value})> data;
  final String Function(double) format;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return SizedBox(
      height: 220,
      width: double.infinity,
      child: CustomPaint(
        painter: _BarPainter(
          data,
          bar: c.chart.first,
          guide: c.border,
          label: AppText.caption.copyWith(
            fontWeight: FontWeight.w400,
            fontSize: 12,
            color: c.mutedForeground,
          ),
        ),
      ),
    );
  }
}

class _BarPainter extends CustomPainter {
  _BarPainter(this.data, {required this.bar, required this.guide, required this.label});
  final List<({String label, double value})> data;
  final Color bar;
  final Color guide;
  final TextStyle label;

  static const _top = 12.0, _right = 8.0, _bottom = 28.0, _left = 8.0, _labelSlot = 44.0;

  @override
  void paint(Canvas canvas, Size size) {
    final plotW = size.width - _left - _right;
    final plotH = size.height - _top - _bottom;
    final guidePaint = Paint()
      ..color = guide
      ..strokeWidth = 1;
    for (final f in [0.0, 0.5, 1.0]) {
      final y = _top + plotH * (1 - f);
      if (f == 0) {
        canvas.drawLine(Offset(_left, y), Offset(size.width - _right, y), guidePaint);
      } else {
        for (double x = _left; x < size.width - _right; x += 7) {
          canvas.drawLine(Offset(x, y), Offset(math.min(x + 3, size.width - _right), y), guidePaint);
        }
      }
    }
    if (data.isEmpty) return;
    final top = niceMax(data.map((d) => d.value).reduce(math.max));
    final slot = plotW / data.length;
    final w = math.min(slot * 0.56, 44.0);
    final step = math.max(1, (data.length / math.max(1, (plotW / _labelSlot).floor())).ceil());
    for (var i = 0; i < data.length; i++) {
      final d = data[i];
      final h = d.value > 0 ? math.max(d.value / top * plotH, 3.0) : 0.0;
      final x = _left + slot * i + (slot - w) / 2;
      final last = i == data.length - 1;
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(x, _top + plotH - h, w, h),
          const Radius.circular(4),
        ),
        Paint()..color = last ? bar : bar.withValues(alpha: 0.55),
      );
      if ((data.length - 1 - i) % step == 0) {
        final tp = TextPainter(
          text: TextSpan(text: d.label, style: label),
          textDirection: TextDirection.ltr,
        )..layout();
        tp.paint(canvas, Offset(x + w / 2 - tp.width / 2, size.height - 8 - tp.height + 2));
      }
    }
  }

  @override
  bool shouldRepaint(_BarPainter old) => old.data != data;
}

/// Una porción de dona; sin [color] toma `chart-N` según la posición.
typedef DonutSlice = ({String label, double value, Color? color});

/// Dona de 144 px con total al centro y leyenda con % e importe.
class DonutChart extends StatelessWidget {
  const DonutChart({super.key, required this.slices, required this.format, this.centerLabel = 'Total'});
  final List<DonutSlice> slices;
  final String Function(double) format;
  final String centerLabel;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final total = slices.fold(0.0, (s, e) => s + e.value);
    final colored = [
      for (final (i, s) in slices.indexed)
        (label: s.label, value: s.value, color: s.color ?? c.chart[i % c.chart.length]),
    ];
    int pct(double v) => total > 0 ? (v / total * 100).round() : 0;

    final donut = SizedBox(
      width: 144,
      height: 144,
      child: CustomPaint(
        painter: _DonutPainter(colored, total, c.muted),
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(centerLabel, style: AppText.caption.copyWith(fontSize: 9.4, fontWeight: FontWeight.w400, color: c.mutedForeground)),
              Text(format(total), style: AppText.body.copyWith(fontSize: 13, fontWeight: FontWeight.w700, color: c.foreground)),
            ],
          ),
        ),
      ),
    );
    final legend = Column(
      mainAxisSize: MainAxisSize.min,
      spacing: 8,
      children: [
        for (final s in colored)
          Row(
            children: [
              Container(width: 10, height: 10, decoration: BoxDecoration(color: s.color, shape: BoxShape.circle)),
              const SizedBox(width: 8),
              Expanded(child: Text(s.label, overflow: TextOverflow.ellipsis, style: AppText.bodySm.copyWith(color: c.foreground))),
              const SizedBox(width: 8),
              Text('${pct(s.value)}%', style: AppText.bodySm.copyWith(color: c.mutedForeground)),
              SizedBox(
                width: 112,
                child: Text(
                  format(s.value),
                  textAlign: TextAlign.right,
                  style: AppText.bodySm.copyWith(fontWeight: FontWeight.w500, color: c.foreground),
                ),
              ),
            ],
          ),
      ],
    );
    // = flex-wrap: dona y leyenda lado a lado; la leyenda ocupa el resto (mín. 180 px).
    // Sin LayoutBuilder: la dona vive dentro de filas con IntrinsicHeight.
    return MediaQuery.sizeOf(context).width >= 640
        ? Row(spacing: 24, children: [donut, Expanded(child: legend)])
        : Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 16,
            children: [Center(child: donut), legend],
          );
  }
}

class _DonutPainter extends CustomPainter {
  _DonutPainter(this.slices, this.total, this.track);
  final List<({String label, double value, Color color})> slices;
  final double total;
  final Color track;

  @override
  void paint(Canvas canvas, Size size) {
    // viewBox 100: radio 40, trazo 14.
    final scale = size.width / 100;
    final rect = Rect.fromCircle(center: size.center(Offset.zero), radius: 40 * scale);
    final stroke = 14 * scale;
    canvas.drawArc(rect, 0, math.pi * 2, false, Paint()..color = track..style = PaintingStyle.stroke..strokeWidth = stroke);
    if (total <= 0) return;
    var start = -math.pi / 2;
    for (final s in slices) {
      final sweep = s.value / total * math.pi * 2;
      canvas.drawArc(rect, start, sweep, false, Paint()..color = s.color..style = PaintingStyle.stroke..strokeWidth = stroke);
      start += sweep;
    }
  }

  @override
  bool shouldRepaint(_DonutPainter old) => old.slices != slices;
}

typedef RankItem = ({String label, double value, String valueLabel, String? hint});

/// Ranking con barra proporcional al primero (`onv-rank-bars`).
class RankBars extends StatelessWidget {
  const RankBars({super.key, required this.items, this.avatars = false});
  final List<RankItem> items;
  final bool avatars;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final max = items.isEmpty ? 1.0 : items.map((i) => i.value).reduce(math.max);
    return Column(
      spacing: 12,
      children: [
        for (final (i, item) in items.indexed)
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(
                width: 16,
                child: Padding(
                  padding: const EdgeInsets.only(top: 2),
                  child: Text('${i + 1}', textAlign: TextAlign.right, style: AppText.caption.copyWith(color: c.mutedForeground)),
                ),
              ),
              const SizedBox(width: 12),
              if (avatars) ...[
                Container(
                  width: 28,
                  height: 28,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(color: c.muted, shape: BoxShape.circle),
                  child: Text(
                    item.label.isEmpty ? '?' : item.label[0].toUpperCase(),
                    style: AppText.caption.copyWith(fontWeight: FontWeight.w600, color: c.foreground),
                  ),
                ),
                const SizedBox(width: 12),
              ],
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.baseline,
                      textBaseline: TextBaseline.alphabetic,
                      children: [
                        Expanded(child: Text(item.label, overflow: TextOverflow.ellipsis, style: AppText.body.copyWith(fontWeight: FontWeight.w500, color: c.foreground))),
                        const SizedBox(width: 12),
                        Text(item.valueLabel, style: AppText.bodySm.copyWith(fontWeight: FontWeight.w500, color: c.foreground)),
                      ],
                    ),
                    if (item.hint != null)
                      Text(item.hint!, overflow: TextOverflow.ellipsis, style: AppText.caption.copyWith(fontWeight: FontWeight.w400, color: c.mutedForeground)),
                    const SizedBox(height: 6),
                    ClipRRect(
                      borderRadius: AppRadius.full,
                      child: Stack(
                        children: [
                          Container(height: 6, color: c.muted),
                          FractionallySizedBox(
                            widthFactor: max > 0 ? (item.value / max).clamp(0, 1) : 0,
                            child: Container(
                              height: 6,
                              decoration: BoxDecoration(
                                color: i == 0 ? c.chart.first : c.chart.first.withValues(alpha: 0.55),
                                borderRadius: AppRadius.full,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
      ],
    );
  }
}
