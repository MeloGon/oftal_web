import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:oftal_web/core/constants/constants.dart';
import 'package:oftal_web/core/data/datasources/remote/branches_remote_datasource.dart';
import 'package:oftal_web/core/enums/enums.dart';
import 'package:oftal_web/core/theme/primary_scale.dart';
import 'package:oftal_web/core/theme/theme.dart';
import 'package:oftal_web/shared/providers/providers.dart';
import 'package:oftal_web/shared/ui/ui.dart';
import 'package:shadcn_ui/shadcn_ui.dart';

/// Apariencia (= `appearance.page` de Angular): color primario, tema y densidad, con
/// muestras para ver el resultado al momento. Se guarda en este navegador.
class AppearanceView extends ConsumerWidget {
  const AppearanceView({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final prefs = ref.watch(themeControllerProvider);
    final n = ref.read(themeControllerProvider.notifier);
    final c = context.colors;
    final branches = ref.watch(branchesProvider).value ?? const <Branch>[];
    final isDev = AppEnviroment.url.contains('dqofpmpyxumkzlsqcjri');
    Text label(String t) => Text(t, style: AppText.label.copyWith(color: c.foreground));

    return SingleChildScrollView(
      padding: EdgeInsets.all(MediaQuery.sizeOf(context).width >= 768 ? 24 : 16),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 768),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: AppSpace.s6,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: 2,
                children: [
                  Text('Vista previa del sistema de diseño', style: AppText.heading.copyWith(color: c.foreground)),
                  Text('Cambia el color, el tema y la densidad, y revisa cómo queda.', style: AppText.bodySm.copyWith(color: c.mutedForeground)),
                  Text.rich(
                    TextSpan(children: [
                      const TextSpan(text: 'Supabase: '),
                      TextSpan(text: AppEnviroment.url, style: AppText.code),
                      TextSpan(text: ' · ${isDev ? 'desarrollo' : 'producción'}'),
                    ]),
                    style: AppText.caption.copyWith(color: c.mutedForeground),
                  ),
                ],
              ),
              SectionCard(
                title: 'Apariencia',
                padding: const EdgeInsets.all(AppSpace.s6),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: AppSpace.s5,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      spacing: 8,
                      children: [
                        label('Color primario'),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            for (final p in primaryPresets)
                              _Swatch(
                                color: hexToColor(p.hex),
                                name: p.name,
                                selected: prefs.primary.toLowerCase() == p.hex,
                                onTap: () => n.setPrimary(p.hex),
                              ),
                          ],
                        ),
                      ],
                    ),
                    Wrap(
                      spacing: AppSpace.s6,
                      runSpacing: AppSpace.s4,
                      children: [
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          spacing: 8,
                          children: [
                            label('Tema'),
                            Segmented<ThemeMode>(
                              options: const [(ThemeMode.light, 'Claro'), (ThemeMode.dark, 'Oscuro'), (ThemeMode.system, 'Sistema')],
                              value: prefs.mode,
                              onChanged: n.setMode,
                            ),
                          ],
                        ),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          spacing: 8,
                          children: [
                            label('Densidad'),
                            Segmented<Density>(
                              options: const [(Density.comfortable, 'Cómoda'), (Density.compact, 'Compacta')],
                              value: prefs.density,
                              onChanged: n.setDensity,
                            ),
                          ],
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              SectionCard(
                title: 'Muestras',
                padding: const EdgeInsets.all(AppSpace.s6),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: AppSpace.s4,
                  children: [
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        ShadButton(onPressed: () {}, child: const Text('Registrar venta')),
                        ShadButton.secondary(onPressed: () {}, child: const Text('Cancelar')),
                        const SizedBox(width: 196, child: ShadInput(placeholder: Text('Busca por nombre o DNI'))),
                      ],
                    ),
                    const Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        AppBadge('Pagado', tone: BadgeTone.success),
                        AppBadge('Con saldo', tone: BadgeTone.warning),
                        AppBadge('Pendiente', tone: BadgeTone.info),
                        AppBadge('Anulado', tone: BadgeTone.danger),
                        AppBadge('Seleccionado', tone: BadgeTone.primary),
                      ],
                    ),
                    Wrap(
                      spacing: 24,
                      runSpacing: 8,
                      crossAxisAlignment: WrapCrossAlignment.end,
                      children: [
                        Text('S/. 4,870.50', style: AppText.kpi.copyWith(color: c.foreground)),
                        Text('−S/. 124.00', style: AppText.body.copyWith(color: c.danger)),
                        for (final v in ['-1.25', '+0.50', '180°'])
                          Text(v, style: AppText.code.copyWith(fontSize: 14, fontWeight: FontWeight.w600, color: c.foreground)),
                      ],
                    ),
                    Container(
                      decoration: BoxDecoration(border: Border.all(color: c.border), borderRadius: AppRadius.md),
                      child: Column(
                        children: [
                          for (var i = 1; i <= 3; i++)
                            Container(
                              height: context.compact ? 36 : 44,
                              padding: const EdgeInsets.symmetric(horizontal: 16),
                              decoration: BoxDecoration(border: i < 3 ? Border(bottom: BorderSide(color: c.border)) : null),
                              child: Row(
                                children: [
                                  Expanded(child: Text('V-00085$i', style: AppText.code.copyWith(color: c.foreground))),
                                  Text('S/. 1,250.00', style: AppText.body.copyWith(color: c.foreground)),
                                ],
                              ),
                            ),
                        ],
                      ),
                    ),
                    _Info(label: 'Sucursales', children: [
                      for (final b in branches)
                        TextSpan(text: b.active ? b.name : '${b.name} (cerrada)', style: TextStyle(color: b.active ? c.foreground : c.mutedForeground)),
                    ]),
                    _Info(label: 'Métodos de pago', children: [
                      for (final m in PaymentMethodEnum.values) TextSpan(text: m.label, style: TextStyle(color: c.foreground)),
                    ]),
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

class _Info extends StatelessWidget {
  const _Info({required this.label, required this.children});
  final String label;
  final List<TextSpan> children;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final spans = <TextSpan>[];
    for (var i = 0; i < children.length; i++) {
      if (i > 0) spans.add(TextSpan(text: ' · ', style: TextStyle(color: c.mutedForeground)));
      spans.add(children[i]);
    }
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(width: 120, child: Text(label, style: AppText.bodySm.copyWith(color: c.mutedForeground))),
        Expanded(child: Text.rich(TextSpan(children: spans), style: AppText.bodySm)),
      ],
    );
  }
}

class _Swatch extends StatelessWidget {
  const _Swatch({required this.color, required this.name, required this.selected, required this.onTap});
  final Color color;
  final String name;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Tooltip(
      message: name,
      child: Semantics(
        button: true,
        selected: selected,
        label: name,
        child: MouseRegion(
          cursor: SystemMouseCursors.click,
          child: GestureDetector(
            onTap: onTap,
            child: Container(
              width: 32,
              height: 32,
              decoration: BoxDecoration(
                color: color,
                shape: BoxShape.circle,
                border: Border.all(color: selected ? c.foreground : Colors.transparent, width: 2),
              ),
              child: selected
                  ? Container(
                      margin: const EdgeInsets.all(1),
                      decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: c.card, width: 2)),
                    )
                  : null,
            ),
          ),
        ),
      ),
    );
  }
}
