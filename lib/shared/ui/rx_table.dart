// C-22 Rx table (solo lectura)
import 'package:flutter/material.dart';
import 'package:oftal_web/core/theme/theme.dart';

double? _parse(String raw) {
  final t = raw.trim().replaceAll(',', '.').replaceAll('−', '-');
  if (t.isEmpty) return null;
  return double.tryParse(t);
}

/// "+3.50" / "−6.00" / "0.00"; texto libre se deja igual; vacío → "—".
String formatDiopter(String raw) {
  final n = _parse(raw);
  if (n == null) return raw.trim().isEmpty ? '—' : raw.trim();
  if (n == 0) return '0.00';
  return '${n > 0 ? '+' : '−'}${n.abs().toStringAsFixed(2)}';
}

/// "5°"; texto libre se deja igual; vacío → "—".
String formatAxis(String raw) {
  final n = _parse(raw);
  if (n == null) return raw.trim().isEmpty ? '—' : raw.trim();
  return '${n.round()}°';
}

typedef RxEye = ({String esf, String cil, String eje, String av});

/// Graduación OD/OI: ESF, CIL, EJE y AV, en monoespaciada; los positivos en azul.
class RxView extends StatelessWidget {
  const RxView({super.key, required this.od, required this.oi});
  final RxEye od;
  final RxEye oi;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final mono = AppText.code.copyWith(fontSize: 14, height: 20 / 14, color: c.foreground);
    TextStyle tone(String raw) {
      final n = _parse(raw);
      if (n == null) return raw.trim().isEmpty ? mono.copyWith(color: c.mutedForeground) : mono;
      if (n == 0) return mono.copyWith(color: c.mutedForeground);
      return n > 0 ? mono.copyWith(color: c.primaryText) : mono;
    }

    Widget eyeTag(String eye, bool solid) => Container(
      width: 30,
      height: 22,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: solid ? c.foreground : null,
        border: solid ? null : Border.all(color: c.borderStrong),
        borderRadius: AppRadius.md,
      ),
      child: Text(
        eye,
        style: AppText.caption.copyWith(
          fontSize: 11,
          fontWeight: FontWeight.w700,
          color: solid ? c.card : c.foreground,
        ),
      ),
    );

    Widget num(String text, TextStyle style) =>
        Expanded(child: Text(text, textAlign: TextAlign.right, style: style));

    Widget row(String eye, bool solid, RxEye v) => Container(
      decoration: BoxDecoration(border: Border(top: BorderSide(color: c.border))),
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: IntrinsicHeight(
        child: Row(
          children: [
            Padding(padding: const EdgeInsets.only(left: 12), child: SizedBox(width: 44, child: Align(alignment: Alignment.centerLeft, child: eyeTag(eye, solid)))),
            num(formatDiopter(v.esf), tone(v.esf)),
            num(formatDiopter(v.cil), tone(v.cil)),
            num(formatAxis(v.eje), mono),
            VerticalDivider(width: 1, color: c.border),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.only(right: 12),
                child: Text(v.av.trim().isEmpty ? '—' : v.av.trim(), textAlign: TextAlign.right, style: mono),
              ),
            ),
          ],
        ),
      ),
    );

    final head = AppText.caption.copyWith(fontWeight: FontWeight.w400, color: c.mutedForeground);
    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(border: Border.all(color: c.border), borderRadius: AppRadius.md),
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 6),
            child: IntrinsicHeight(
              child: Row(
                children: [
                  const SizedBox(width: 56),
                  Expanded(child: Text('ESF', textAlign: TextAlign.right, style: head)),
                  Expanded(child: Text('CIL', textAlign: TextAlign.right, style: head)),
                  Expanded(child: Text('EJE', textAlign: TextAlign.right, style: head)),
                  VerticalDivider(width: 1, color: c.border),
                  Expanded(child: Padding(padding: const EdgeInsets.only(right: 12), child: Text('AV', textAlign: TextAlign.right, style: head))),
                ],
              ),
            ),
          ),
          row('OD', true, od),
          row('OI', false, oi),
        ],
      ),
    );
  }
}
