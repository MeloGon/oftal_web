import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:oftal_web/core/theme/theme.dart';
import 'package:oftal_web/router/router_name.dart';
import 'package:oftal_web/shared/layouts/dashboard/dashboard_nav.dart';
import 'package:oftal_web/shared/models/shared_models.dart';
import 'package:oftal_web/shared/providers/providers.dart';
import 'package:oftal_web/shared/ui/ui.dart';
import 'package:shadcn_ui/shadcn_ui.dart';

class PatientDetailHeader extends ConsumerWidget {
  const PatientDetailHeader({
    super.key,
    required this.patient,
    required this.archived,
    required this.onEdit,
    required this.onDelete,
    required this.onRestore,
  });

  final PatientModel patient;
  final bool archived;
  final VoidCallback onEdit;
  final VoidCallback onDelete;
  final VoidCallback onRestore;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colors;
    final canRestore = hasRole(ref.watch(authProvider.select((s) => s.profile?.role)), 'admin');
    final info = Row(
      mainAxisSize: MainAxisSize.min,
      spacing: 12,
      children: [
        AppAvatar(patient.name, size: 56),
        Flexible(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 4,
            children: [
              Wrap(
                spacing: 8,
                runSpacing: 4,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Text(patient.name, style: AppText.heading.copyWith(color: c.foreground)),
                  if (patient.branch.isNotEmpty)
                    AppBadge(patient.branch, tone: BadgeTone.outline, icon: LucideIcons.mapPin),
                  if (archived) const AppBadge('Archivado', tone: BadgeTone.warning),
                ],
              ),
              Wrap(
                spacing: 12,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  if (patient.phone.isNotEmpty)
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      spacing: 4,
                      children: [
                        Icon(LucideIcons.phone, size: 14, color: c.mutedForeground),
                        Text(patient.phone, style: AppText.bodySm.copyWith(color: c.mutedForeground)),
                      ],
                    ),
                  Text(
                    'Registrado el ${patient.registerDate.replaceAll('-', '/')}',
                    style: AppText.bodySm.copyWith(color: c.mutedForeground),
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    );

    final actions = Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        ShadButton.outline(
          onPressed: () => context.go(RouterName.sell),
          leading: const Icon(LucideIcons.shoppingCart, size: 15),
          child: const Text('Ir a vender'),
        ),
        ShadButton.outline(
          onPressed: onEdit,
          leading: const Icon(LucideIcons.squarePen, size: 15),
          child: const Text('Editar'),
        ),
        if (archived)
          if (canRestore)
            ShadButton.outline(
              onPressed: onRestore,
              leading: const Icon(LucideIcons.archiveRestore, size: 15),
              child: const Text('Restaurar'),
            )
          else
            const SizedBox.shrink()
        else
          ShadButton.outline(
            onPressed: onDelete,
            foregroundColor: c.dangerSubtleForeground,
            hoverForegroundColor: c.dangerSubtleForeground,
            hoverBackgroundColor: c.dangerSubtle,
            leading: const Icon(LucideIcons.trash2, size: 15),
            child: const Text('Eliminar…'),
          ),
      ],
    );

    return SectionCard(
      padding: const EdgeInsets.all(AppSpace.s5),
      child: MediaQuery.sizeOf(context).width >= 768
          ? Row(children: [Expanded(child: info), actions])
          : Column(crossAxisAlignment: CrossAxisAlignment.start, spacing: 16, children: [info, actions]),
    );
  }
}
