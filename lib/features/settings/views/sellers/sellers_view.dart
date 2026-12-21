import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:oftal_web/core/domain/module_permissions.dart';
import 'package:oftal_web/core/theme/theme.dart';
import 'package:oftal_web/features/settings/views/sellers/sellers_panel.dart';
import 'package:oftal_web/shared/layouts/dashboard/dashboard_nav.dart';
import 'package:oftal_web/shared/providers/providers.dart';
import 'package:shadcn_ui/shadcn_ui.dart';

/// Vista standalone `/dashboard/settings/sellers` (Administración → Vendedores).
/// - `admin`/`supervisor`: ve directamente los vendedores de su empresa.
/// - `megadmin`: puede seleccionar la empresa o entrar desde el Hub de Empresas.
class SellersView extends ConsumerStatefulWidget {
  const SellersView({super.key});

  @override
  ConsumerState<SellersView> createState() => _SellersViewState();
}

class _SellersViewState extends ConsumerState<SellersView> {
  String? _selectedOrgId;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final profile = ref.watch(authProvider.select((s) => s.profile));
    final isMegadmin = hasRole(profile?.role, 'megadmin');
    final orgs = isMegadmin
        ? (ref.watch(organizationsListProvider).value ?? const <OrganizationSummary>[])
        : const <OrganizationSummary>[];

    final effectiveOrgId = isMegadmin
        ? (_selectedOrgId ?? (orgs.isNotEmpty ? orgs.first.id : null))
        : profile?.organizationId;
    final selectedOrgName = isMegadmin
        ? orgs.where((o) => o.id == effectiveOrgId).firstOrNull?.name
        : null;
    final padding = MediaQuery.sizeOf(context).width >= 768 ? 24.0 : 16.0;

    return SingleChildScrollView(
      padding: EdgeInsets.all(padding),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 960),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: AppSpace.s4,
            children: [
              if (isMegadmin && orgs.isNotEmpty)
                Align(
                  alignment: Alignment.centerLeft,
                  child: SizedBox(
                    width: 280,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      spacing: 6,
                      children: [
                        Text('Empresa', style: AppText.label.copyWith(color: c.foreground)),
                        ShadSelect<String>(
                          key: ValueKey('sellers-org-$effectiveOrgId-${orgs.length}'),
                          initialValue: effectiveOrgId,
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
                ),
              SellersPanel(
                organizationId: effectiveOrgId,
                organizationName: selectedOrgName,
                showCompanyBadge: isMegadmin,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
