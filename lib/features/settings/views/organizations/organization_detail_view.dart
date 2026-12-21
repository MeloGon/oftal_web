import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:oftal_web/core/data/datasources/remote/branches_remote_datasource.dart';
import 'package:oftal_web/core/data/datasources/remote/seller_remote_datasource.dart';
import 'package:oftal_web/core/domain/module_permissions.dart';
import 'package:oftal_web/core/theme/theme.dart';
import 'package:oftal_web/features/settings/views/branches/branches_view.dart';
import 'package:oftal_web/features/settings/views/role_permissions/role_permissions_panel.dart';
import 'package:oftal_web/features/settings/views/sellers/sellers_panel.dart';
import 'package:oftal_web/router/router_name.dart';
import 'package:oftal_web/shared/providers/providers.dart';
import 'package:oftal_web/shared/ui/ui.dart';
import 'package:oftal_web/shared/utils/supabase_error_message.dart';
import 'package:shadcn_ui/shadcn_ui.dart';

/// Panel unificado de una Empresa (Nivel 2 del Hub de Empresas, exclusivo de `megadmin`).
/// Agrupa 3 tabs sincronizados con `?tab=branches|sellers|permissions`:
///   - Sucursales
///   - Vendedores
///   - Permisos por rol
class OrganizationDetailView extends ConsumerWidget {
  const OrganizationDetailView({
    super.key,
    required this.orgId,
    this.tabParam,
  });

  final String orgId;
  final String? tabParam;

  String get _activeTab =>
      tabParam == 'sellers' || tabParam == 'permissions' ? tabParam! : 'branches';

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colors;
    final orgsAsync = ref.watch(organizationsListProvider);
    final orgs = orgsAsync.value ?? const <OrganizationSummary>[];
    final org = orgs.where((o) => o.id == orgId).firstOrNull;
    final loading = orgsAsync.isLoading && !orgsAsync.hasValue;

    final branches = ref.watch(branchesProvider).value ?? const <Branch>[];
    final sellers = ref.watch(managedSellersProvider).value ?? const <ManagedSeller>[];
    final overrides =
        ref.watch(organizationModuleOverridesProvider(orgId)).value ??
        const <ModulePermissionOverride>[];

    final branchCount = branches.where((b) => b.companyId == orgId).length;
    final sellerCount = sellers.where((s) => s.companyId == orgId).length;
    final customPermCount = countCustomizedPermissions(overrides);
    final padding = MediaQuery.sizeOf(context).width >= 768 ? 24.0 : 16.0;

    return SingleChildScrollView(
      padding: EdgeInsets.all(padding),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1024),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: AppSpace.s5,
            children: [
              // Regreso + encabezado de la empresa
              Wrap(
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: 12,
                runSpacing: 10,
                children: [
                  ShadButton.outline(
                    height: 34,
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    onPressed: () => context.go(RouterName.organizations),
                    leading: const Icon(LucideIcons.arrowLeft, size: 15),
                    child: const Text('Empresas'),
                  ),
                  if (loading)
                    const Skeleton(width: 180, height: 22)
                  else if (org != null)
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      spacing: 10,
                      children: [
                        Container(
                          width: 32,
                          height: 32,
                          decoration: BoxDecoration(
                            color: c.primarySubtle,
                            borderRadius: AppRadius.md,
                          ),
                          child: Icon(
                            LucideIcons.building2,
                            size: 16,
                            color: c.primarySubtleForeground,
                          ),
                        ),
                        Text(
                          org.name,
                          style: AppText.heading.copyWith(color: c.foreground),
                        ),
                      ],
                    ),
                ],
              ),
              if (orgsAsync.hasError)
                FormError(mapSupabaseErrorMessage(orgsAsync.error!)),
              if (!loading && org == null)
                SectionCard(
                  padding: EdgeInsets.zero,
                  child: EmptyStateView(
                    icon: LucideIcons.building2,
                    title: 'Empresa no encontrada',
                    text:
                        'No existe una empresa con ese identificador o no tienes permiso para verla.',
                    actions: [
                      ShadButton.outline(
                        onPressed: () => context.go(RouterName.organizations),
                        child: const Text('Volver a Empresas'),
                      ),
                    ],
                  ),
                )
              else ...[
                AppTabs<String>(
                  active: _activeTab,
                  onChanged: (next) {
                    context.go(
                      RouterName.organizationDetail(
                        orgId,
                        tab: next == 'branches' ? null : next,
                      ),
                    );
                  },
                  tabs: [
                    (value: 'branches', label: 'Sucursales', count: branchCount),
                    (value: 'sellers', label: 'Vendedores', count: sellerCount),
                    (
                      value: 'permissions',
                      label: 'Permisos por rol',
                      count: customPermCount > 0 ? customPermCount : null,
                    ),
                  ],
                ),
                if (_activeTab == 'branches')
                  OrganizationBranchesPanel(
                    organizationId: orgId,
                    organizationName: org?.name,
                  )
                else if (_activeTab == 'sellers')
                  SellersPanel(
                    organizationId: orgId,
                    organizationName: org?.name,
                  )
                else
                  RolePermissionsPanel(
                    organizationId: orgId,
                    organizationName: org?.name,
                  ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
