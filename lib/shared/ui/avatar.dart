// C-19 Avatar
import 'package:flutter/material.dart';
import 'package:oftal_web/core/theme/theme.dart';

/// Iniciales en un círculo: "María Fernanda Quispe Huamán" → "MQ"... en la práctica
/// toma la primera letra de las dos primeras palabras ("ASTETE GORDILLO" → "AG").
class AppAvatar extends StatelessWidget {
  const AppAvatar(this.name, {super.key, this.size = 32, this.primary = false});
  final String name;
  final double size;
  final bool primary;

  static String initials(String name) {
    final parts = name.trim().split(RegExp(r'\s+')).where((p) => p.isNotEmpty);
    return parts.take(2).map((p) => p[0].toUpperCase()).join();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: primary ? c.primarySubtle : c.muted,
        shape: BoxShape.circle,
      ),
      child: Text(
        initials(name),
        style: AppText.caption.copyWith(
          fontSize: size * 0.375,
          fontWeight: FontWeight.w600,
          color: primary ? c.primarySubtleForeground : c.foreground,
        ),
      ),
    );
  }
}
