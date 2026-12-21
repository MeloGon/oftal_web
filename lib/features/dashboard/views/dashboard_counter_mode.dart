import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:oftal_web/core/domain/module_permissions.dart';
import 'package:oftal_web/core/theme/theme.dart';
import 'package:oftal_web/router/router_name.dart';
import 'package:oftal_web/shared/providers/providers.dart';
import 'package:oftal_web/shared/widgets/security_lock_screen.dart';
import 'package:shadcn_ui/shadcn_ui.dart';

class _CounterAction {
  const _CounterAction({
    required this.module,
    required this.label,
    required this.description,
    required this.path,
    required this.icon,
    this.primary = false,
  });

  final String module;
  final String label;
  final String description;
  final String path;
  final IconData icon;
  final bool primary;
}

const _counterActions = <_CounterAction>[
  _CounterAction(
    module: 'sell',
    label: 'Nueva venta',
    description: 'Registrar una venta en 3 pasos y generar recibo PDF.',
    path: RouterName.sell,
    icon: LucideIcons.shoppingCart,
    primary: true,
  ),
  _CounterAction(
    module: 'search_patient',
    label: 'Buscar paciente',
    description: 'Consultar ficha clínica, recetas, historial y pagos.',
    path: RouterName.searchPatient,
    icon: LucideIcons.search,
  ),
  _CounterAction(
    module: 'sales_history',
    label: 'Historial de ventas',
    description: 'Revisar ventas recientes, registrar abonos y ver saldos.',
    path: RouterName.salesHistory,
    icon: LucideIcons.receipt,
  ),
  _CounterAction(
    module: 'expenses',
    label: 'Egresos',
    description: 'Registrar gastos operativos del día en la sucursal.',
    path: RouterName.expenses,
    icon: LucideIcons.wallet,
  ),
];

/// Modo mostrador del Dashboard: se muestra cuando el usuario activó la protección de cifras
/// del Dashboard y aún no ha ingresado su contraseña. Ofrece accesos rápidos operativos sin
/// consultar ni exponer montos, gráficas ni rankings.
class DashboardCounterMode extends ConsumerWidget {
  const DashboardCounterMode({super.key, this.userName});

  final String? userName;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colors;
    final role = ref.watch(authProvider.select((s) => s.profile?.role));
    final overrides =
        ref.watch(currentModuleOverridesProvider).value ??
        const <ModulePermissionOverride>[];
    final visibleActions = _counterActions
        .where((a) => hasModuleAccess(role, a.module, overrides))
        .toList();
    final firstName = (userName ?? '').trim().split(RegExp(r'\s+')).first;
    final width = MediaQuery.sizeOf(context).width;
    final wide = width >= 1024;
    final twoCols = width >= 640;
    final padding = width >= 768 ? 24.0 : 16.0;

    final actionsGrid = LayoutBuilder(
      builder: (context, constraints) {
        const gap = 12.0;
        final cols = twoCols ? 2 : 1;
        final cardWidth = (constraints.maxWidth - gap * (cols - 1)) / cols;
        return Wrap(
          spacing: gap,
          runSpacing: gap,
          children: [
            for (final action in visibleActions)
              SizedBox(
                width: cardWidth,
                child: _CounterActionCard(
                  action: action,
                  onTap: () => context.go(action.path),
                ),
              ),
          ],
        );
      },
    );

    const lockCard = SecurityLockScreen(
      compact: true,
      title: 'Resumen financiero protegido',
      description:
          'Ingresa tu contraseña para ver totales de ventas, gráficas, cobranza y rankings.',
      submitLabel: 'Ver resumen completo',
    );

    return SingleChildScrollView(
      padding: EdgeInsets.all(padding),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1024),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: AppSpace.s6,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: 4,
                children: [
                  Text(
                    firstName.isNotEmpty ? 'Hola, $firstName' : 'Inicio de mostrador',
                    style: AppText.heading.copyWith(color: c.foreground),
                  ),
                  Text(
                    'Accesos rápidos listos para atender en mostrador. Las cifras del resumen están protegidas.',
                    style: AppText.bodySm.copyWith(color: c.mutedForeground),
                  ),
                ],
              ),
              if (wide)
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: AppSpace.s6,
                  children: [
                    Expanded(flex: 3, child: actionsGrid),
                    const Expanded(flex: 2, child: lockCard),
                  ],
                )
              else
                Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: AppSpace.s6,
                  children: [actionsGrid, lockCard],
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CounterActionCard extends StatefulWidget {
  const _CounterActionCard({required this.action, required this.onTap});
  final _CounterAction action;
  final VoidCallback onTap;

  @override
  State<_CounterActionCard> createState() => _CounterActionCardState();
}

class _CounterActionCardState extends State<_CounterActionCard> {
  bool _hover = false;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final primary = widget.action.primary;
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hover = true),
      onExit: (_) => setState(() => _hover = false),
      child: GestureDetector(
        onTap: widget.onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 120),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: primary
                ? (_hover ? c.primary.withValues(alpha: 0.12) : c.primarySubtle.withValues(alpha: 0.55))
                : (_hover ? c.subtle : c.card),
            border: Border.all(
              color: primary
                  ? (_hover ? c.primary.withValues(alpha: 0.6) : c.primary.withValues(alpha: 0.35))
                  : (_hover ? c.primary.withValues(alpha: 0.45) : c.border),
            ),
            borderRadius: AppRadius.xl,
            boxShadow: AppShadows.sm,
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 14,
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: primary ? c.primary : c.primarySubtle,
                  borderRadius: AppRadius.lg,
                ),
                child: Icon(
                  widget.action.icon,
                  size: 20,
                  color: primary ? c.primaryForeground : c.primarySubtleForeground,
                ),
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: 4,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            widget.action.label,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppText.body.copyWith(
                              fontWeight: FontWeight.w600,
                              color: c.foreground,
                            ),
                          ),
                        ),
                        Icon(
                          LucideIcons.chevronRight,
                          size: 16,
                          color: _hover ? c.foreground : c.mutedForeground,
                        ),
                      ],
                    ),
                    Text(
                      widget.action.description,
                      style: AppText.caption.copyWith(
                        color: c.mutedForeground,
                        height: 1.4,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
