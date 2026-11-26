import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:oftal_web/core/theme/theme.dart';
import 'package:oftal_web/features/settings/viewmodels/app_features_provider.dart';
import 'package:oftal_web/shared/providers/providers.dart';
import 'package:oftal_web/shared/ui/ui.dart';
import 'package:shadcn_ui/shadcn_ui.dart';

/// Funcionalidades (= `app-features.page` de Angular).
class FeaturesView extends ConsumerWidget {
  const FeaturesView({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final st = ref.watch(appFeaturesProvider);
    final n = ref.read(appFeaturesProvider.notifier);
    final c = context.colors;
    final ownBranch = ref.watch(authProvider).profile?.branchName ?? '';
    final branches = n.isAdmin ? ref.watch(openBranchNamesProvider) : [if (ownBranch.isNotEmpty) ownBranch];

    Future<void> run(Future<String?> f) async {
      final error = await f;
      if (error != null && context.mounted) showToast(context, tone: ToastTone.danger, title: 'No se pudo guardar', text: error);
    }

    Widget card(List<Widget> rows) => Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(color: c.card, border: Border.all(color: c.border), borderRadius: AppRadius.lg, boxShadow: AppShadows.sm),
      child: Column(
        children: [
          for (final (i, r) in rows.indexed)
            Container(
              padding: const EdgeInsets.all(AppSpace.s6),
              decoration: BoxDecoration(border: i == rows.length - 1 ? null : Border(bottom: BorderSide(color: c.border))),
              child: r,
            ),
        ],
      ),
    );

    Widget toggleRow(Widget label, bool value, bool busy, ValueChanged<bool> onChanged) => Row(
      spacing: 16,
      children: [
        Expanded(child: DefaultTextStyle.merge(style: AppText.body.copyWith(color: c.foreground), child: label)),
        ShadSwitch(value: value, enabled: !busy, onChanged: onChanged),
      ],
    );

    Widget skeletons() => card([for (var i = 0; i < 2; i++) const Row(children: [Skeleton(width: 256, height: 16), Spacer(), Skeleton(width: 36, height: 20)])]);

    Widget section(String title, String? text, List<Widget> children) => Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 12,
      children: [
        Text(title, style: AppText.subheading.copyWith(color: c.foreground)),
        if (text != null) Text(text, style: AppText.bodySm.copyWith(color: c.mutedForeground)),
        ...children,
      ],
    );

    Text withBranch(String main, String branch) => Text.rich(
      TextSpan(children: [
        TextSpan(text: main),
        TextSpan(text: ' · $branch', style: AppText.bodySm.copyWith(color: c.mutedForeground)),
      ]),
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
              if (n.isAdmin)
                section('Funciones generales', null, [
                  if (st.featuresError != null) FormError(st.featuresError!),
                  if (!st.featuresLoaded)
                    skeletons()
                  else if (st.features.isEmpty)
                    const SectionCard(padding: EdgeInsets.zero, child: EmptyStateView(icon: LucideIcons.slidersHorizontal, title: 'Sin funciones', text: 'Todavía no hay interruptores configurados.'))
                  else
                    card([
                      for (final f in st.features)
                        toggleRow(Text(f.description.isEmpty ? f.key : f.description), f.value, st.saving == 'f:${f.key}', (v) => run(n.toggleFeature(f.key, v))),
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
              section('Permisos de vendedores', 'Quién puede cambiar la fecha de una venta en Historial de ventas.', [
                if (st.vendorsError != null) FormError(st.vendorsError!),
                if (!st.vendorsLoaded)
                  skeletons()
                else if (st.vendors.isEmpty)
                  const SectionCard(padding: EdgeInsets.zero, child: EmptyStateView(icon: LucideIcons.users, title: 'Sin vendedores', text: 'No hay vendedores a tu cargo todavía.'))
                else
                  card([
                    for (final v in st.vendors)
                      toggleRow(withBranch(v.name, v.branch), v.canChangeDate, st.saving == 'v:${v.id}', (val) => run(n.toggleVendor(v.id, val))),
                  ]),
              ]),
            ],
          ),
        ),
      ),
    );
  }
}
