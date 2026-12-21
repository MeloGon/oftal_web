import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:oftal_web/core/data/providers/infrastructure_providers.dart';
import 'package:oftal_web/core/domain/module_permissions.dart';
import 'package:oftal_web/core/theme/theme.dart';
import 'package:oftal_web/shared/layouts/dashboard/dashboard_nav.dart';
import 'package:oftal_web/shared/providers/providers.dart';
import 'package:oftal_web/shared/ui/ui.dart';
import 'package:oftal_web/shared/utils/supabase_error_message.dart';
import 'package:shadcn_ui/shadcn_ui.dart';

const _sectionOrder = <String>['Menú', 'Inventario', 'Reportes', 'Administración'];

/// Matriz reutilizable de permisos por rol para una empresa
/// (usada en `RolePermissionsView` y en el tab `Permisos por rol` del Hub de Empresas).
class RolePermissionsPanel extends ConsumerStatefulWidget {
  const RolePermissionsPanel({
    super.key,
    required this.organizationId,
    this.organizationName,
    this.hideToolbar = false,
  });

  final String? organizationId;
  final String? organizationName;
  final bool hideToolbar;

  @override
  ConsumerState<RolePermissionsPanel> createState() => _RolePermissionsPanelState();
}

class _RolePermissionsPanelState extends ConsumerState<RolePermissionsPanel> {
  String? _savingKey;
  bool _resetting = false;

  Future<void> _toggle(String role, String moduleKey, bool enabled) async {
    final orgId = widget.organizationId;
    if (orgId == null || orgId.isEmpty) return;
    final key = '$role:$moduleKey';
    setState(() => _savingKey = key);
    try {
      await ref.read(modulePermissionsRemoteDataSourceProvider).setPermission(
            organizationId: orgId,
            role: role,
            module: moduleKey,
            enabled: enabled,
          );
      ref.invalidate(organizationModuleOverridesProvider(orgId));
      ref.invalidate(allModuleOverridesProvider);
      ref.invalidate(currentModuleOverridesProvider);
    } catch (e) {
      if (mounted) {
        showToast(
          context,
          tone: ToastTone.danger,
          title: 'No se pudo actualizar el permiso',
          text: mapSupabaseErrorMessage(e),
        );
      }
    } finally {
      if (mounted) setState(() => _savingKey = null);
    }
  }

  Future<void> _confirmReset() async {
    final orgId = widget.organizationId;
    if (orgId == null || orgId.isEmpty) return;
    final ok = await confirmDialog(
      context,
      title: '¿Restablecer permisos por defecto?',
      text:
          'Se eliminarán todas las personalizaciones de módulos para ${widget.organizationName ?? 'esta empresa'} y cada rol volverá a sus accesos predeterminados.',
      confirmLabel: 'Restablecer',
    );
    if (!ok || !mounted) return;
    setState(() => _resetting = true);
    try {
      await ref
          .read(modulePermissionsRemoteDataSourceProvider)
          .resetOrganization(orgId);
      ref.invalidate(organizationModuleOverridesProvider(orgId));
      ref.invalidate(allModuleOverridesProvider);
      ref.invalidate(currentModuleOverridesProvider);
      if (mounted) {
        showToast(
          context,
          tone: ToastTone.success,
          title: 'Permisos restablecidos a los valores por defecto',
        );
      }
    } catch (e) {
      if (mounted) {
        showToast(
          context,
          tone: ToastTone.danger,
          title: 'No se pudieron restablecer los permisos',
          text: mapSupabaseErrorMessage(e),
        );
      }
    } finally {
      if (mounted) setState(() => _resetting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final orgId = widget.organizationId;
    final async = orgId == null || orgId.isEmpty
        ? null
        : ref.watch(organizationModuleOverridesProvider(orgId));
    final overrides = async?.value ?? const <ModulePermissionOverride>[];
    final matrix = buildRoleModuleMatrix(overrides);
    final customizedCount = countCustomizedPermissions(overrides);
    final loading = async != null && async.isLoading && !async.hasValue;

    final enabledCountByRole = <String, int>{
      for (final role in configurableRoles)
        role: appModules.where((m) => matrix[role]![m] == true).length,
    };

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpace.s4,
      children: [
        if (!widget.hideToolbar)
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 12,
            runSpacing: 12,
            children: [
              if (orgId != null && orgId.isNotEmpty && !loading)
                AppBadge(
                  customizedCount > 0
                      ? '$customizedCount ${customizedCount == 1 ? 'personalizado' : 'personalizados'}'
                      : 'Valores por defecto',
                  tone: customizedCount > 0 ? BadgeTone.info : BadgeTone.neutral,
                )
              else
                const SizedBox.shrink(),
              ShadButton.outline(
                enabled:
                    orgId != null &&
                    orgId.isNotEmpty &&
                    !loading &&
                    customizedCount > 0 &&
                    !_resetting,
                onPressed: _confirmReset,
                leading: const Icon(LucideIcons.rotateCcw, size: 15),
                child: Text(_resetting ? 'Restableciendo…' : 'Restablecer por defecto'),
              ),
            ],
          ),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(
            color: c.muted.withValues(alpha: 0.45),
            border: Border.all(color: c.border),
            borderRadius: AppRadius.lg,
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 10,
            children: [
              Icon(LucideIcons.info, size: 16, color: c.primary),
              Expanded(
                child: Text(
                  'Los cambios se guardan al instante para esta empresa y se aplican tanto en el menú como en las validaciones del servidor. Megadmin conserva siempre acceso completo a todos los módulos (incluyendo Empresas y Usuarios).',
                  style: AppText.caption.copyWith(color: c.mutedForeground, height: 1.45),
                ),
              ),
            ],
          ),
        ),
        if (async != null && async.hasError)
          FormError(mapSupabaseErrorMessage(async.error!)),
        if (orgId == null || orgId.isEmpty)
          const SectionCard(
            padding: EdgeInsets.zero,
            child: EmptyStateView(
              icon: LucideIcons.shieldCheck,
              title: 'Sin empresa seleccionada',
              text: 'Crea o selecciona una empresa para administrar los permisos de sus roles.',
            ),
          )
        else if (loading)
          _MatrixSkeleton(borderColor: c.border, cardColor: c.card)
        else
          _PermissionMatrixTable(
            matrix: matrix,
            enabledCountByRole: enabledCountByRole,
            savingKey: _savingKey,
            resetting: _resetting,
            onToggle: _toggle,
          ),
      ],
    );
  }
}

class _PermissionMatrixTable extends StatelessWidget {
  const _PermissionMatrixTable({
    required this.matrix,
    required this.enabledCountByRole,
    required this.savingKey,
    required this.resetting,
    required this.onToggle,
  });

  final Map<String, Map<String, bool>> matrix;
  final Map<String, int> enabledCountByRole;
  final String? savingKey;
  final bool resetting;
  final void Function(String role, String moduleKey, bool enabled) onToggle;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: c.card,
        border: Border.all(color: c.border),
        borderRadius: AppRadius.lg,
        boxShadow: AppShadows.sm,
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final tableWidth = constraints.maxWidth < 680 ? 680.0 : constraints.maxWidth;
          return SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: SizedBox(
              width: tableWidth,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Cabecera
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                    decoration: BoxDecoration(
                      border: Border(bottom: BorderSide(color: c.border)),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          flex: 4,
                          child: Text(
                            'Módulo',
                            style: AppText.label.copyWith(color: c.foreground),
                          ),
                        ),
                        for (final role in configurableRoles)
                          SizedBox(
                            width: 112,
                            child: Column(
                              children: [
                                Text(
                                  roleLabels[role] ?? role,
                                  style: AppText.label.copyWith(color: c.foreground),
                                ),
                                Text(
                                  '${enabledCountByRole[role]}/${appModules.length}',
                                  style: AppText.caption.copyWith(color: c.mutedForeground),
                                ),
                              ],
                            ),
                          ),
                      ],
                    ),
                  ),
                  // Grupos por sección
                  for (final section in _sectionOrder) ...[
                    Builder(
                      builder: (context) {
                        final items = appModuleCatalog
                            .where((m) => m.section == section)
                            .toList();
                        if (items.isEmpty) return const SizedBox.shrink();
                        return Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
                              decoration: BoxDecoration(
                                color: c.muted.withValues(alpha: 0.45),
                                border: Border(bottom: BorderSide(color: c.border)),
                              ),
                              child: Text(
                                section.toUpperCase(),
                                style: AppText.overline.copyWith(color: c.mutedForeground),
                              ),
                            ),
                            for (final mod in items)
                              _ModuleRow(
                                mod: mod,
                                matrix: matrix,
                                savingKey: savingKey,
                                resetting: resetting,
                                onToggle: onToggle,
                              ),
                          ],
                        );
                      },
                    ),
                  ],
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

class _ModuleRow extends StatelessWidget {
  const _ModuleRow({
    required this.mod,
    required this.matrix,
    required this.savingKey,
    required this.resetting,
    required this.onToggle,
  });

  final AppModuleMeta mod;
  final Map<String, Map<String, bool>> matrix;
  final String? savingKey;
  final bool resetting;
  final void Function(String role, String moduleKey, bool enabled) onToggle;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final hasRowCustomization = configurableRoles.any(
      (role) => matrix[role]![mod.key] != getDefaultModuleAccess(role, mod.key),
    );

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: c.border)),
      ),
      child: Row(
        children: [
          Expanded(
            flex: 4,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 3,
              children: [
                Wrap(
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: 8,
                  children: [
                    Text(
                      mod.label,
                      style: AppText.body.copyWith(
                        fontWeight: FontWeight.w500,
                        color: c.foreground,
                      ),
                    ),
                    if (hasRowCustomization)
                      const AppBadge('Modificado', tone: BadgeTone.info),
                  ],
                ),
                Text(
                  mod.description,
                  style: AppText.caption.copyWith(color: c.mutedForeground),
                ),
              ],
            ),
          ),
          for (final role in configurableRoles)
            SizedBox(
              width: 112,
              child: Builder(
                builder: (context) {
                  final checked = matrix[role]![mod.key] ?? false;
                  final isModified =
                      checked != getDefaultModuleAccess(role, mod.key);
                  final cellKey = '$role:${mod.key}';
                  final busy = savingKey == cellKey || resetting;
                  return Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    spacing: 6,
                    children: [
                      ShadSwitch(
                        value: checked,
                        enabled: !busy,
                        onChanged: (next) => onToggle(role, mod.key, next),
                      ),
                      Tooltip(
                        message: isModified
                            ? 'Modificado respecto al valor por defecto'
                            : '',
                        child: Container(
                          width: 6,
                          height: 6,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: isModified ? c.primary : Colors.transparent,
                          ),
                        ),
                      ),
                    ],
                  );
                },
              ),
            ),
        ],
      ),
    );
  }
}

class _MatrixSkeleton extends StatelessWidget {
  const _MatrixSkeleton({required this.borderColor, required this.cardColor});
  final Color borderColor;
  final Color cardColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: cardColor,
        border: Border.all(color: borderColor),
        borderRadius: AppRadius.lg,
      ),
      child: Column(
        children: [
          for (var i = 0; i < 6; i++)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
              decoration: BoxDecoration(
                border: i == 5 ? null : Border(bottom: BorderSide(color: borderColor)),
              ),
              child: const Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      spacing: 6,
                      children: [
                        Skeleton(width: 160, height: 14),
                        Skeleton(width: 240, height: 11),
                      ],
                    ),
                  ),
                  Skeleton(width: 36, height: 20),
                  SizedBox(width: 32),
                  Skeleton(width: 36, height: 20),
                  SizedBox(width: 32),
                  Skeleton(width: 36, height: 20),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
