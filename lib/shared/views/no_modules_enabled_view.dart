import 'package:flutter/material.dart';
import 'package:oftal_web/shared/ui/ui.dart';
import 'package:shadcn_ui/shadcn_ui.dart';

/// Estado seguro cuando un rol no tiene ningún módulo habilitado en `rol_modulo_permisos`.
class NoModulesEnabledView extends StatelessWidget {
  const NoModulesEnabledView({super.key});

  @override
  Widget build(BuildContext context) {
    final padding = MediaQuery.sizeOf(context).width >= 768 ? 24.0 : 16.0;
    return Center(
      child: Padding(
        padding: EdgeInsets.all(padding),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 460),
          child: const SectionCard(
            padding: EdgeInsets.zero,
            child: EmptyStateView(
              icon: LucideIcons.shieldAlert,
              title: 'Sin módulos habilitados',
              text:
                  'Tu rol no tiene módulos activos en esta empresa. Pide a un administrador que habilite al menos una sección.',
            ),
          ),
        ),
      ),
    );
  }
}
