import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:oftal_web/core/data/providers/infrastructure_providers.dart';
import 'package:oftal_web/core/theme/theme.dart';
import 'package:oftal_web/features/settings/viewmodels/app_features_provider.dart';
import 'package:oftal_web/shared/layouts/dashboard/dashboard_nav.dart';
import 'package:oftal_web/shared/providers/providers.dart';
import 'package:oftal_web/shared/ui/ui.dart';
import 'package:oftal_web/shared/utils/supabase_error_message.dart';
import 'package:shadcn_ui/shadcn_ui.dart';

/// Funcionalidades:
/// - Protección con contraseña por cuenta (roles no-`megadmin`, F-006).
/// - Funciones generales (`app_config`, `admin+`).
/// - Descuentos por sucursal (`sucursal_config`).
/// - Permisos de vendedores (`list_team_vendors`).
class FeaturesView extends ConsumerStatefulWidget {
  const FeaturesView({super.key});

  @override
  ConsumerState<FeaturesView> createState() => _FeaturesViewState();
}

class _FeaturesViewState extends ConsumerState<FeaturesView> {
  String? _savingLockKey;

  Future<void> _toggleSecurityLock({
    required String key,
    required bool nextSettings,
    required bool nextDashboard,
    required String successTitle,
  }) async {
    setState(() => _savingLockKey = key);
    try {
      await ref.read(settingsRemoteDataSourceProvider).setMySecurityLock(
            protectSettings: nextSettings,
            protectDashboard: nextDashboard,
          );
      if (nextSettings || nextDashboard) {
        // Igual que `oftal_react`: al activar un bloqueo dentro de Funcionalidades
        // dejamos la sesión desbloqueada hasta salir de la zona protegida o 5 min de inactividad.
        ref.read(securityLockProvider.notifier).unlock();
      }
      await ref.read(authProvider.notifier).updateSecurityLocks(
            protectSettings: nextSettings,
            protectDashboard: nextDashboard,
          );
      if (!nextSettings && !nextDashboard) {
        ref.read(securityLockProvider.notifier).lock();
      }
      if (mounted) {
        showToast(context, tone: ToastTone.success, title: successTitle);
      }
    } catch (e) {
      if (mounted) {
        showToast(
          context,
          tone: ToastTone.danger,
          title: 'No se pudo guardar',
          text: mapSupabaseErrorMessage(e),
        );
      }
    } finally {
      if (mounted) setState(() => _savingLockKey = null);
    }
  }

  @override
  Widget build(BuildContext context) {
    final st = ref.watch(appFeaturesProvider);
    final n = ref.read(appFeaturesProvider.notifier);
    final c = context.colors;
    final profile = ref.watch(authProvider.select((s) => s.profile));
    final isMegadmin = hasRole(profile?.role, 'megadmin');
    final ownBranch = profile?.branchName ?? '';
    final branches = n.isAdmin
        ? ref.watch(openBranchNamesProvider)
        : [if (ownBranch.isNotEmpty) ownBranch];

    final protectSettings = profile?.protectSettings ?? false;
    final protectDashboard = profile?.protectDashboard ?? false;

    Future<void> run(Future<String?> f) async {
      final error = await f;
      if (error != null && context.mounted) {
        showToast(context, tone: ToastTone.danger, title: 'No se pudo guardar', text: error);
      }
    }

    Widget card(List<Widget> rows) => Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: c.card,
        border: Border.all(color: c.border),
        borderRadius: AppRadius.lg,
        boxShadow: AppShadows.sm,
      ),
      child: Column(
        children: [
          for (final (i, r) in rows.indexed)
            Container(
              padding: const EdgeInsets.all(AppSpace.s5),
              decoration: BoxDecoration(
                border: i == rows.length - 1 ? null : Border(bottom: BorderSide(color: c.border)),
              ),
              child: r,
            ),
        ],
      ),
    );

    Widget toggleRow(Widget label, bool value, bool busy, ValueChanged<bool> onChanged) => Row(
      spacing: 16,
      children: [
        Expanded(
          child: DefaultTextStyle.merge(
            style: AppText.body.copyWith(color: c.foreground),
            child: label,
          ),
        ),
        ShadSwitch(value: value, enabled: !busy, onChanged: onChanged),
      ],
    );

    Widget skeletons() => card([
      for (var i = 0; i < 2; i++)
        const Row(
          children: [Skeleton(width: 256, height: 16), Spacer(), Skeleton(width: 36, height: 20)],
        ),
    ]);

    Widget section(String title, String? text, List<Widget> children, {IconData? icon}) => Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 12,
      children: [
        Row(
          spacing: 8,
          children: [
            if (icon != null) Icon(icon, size: 17, color: c.primary),
            Expanded(
              child: Text(title, style: AppText.subheading.copyWith(color: c.foreground)),
            ),
          ],
        ),
        if (text != null) Text(text, style: AppText.bodySm.copyWith(color: c.mutedForeground)),
        ...children,
      ],
    );

    Text withBranch(String main, String branch) => Text.rich(
      TextSpan(
        children: [
          TextSpan(text: main),
          TextSpan(text: ' · $branch', style: AppText.bodySm.copyWith(color: c.mutedForeground)),
        ],
      ),
    );

    return SingleChildScrollView(
      padding: EdgeInsets.all(MediaQuery.sizeOf(context).width >= 768 ? 24 : 16),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 720),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 24,
            children: [
              // 0. Protección con contraseña (por cuenta de usuario, roles no-megadmin)
              if (!isMegadmin)
                section(
                  'Protección con contraseña',
                  'Protege tu sesión cuando prestas tu computadora en mostrador. Usa tu misma contraseña de inicio de sesión y se vuelve a bloquear al entrar a una pantalla operativa, tras 5 minutos sin actividad o al recargar la página.',
                  [
                    card([
                      toggleRow(
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          spacing: 2,
                          children: [
                            Text(
                              'Proteger Configuración con mi contraseña',
                              style: AppText.body.copyWith(
                                fontWeight: FontWeight.w500,
                                color: c.foreground,
                              ),
                            ),
                            Text(
                              'Pide contraseña al entrar a Inventario, Reportes y Administración.',
                              style: AppText.caption.copyWith(color: c.mutedForeground),
                            ),
                          ],
                        ),
                        protectSettings,
                        _savingLockKey == 'lock:settings',
                        (checked) => _toggleSecurityLock(
                          key: 'lock:settings',
                          nextSettings: checked,
                          nextDashboard: protectDashboard,
                          successTitle: checked
                              ? 'Protección de Configuración activada'
                              : 'Protección de Configuración desactivada',
                        ),
                      ),
                      toggleRow(
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          spacing: 2,
                          children: [
                            Text(
                              'Proteger cifras del Dashboard (Modo mostrador)',
                              style: AppText.body.copyWith(
                                fontWeight: FontWeight.w500,
                                color: c.foreground,
                              ),
                            ),
                            Text(
                              'Oculta los montos de ventas, gráficas y rankings hasta ingresar tu contraseña, mostrando accesos rápidos de mostrador.',
                              style: AppText.caption.copyWith(color: c.mutedForeground),
                            ),
                          ],
                        ),
                        protectDashboard,
                        _savingLockKey == 'lock:dashboard',
                        (checked) => _toggleSecurityLock(
                          key: 'lock:dashboard',
                          nextSettings: protectSettings,
                          nextDashboard: checked,
                          successTitle: checked
                              ? 'Modo mostrador activado para el Dashboard'
                              : 'Modo mostrador desactivado para el Dashboard',
                        ),
                      ),
                    ]),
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
                              'Esta preferencia aplica solo a tu cuenta. Si activas cualquiera de las dos opciones, Funcionalidades también pedirá tu contraseña para evitar que alguien la desactive. En equipos compartidos, evita guardar tu contraseña en el navegador.',
                              style: AppText.caption.copyWith(
                                color: c.mutedForeground,
                                height: 1.45,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                  icon: LucideIcons.lock,
                ),
              if (n.isAdmin)
                section('Funciones generales', null, [
                  if (st.featuresError != null) FormError(st.featuresError!),
                  if (!st.featuresLoaded)
                    skeletons()
                  else if (st.features.isEmpty)
                    const SectionCard(
                      padding: EdgeInsets.zero,
                      child: EmptyStateView(
                        icon: LucideIcons.slidersHorizontal,
                        title: 'Sin funciones',
                        text: 'Todavía no hay interruptores configurados.',
                      ),
                    )
                  else
                    card([
                      for (final f in st.features)
                        toggleRow(
                          Text(f.description.isEmpty ? f.key : f.description),
                          f.value,
                          st.saving == 'f:${f.key}',
                          (v) => run(n.toggleFeature(f.key, v)),
                        ),
                    ]),
                ]),
              section(
                'Descuentos',
                'Si está activado, un vendedor necesita el correo y la contraseña de un supervisor para dar un descuento. Si está apagado, el vendedor descuenta directo.',
                [
                  if (st.branchesError != null) FormError(st.branchesError!),
                  if (!st.branchesLoaded)
                    skeletons()
                  else
                    card([
                      for (final b in branches)
                        toggleRow(
                          withBranch('Pedir autorización de supervisor para descuentos', b),
                          st.authBranches.contains(b),
                          st.saving == 'b:$b',
                          (v) => run(n.toggleBranch(b, v)),
                        ),
                    ]),
                ],
              ),
              section(
                'Permisos de vendedores',
                'Quién puede cambiar la fecha de una venta en Historial de ventas.',
                [
                  if (st.vendorsError != null) FormError(st.vendorsError!),
                  if (!st.vendorsLoaded)
                    skeletons()
                  else if (st.vendors.isEmpty)
                    const SectionCard(
                      padding: EdgeInsets.zero,
                      child: EmptyStateView(
                        icon: LucideIcons.users,
                        title: 'Sin vendedores',
                        text: 'No hay vendedores a tu cargo todavía.',
                      ),
                    )
                  else
                    card([
                      for (final v in st.vendors)
                        toggleRow(
                          withBranch(v.name, v.branch),
                          v.canChangeDate,
                          st.saving == 'v:${v.id}',
                          (val) => run(n.toggleVendor(v.id, val)),
                        ),
                    ]),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
