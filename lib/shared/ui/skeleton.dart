// C-19 Skeleton
import 'package:flutter/material.dart';
import 'package:oftal_web/core/theme/theme.dart';

/// Bloque gris que pulsa mientras carga.
class Skeleton extends StatefulWidget {
  const Skeleton({super.key, this.width, required this.height});
  final double? width;
  final double height;

  @override
  State<Skeleton> createState() => _SkeletonState();
}

class _SkeletonState extends State<Skeleton> with SingleTickerProviderStateMixin {
  late final _ctrl = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1400),
  )..repeat(reverse: true);

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return FadeTransition(
      opacity: Tween(begin: 1.0, end: 0.5).animate(_ctrl),
      child: Container(
        width: widget.width,
        height: widget.height,
        decoration: BoxDecoration(color: c.muted, borderRadius: AppRadius.sm),
      ),
    );
  }
}
