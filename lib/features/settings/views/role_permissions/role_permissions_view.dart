import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:oftal_web/core/domain/module_permissions.dart';
import 'package:oftal_web/core/theme/theme.dart';
import 'package:oftal_web/features/settings/views/role_permissions/role_permissions_panel.dart';
import 'package:oftal_web/shared/providers/providers.dart';
import 'package:oftal_web/shared/ui/ui.dart';
import 'package:oftal_web/shared/utils/supabase_error_message.dart';
import 'package:shadcn_ui/shadcn_ui.dart';

/// Vista standalone `/dashboard/settings/role-permissions` (conservada por compatibilidad
/// junto al Hub de Empresas, exclusiva de `megadmin`).
class RolePermissionsView extends ConsumerStatefulWidget {
  const RolePermissionsView({super.key});

  @override
  ConsumerState<RolePermissionsView> createState() => _RolePermissionsViewState();
}

class _RolePermissionsViewState extends ConsumerState<RolePermissionsView> {
  String? _selectedOrgId;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final orgsAsync = ref.watch(organizationsListProvider);
    final orgs = orgsAsync.value ?? const <OrganizationSummary>[];
    final effectiveOrgId = _selectedOrgId ?? (orgs.isNotEmpty ? orgs.first.id : null);
    final selectedOrg = orgs.where((o) => o.id == effectiveOrgId).firstOrNull;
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
              if (orgsAsync.hasError)
                FormError(mapSupabaseErrorMessage(orgsAsync.error!)),
              SectionCard(
                padding: const EdgeInsets.all(AppSpace.s4),
                child: Wrap(
                  spacing: 16,
                  runSpacing: 12,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    SizedBox(
                      width: 280,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        spacing: 6,
                        children: [
                          Text('Empresa', style: AppText.label.copyWith(color: c.foreground)),
                          ShadSelect<String>(
                            key: ValueKey('org-select-$effectiveOrgId-${orgs.length}'),
                            initialValue: effectiveOrgId,
                            placeholder: const Text('Selecciona una empresa'),
                            selectedOptionBuilder: (context, id) => Text(
                              orgs.where((o) => o.id == id).firstOrNull?.name ?? id,
                            ),
                            onChanged: (v) => setState(() => _selectedOrgId = v),
                            options: [
                              for (final org in orgs)
                                ShadOption(value: org.id, child: Text(org.name)),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              RolePermissionsPanel(
                organizationId: effectiveOrgId,
                organizationName: selectedOrg?.name,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
