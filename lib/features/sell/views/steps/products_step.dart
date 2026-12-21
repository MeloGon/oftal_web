import 'package:flutter/material.dart';
import 'package:oftal_web/shared/providers/providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:oftal_web/core/theme/theme.dart';
import 'package:oftal_web/features/sell/viewmodels/sell_provider.dart';
import 'package:oftal_web/features/sell/viewmodels/sell_state.dart';
import 'package:oftal_web/features/sell/views/steps/patient_step.dart';
import 'package:oftal_web/shared/extensions/extensions.dart';
import 'package:oftal_web/shared/ui/ui.dart';
import 'package:shadcn_ui/shadcn_ui.dart';

class ProductsStep extends ConsumerStatefulWidget {
  const ProductsStep({super.key});

  @override
  ConsumerState<ProductsStep> createState() => _ProductsStepState();
}

class _ProductsStepState extends ConsumerState<ProductsStep> {
  final _text = TextEditingController();

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  void _search() => ref.read(sellProvider.notifier).searchCatalog(_text.text.trim());

  @override
  Widget build(BuildContext context) {
    final st = ref.watch(sellProvider);
    final n = ref.read(sellProvider.notifier);
    final c = context.colors;
    final wide = MediaQuery.sizeOf(context).width >= 1024;
    final isMount = st.catalogOption == CatalogOption.mount;

    Widget stepperControl(int count, VoidCallback onMinus, VoidCallback? onPlus) => Container(
      padding: const EdgeInsets.all(2),
      decoration: BoxDecoration(
        color: c.primarySubtle,
        border: Border.all(color: c.primary),
        borderRadius: AppRadius.md,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        spacing: 4,
        children: [
          ShadIconButton.ghost(width: 28, height: 28, onPressed: onMinus, icon: Icon(LucideIcons.minus, size: 14, color: c.primarySubtleForeground)),
          SizedBox(
            width: 20,
            child: Text('$count', textAlign: TextAlign.center, style: AppText.label.copyWith(fontWeight: FontWeight.w600, color: c.primarySubtleForeground)),
          ),
          ShadIconButton.ghost(
            width: 28,
            height: 28,
            enabled: onPlus != null,
            onPressed: onPlus,
            icon: Icon(LucideIcons.plus, size: 14, color: onPlus == null ? c.primarySubtleForeground.withValues(alpha: 0.4) : c.primarySubtleForeground),
          ),
        ],
      ),
    );

    Widget addButton(VoidCallback onTap) => ShadButton.outline(
      height: 32,
      padding: const EdgeInsets.symmetric(horizontal: 12),
      onPressed: onTap,
      leading: const Icon(LucideIcons.plus, size: 14),
      child: const Text('Agregar'),
    );

    Widget twoLine(String title, String subtitle) => Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(title, style: AppText.body.copyWith(fontWeight: FontWeight.w500, color: c.foreground)),
        Text(subtitle, style: AppText.caption.copyWith(fontWeight: FontWeight.w400, color: c.mutedForeground)),
      ],
    );

    final Widget table;
    if (st.searchingCatalog) {
      table = Column(
        children: [
          for (var i = 0; i < 5; i++)
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              child: Row(children: [Skeleton(width: 224, height: 12), Spacer(), Skeleton(width: 64, height: 12), SizedBox(width: 24), Skeleton(width: 80, height: 28)]),
            ),
        ],
      );
    } else if (!st.catalogSearched) {
      table = EmptyStateView(
        icon: isMount ? LucideIcons.scanEye : LucideIcons.glasses,
        title: 'Busca un producto para empezar',
        text: isMount
            ? 'Escribe una marca o modelo, o presiona Buscar para ver todo el stock.'
            : 'Escribe una descripción, o presiona Buscar para ver todo el catálogo.',
      );
    } else if (isMount && st.mounts.isEmpty) {
      table = const EmptyStateView(icon: LucideIcons.scanEye, title: 'Sin armazones', text: 'No encontramos armazones con stock para este filtro.');
    } else if (!isMount && st.resins.isEmpty) {
      table = const EmptyStateView(icon: LucideIcons.glasses, title: 'Sin resinas', text: 'No encontramos resinas con este filtro.');
    } else {
      table = _FlatTable(
        columns: [AppColumn(isMount ? 'Armazón' : 'Resina', flex: 5), const AppColumn('Precio', flex: 2, alignEnd: true), const AppColumn('', width: 136, alignEnd: true)],
        rows: isMount
            ? [
                for (final m in st.mounts)
                  [
                    twoLine(
                      '${m.brand} ${m.model}'.trim(),
                      [m.color, if (m.description.isNotEmpty) m.description, 'stock ${n.remainingStock(m)}'].join(' · '),
                    ),
                    Text(m.price.toCurrency()),
                    n.mountCount(m) > 0
                        ? stepperControl(n.mountCount(m), () => n.decrementMount(m), n.remainingStock(m) <= 0 ? null : () => n.addMount(m))
                        : addButton(() => n.addMount(m)),
                  ],
              ]
            : [
                for (final r in st.resins)
                  [
                    twoLine(
                      (r.description ?? '').isNotEmpty ? r.description! : (r.text ?? '').isNotEmpty ? r.text! : 'Resina',
                      [r.design ?? '', if ((r.material ?? '').isNotEmpty) r.material!].join(' · '),
                    ),
                    Text((r.price ?? 0).toCurrency()),
                    n.resinCount(r) > 0
                        ? stepperControl(n.resinCount(r), () => n.decrementResin(r), () => n.addResin(r))
                        : addButton(() => n.addResin(r)),
                  ],
              ],
      );
    }

    final catalog = Container(
      decoration: BoxDecoration(color: c.card, border: Border.all(color: c.border), borderRadius: AppRadius.lg, boxShadow: AppShadows.sm),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(border: Border(bottom: BorderSide(color: c.border))),
            child: Wrap(
              spacing: 12,
              runSpacing: 12,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Segmented<CatalogOption>(
                  options: const [(CatalogOption.resin, 'Resina'), (CatalogOption.mount, 'Armazón')],
                  value: st.catalogOption,
                  onChanged: (o) {
                    _text.clear();
                    n.setCatalogOption(o);
                  },
                ),
                if (isMount)
                  ShadSelect<String>(
                    minWidth: 200,
                    initialValue: st.catalogBranch ?? '',
                    selectedOptionBuilder: (context, v) => Text(v.isEmpty ? 'Todas las sucursales' : v),
                    onChanged: (v) => n.setCatalogBranch(v == null || v.isEmpty ? null : v),
                    options: [
                      const ShadOption(value: '', child: Text('Todas las sucursales')),
                      for (final b in ref.watch(branchNamesProvider)) ShadOption(value: b, child: Text(b)),
                    ],
                  ),
                ConstrainedBox(
                  constraints: const BoxConstraints(minWidth: 220, maxWidth: 520),
                  child: SearchField(
                    controller: _text,
                    placeholder: isMount ? 'Buscar armazón por marca o modelo' : 'Buscar resina por descripción',
                    onSearch: _search,
                  ),
                ),
              ],
            ),
          ),
          if (st.catalogError != null) Padding(padding: const EdgeInsets.all(16), child: FormError(st.catalogError!)),
          table,
          if (st.catalogTotal > catalogPageSize)
            DecoratedBox(
              decoration: BoxDecoration(border: Border(top: BorderSide(color: c.border))),
              child: Paginator(page: st.catalogPage, pageSize: catalogPageSize, total: st.catalogTotal, onPage: n.setCatalogPage),
            ),
        ],
      ),
    );

    final missingMount = st.cart.isNotEmpty && !st.cart.any((l) => l.isMount);
    final cart = StepPanel(
      title: 'Productos elegidos',
      subtitle: '${st.cart.length} ${st.cart.length == 1 ? 'producto' : 'productos'}',
      child: st.cart.isEmpty
          ? Text('Agrega resinas o armazones desde el catálogo.', style: AppText.bodySm.copyWith(color: c.mutedForeground))
          : Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 12,
              children: [
                for (final l in st.cart)
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    spacing: 12,
                    children: [
                      Expanded(child: twoLine(l.label, l.isMount ? 'Armazón' : 'Resina')),
                      Text(l.price.toCurrency(), style: AppText.body.copyWith(color: c.foreground)),
                      ShadIconButton.ghost(
                        width: 24,
                        height: 24,
                        hoverBackgroundColor: c.dangerSubtle,
                        onPressed: () => n.removeLine(l.localId),
                        icon: Icon(LucideIcons.x, size: 13, color: c.mutedForeground),
                      ),
                    ],
                  ),
                if (missingMount)
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                    decoration: BoxDecoration(color: c.infoSubtle, borderRadius: AppRadius.md),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      spacing: 8,
                      children: [
                        Icon(LucideIcons.info, size: 16, color: c.infoSubtleForeground),
                        Expanded(child: Text('Falta el armazón. Si el paciente trae el suyo, continúa.', style: AppText.bodySm.copyWith(color: c.infoSubtleForeground))),
                      ],
                    ),
                  ),
                Container(
                  padding: const EdgeInsets.only(top: 12),
                  decoration: BoxDecoration(border: Border(top: BorderSide(color: c.border))),
                  child: Row(
                    children: [
                      Expanded(child: Text('Subtotal', style: AppText.body.copyWith(fontWeight: FontWeight.w600, color: c.foreground))),
                      Text(st.total.toCurrency(), style: AppText.total.copyWith(color: c.foreground)),
                    ],
                  ),
                ),
              ],
            ),
    );

    return wide
        ? Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 16,
            children: [Expanded(child: catalog), SizedBox(width: 360, child: cart)],
          )
        : Column(crossAxisAlignment: CrossAxisAlignment.stretch, spacing: 16, children: [catalog, cart]);
  }
}

/// Tabla sin tarjeta propia (va dentro del catálogo): encabezado gris y filas con borde.
class _FlatTable extends StatelessWidget {
  const _FlatTable({required this.columns, required this.rows});
  final List<AppColumn> columns;
  final List<List<Widget>> rows;

  Widget _cell(AppColumn col, Widget child) {
    final padded = Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Align(alignment: col.alignEnd ? Alignment.centerRight : Alignment.centerLeft, child: child),
    );
    return col.width != null ? SizedBox(width: col.width, child: padded) : Expanded(flex: col.flex, child: padded);
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          height: 36,
          color: c.muted,
          child: Row(children: [for (final col in columns) _cell(col, Text(col.label, style: AppText.caption.copyWith(color: c.mutedForeground)))]),
        ),
        for (final row in rows)
          Container(
            decoration: BoxDecoration(border: Border(top: BorderSide(color: c.border))),
            child: DefaultTextStyle.merge(
              style: AppText.body.copyWith(color: c.foreground),
              child: Row(children: [for (var i = 0; i < columns.length; i++) _cell(columns[i], row[i])]),
            ),
          ),
      ],
    );
  }
}
