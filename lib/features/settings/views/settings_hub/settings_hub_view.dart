import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:oftal_web/core/domain/module_permissions.dart';
import 'package:oftal_web/core/theme/theme.dart';
import 'package:oftal_web/shared/layouts/dashboard/dashboard_nav.dart';
import 'package:oftal_web/shared/providers/providers.dart';
import 'package:oftal_web/shared/ui/ui.dart';
import 'package:shadcn_ui/shadcn_ui.dart';

/// Hub unificado de Configuración (`/dashboard/settings`).
/// Agrupa Inventario, Reportes y Administración mostrando solo los módulos
/// habilitados para el rol del usuario en `rol_modulo_permisos`.
class SettingsHubView extends ConsumerWidget {
  const SettingsHubView({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colors;
    final role = ref.watch(authProvider.select((s) => s.profile?.role));
    final overrides =
        ref.watch(currentModuleOverridesProvider).value ??
        const <ModulePermissionOverride>[];
    final sections = getVisibleSettingsHubSections(role, overrides);
    final padding = MediaQuery.sizeOf(context).width >= 768 ? 24.0 : 16.0;
    final twoCols = MediaQuery.sizeOf(context).width >= 640;

    return SingleChildScrollView(
      padding: EdgeInsets.all(padding),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 896),
          child: sections.isEmpty
              ? const SectionCard(
                  padding: EdgeInsets.zero,
                  child: EmptyStateView(
                    icon: LucideIcons.settings,
                    title: 'Sin secciones disponibles',
                    text: 'No tienes módulos habilitados dentro de Configuración.',
                  ),
                )
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: AppSpace.s6,
                  children: [
                    for (final section in sections)
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        spacing: AppSpace.s3,
                        children: [
                          Text(
                            section.title.toUpperCase(),
                            style: AppText.overline.copyWith(color: c.mutedForeground),
                          ),
                          LayoutBuilder(
                            builder: (context, constraints) {
                              const gap = 12.0;
                              final cols = twoCols ? 2 : 1;
                              final cardWidth =
                                  (constraints.maxWidth - gap * (cols - 1)) / cols;
                              return Wrap(
                                spacing: gap,
                                runSpacing: gap,
                                children: [
                                  for (final item in section.items)
                                    SizedBox(
                                      width: cardWidth,
                                      child: _HubCard(
                                        item: item,
                                        description: pageData(item.path).description ?? '',
                                        onTap: () => context.go(item.path),
                                      ),
                                    ),
                                ],
                              );
                            },
                          ),
                        ],
                      ),
                  ],
                ),
        ),
      ),
    );
  }
}

class _HubCard extends StatefulWidget {
  const _HubCard({
    required this.item,
    required this.description,
    required this.onTap,
  });

  final NavItem item;
  final String description;
  final VoidCallback onTap;

  @override
  State<_HubCard> createState() => _HubCardState();
}

class _HubCardState extends State<_HubCard> {
  bool _hover = false;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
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
            color: _hover ? c.subtle : c.card,
            border: Border.all(
              color: _hover ? c.primary.withValues(alpha: 0.45) : c.border,
            ),
            borderRadius: AppRadius.xl,
            boxShadow: AppShadows.sm,
          ),
          child: Row(
            spacing: 14,
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: c.primarySubtle,
                  borderRadius: AppRadius.lg,
                ),
                child: Icon(
                  widget.item.icon,
                  size: 20,
                  color: c.primarySubtleForeground,
                ),
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: 2,
                  children: [
                    Text(
                      widget.item.label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppText.body.copyWith(
                        fontWeight: FontWeight.w600,
                        color: c.foreground,
                      ),
                    ),
                    Text(
                      widget.description,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: AppText.caption.copyWith(color: c.mutedForeground),
                    ),
                  ],
                ),
              ),
              Icon(
                LucideIcons.chevronRight,
                size: 16,
                color: _hover ? c.foreground : c.mutedForeground,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
