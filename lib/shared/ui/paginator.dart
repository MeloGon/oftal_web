// C-08 Paginator
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:oftal_web/core/theme/theme.dart';
import 'package:shadcn_ui/shadcn_ui.dart';

/// "Filas por página", "Mostrando 1–25 de 15127" y números de página con "…".
class Paginator extends StatelessWidget {
  const Paginator({
    super.key,
    required this.page,
    required this.pageSize,
    required this.total,
    required this.onPage,
    this.onPageSize,
    this.pageSizes = const [10, 25, 50, 100],
  });

  final int page;
  final int pageSize;
  final int total;
  final ValueChanged<int> onPage;
  final ValueChanged<int>? onPageSize;
  final List<int> pageSizes;

  int get _pages => math.max(1, (total / pageSize).ceil());

  /// 1 … 4 5 6 … 20 (siempre primera, última y vecinas de la actual).
  List<int?> get _items {
    final last = _pages;
    if (last <= 7) return [for (var i = 1; i <= last; i++) i];
    final set = <int>{1, last, page - 1, page, page + 1}..removeWhere((p) => p < 1 || p > last);
    if (page <= 3) set.addAll([2, 3, 4]);
    if (page >= last - 2) set.addAll([last - 3, last - 2, last - 1]);
    final sorted = set.toList()..sort();
    final out = <int?>[];
    for (final p in sorted) {
      if (out.isNotEmpty && p - (out.last ?? p) > 1) out.add(null);
      out.add(p);
    }
    return out;
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final first = total == 0 ? 0 : (page - 1) * pageSize + 1;
    final lastShown = math.min(page * pageSize, total);
    final small = AppText.bodySm.copyWith(color: c.mutedForeground);

    Widget pageButton(Widget child, VoidCallback? onTap, {bool current = false}) => SizedBox(
      width: 32,
      height: 32,
      child: ShadButton.ghost(
        padding: EdgeInsets.zero,
        enabled: onTap != null,
        onPressed: onTap,
        decoration: current
            ? ShadDecoration(border: ShadBorder.all(color: c.input, radius: AppRadius.sm))
            : null,
        child: child,
      ),
    );

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpace.s4, vertical: AppSpace.s2),
      child: Wrap(
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: 16,
        runSpacing: 8,
        children: [
          if (onPageSize != null)
            Row(
              mainAxisSize: MainAxisSize.min,
              spacing: 8,
              children: [
                Text('Filas por página', style: small),
                ShadSelect<int>(
                  minWidth: 72,
                  initialValue: pageSize,
                  selectedOptionBuilder: (context, v) => Text('$v'),
                  onChanged: (v) => v == null ? null : onPageSize!(v),
                  options: [for (final s in pageSizes) ShadOption(value: s, child: Text('$s'))],
                ),
              ],
            ),
          Text(
            total == 0 ? 'Sin resultados' : 'Mostrando $first–$lastShown de $total',
            style: AppText.bodySm.copyWith(color: c.foreground),
          ),
          Row(
            mainAxisSize: MainAxisSize.min,
            spacing: 4,
            children: [
              pageButton(
                Icon(LucideIcons.chevronLeft, size: 16, color: page <= 1 ? c.disabledForeground : c.foreground),
                page <= 1 ? null : () => onPage(page - 1),
              ),
              for (final item in _items)
                item == null
                    ? SizedBox(width: 32, child: Center(child: Text('…', style: small)))
                    : pageButton(
                        Text(
                          '$item',
                          style: AppText.bodySm.copyWith(
                            fontWeight: item == page ? FontWeight.w600 : FontWeight.w400,
                            color: c.foreground,
                          ),
                        ),
                        () => onPage(item),
                        current: item == page,
                      ),
              pageButton(
                Icon(LucideIcons.chevronRight, size: 16, color: page >= _pages ? c.disabledForeground : c.foreground),
                page >= _pages ? null : () => onPage(page + 1),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
