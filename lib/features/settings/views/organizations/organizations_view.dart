import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:oftal_web/core/data/datasources/remote/branches_remote_datasource.dart';
import 'package:oftal_web/core/data/datasources/remote/seller_remote_datasource.dart';
import 'package:oftal_web/core/domain/module_permissions.dart';
import 'package:oftal_web/core/theme/theme.dart';
import 'package:oftal_web/features/settings/views/branches/branches_view.dart';
import 'package:oftal_web/router/router_name.dart';
import 'package:oftal_web/shared/providers/providers.dart';
import 'package:oftal_web/shared/ui/ui.dart';
import 'package:oftal_web/shared/utils/supabase_error_message.dart';
import 'package:shadcn_ui/shadcn_ui.dart';

/// Hub de Empresas (Nivel 1, exclusivo de `megadmin`).
/// Lista todas las organizaciones con sus métricas clave (sucursales, vendedores y permisos)
/// y permite crear nuevas empresas o abrir su panel unificado con tabs.
class OrganizationsView extends ConsumerWidget {
  const OrganizationsView({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colors;
    final orgsAsync = ref.watch(organizationsListProvider);
    final branches = ref.watch(branchesProvider).value ?? const <Branch>[];
    final sellers = ref.watch(managedSellersProvider).value ?? const <ManagedSeller>[];
    final overrides =
        ref.watch(allModuleOverridesProvider).value ?? const <ModulePermissionOverride>[];

    final orgs = orgsAsync.value ?? const <OrganizationSummary>[];
    final loading = orgsAsync.isLoading && !orgsAsync.hasValue;
    final padding = MediaQuery.sizeOf(context).width >= 768 ? 24.0 : 16.0;
    final twoCols = MediaQuery.sizeOf(context).width >= 820;

    return SingleChildScrollView(
      padding: EdgeInsets.all(padding),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1024),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: AppSpace.s5,
            children: [
              Wrap(
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: 12,
                runSpacing: 12,
                children: [
                  AppBadge(
                    '${orgs.length} ${orgs.length == 1 ? 'empresa' : 'empresas'}',
                    tone: BadgeTone.neutral,
                  ),
                  ShadButton(
                    onPressed: () => showCompanyWizardDialog(context),
                    leading: const Icon(LucideIcons.plus, size: 16),
                    child: const Text('Nueva empresa'),
                  ),
                ],
              ),
              if (orgsAsync.hasError)
                FormError(mapSupabaseErrorMessage(orgsAsync.error!)),
              if (loading)
                _OrganizationsSkeleton(twoCols: twoCols)
              else if (orgs.isEmpty && !orgsAsync.hasError)
                SectionCard(
                  padding: EdgeInsets.zero,
                  child: EmptyStateView(
                    icon: LucideIcons.building2,
                    title: 'Sin empresas registradas',
                    text:
                        'Crea tu primera empresa para administrar sus sucursales, vendedores y permisos.',
                    actions: [
                      ShadButton(
                        onPressed: () => showCompanyWizardDialog(context),
                        leading: const Icon(LucideIcons.plus, size: 16),
                        child: const Text('Nueva empresa'),
                      ),
                    ],
                  ),
                )
              else
                LayoutBuilder(
                  builder: (context, constraints) {
                    const gap = 16.0;
                    final cols = twoCols ? 2 : 1;
                    final cardWidth = (constraints.maxWidth - gap * (cols - 1)) / cols;
                    return Wrap(
                      spacing: gap,
                      runSpacing: gap,
                      children: [
                        for (final org in orgs)
                          SizedBox(
                            width: cardWidth,
                            child: _OrganizationCard(
                              org: org,
                              openBranches: branches
                                  .where((b) => b.companyId == org.id && b.active)
                                  .length,
                              closedBranches: branches
                                  .where((b) => b.companyId == org.id && !b.active)
                                  .length,
                              activeSellers: sellers
                                  .where((s) => s.companyId == org.id && s.active)
                                  .length,
                              customizedPermissions: countCustomizedPermissions(
                                overrides.where((o) => o.organizationId == org.id).toList(),
                              ),
                              onTap: () => context.go(RouterName.organizationDetail(org.id)),
                            ),
                          ),
                      ],
                    );
                  },
                ),
              if (c.border == Colors.transparent) const SizedBox.shrink(),
            ],
          ),
        ),
      ),
    );
  }
}

class _OrganizationCard extends StatefulWidget {
  const _OrganizationCard({
    required this.org,
    required this.openBranches,
    required this.closedBranches,
    required this.activeSellers,
    required this.customizedPermissions,
    required this.onTap,
  });

  final OrganizationSummary org;
  final int openBranches;
  final int closedBranches;
  final int activeSellers;
  final int customizedPermissions;
  final VoidCallback onTap;

  @override
  State<_OrganizationCard> createState() => _OrganizationCardState();
}

class _OrganizationCardState extends State<_OrganizationCard> {
  bool _hover = false;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final open = widget.openBranches;
    final closed = widget.closedBranches;
    final activeSellers = widget.activeSellers;
    final custom = widget.customizedPermissions;

    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hover = true),
      onExit: (_) => setState(() => _hover = false),
      child: GestureDetector(
        onTap: widget.onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 120),
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: _hover ? c.subtle : c.card,
            border: Border.all(
              color: _hover ? c.primary.withValues(alpha: 0.45) : c.border,
            ),
            borderRadius: AppRadius.xl,
            boxShadow: AppShadows.sm,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 16,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: 12,
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: c.primarySubtle,
                      borderRadius: AppRadius.lg,
                    ),
                    child: Icon(
                      LucideIcons.building2,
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
                          widget.org.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppText.subheading.copyWith(color: c.foreground),
                        ),
                        Text(
                          'Sucursales, vendedores y permisos',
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
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  AppBadge(
                    '$open ${open == 1 ? 'sucursal abierta' : 'sucursales abiertas'}${closed > 0 ? ' · $closed cerr.' : ''}',
                    tone: BadgeTone.neutral,
                  ),
                  AppBadge(
                    '$activeSellers ${activeSellers == 1 ? 'vendedor activo' : 'vendedores activos'}',
                    tone: BadgeTone.neutral,
                  ),
                  AppBadge(
                    custom > 0
                        ? '$custom ${custom == 1 ? 'permiso personalizado' : 'permisos personalizados'}'
                        : 'Permisos por defecto',
                    tone: custom > 0 ? BadgeTone.info : BadgeTone.neutral,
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

class _OrganizationsSkeleton extends StatelessWidget {
  const _OrganizationsSkeleton({required this.twoCols});
  final bool twoCols;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    Widget card() => Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: c.card,
            border: Border.all(color: c.border),
            borderRadius: AppRadius.xl,
          ),
          child: const Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 16,
            children: [
              Row(
                spacing: 12,
                children: [
                  Skeleton(width: 40, height: 40),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    spacing: 6,
                    children: [
                      Skeleton(width: 160, height: 14),
                      Skeleton(width: 110, height: 11),
                    ],
                  ),
                ],
              ),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  Skeleton(width: 110, height: 22),
                  Skeleton(width: 110, height: 22),
                  Skeleton(width: 120, height: 22),
                ],
              ),
            ],
          ),
        );

    return twoCols
        ? Row(
            spacing: 16,
            children: [Expanded(child: card()), Expanded(child: card())],
          )
        : Column(spacing: 16, children: [card(), card()]);
  }
}
