import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:oftal_web/core/theme/theme.dart';
import 'package:oftal_web/features/settings/viewmodels/resins/resins_provider.dart';
import 'package:oftal_web/features/settings/views/inventory/inventory_widgets.dart';
import 'package:oftal_web/shared/extensions/extensions.dart';
import 'package:oftal_web/shared/models/shared_models.dart';
import 'package:oftal_web/shared/ui/ui.dart';
import 'package:shadcn_ui/shadcn_ui.dart';

/// Inventario de resinas (= `resins.page` de Angular).
class ResinsView extends ConsumerStatefulWidget {
  const ResinsView({super.key});

  @override
  ConsumerState<ResinsView> createState() => _ResinsViewState();
}

class _ResinsViewState extends ConsumerState<ResinsView> {
  final _text = TextEditingController();
  Resins get _n => ref.read(resinsProvider.notifier);

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  Future<void> _form([ResinModel? r]) async {
    final ok = await showAppDialog<bool>(context, (_) => _ResinForm(resin: r));
    if (ok == true && mounted) showToast(context, tone: ToastTone.success, title: r == null ? 'Resina creada' : 'Resina actualizada');
  }

  Future<void> _delete(ResinModel r) async {
    final ok = await confirmDialog(
      context,
      title: '¿Eliminar esta resina?',
      text: '"${r.description ?? ''}": si nunca se vendió se elimina; si ya se vendió se archiva y deja de aparecer.',
      confirmLabel: 'Eliminar resina',
    );
    if (!ok || !mounted) return;
    final res = await _n.remove(r);
    if (!mounted) return;
    if (res.error != null) {
      showToast(context, tone: ToastTone.danger, title: 'No se pudo eliminar', text: res.error);
    } else if (res.outcome == 'archived') {
      showToast(context, tone: ToastTone.success, title: 'Resina archivada', text: 'Ya se vendió, así que se oculta en vez de borrarse.');
    } else {
      showToast(context, tone: ToastTone.success, title: 'Resina eliminada');
    }
  }

  @override
  Widget build(BuildContext context) {
    final st = ref.watch(resinsProvider);
    final c = context.colors;
    String join(String? a, String? b) => [a ?? '', b ?? ''].where((x) => x.isNotEmpty).join(' / ');
    final muted = TextStyle(color: c.mutedForeground);
    return InventoryPage(
      newLabel: 'Nueva resina',
      onNew: _form,
      kpis: [
        StatCard(label: 'Registros', value: '${st.counts.all}', icon: LucideIcons.glasses),
        StatCard(label: 'Stock bajo', value: '${st.counts.low}', icon: LucideIcons.triangleAlert, tone: StatTone.warning),
        StatCard(label: 'Agotadas', value: '${st.counts.out}', icon: LucideIcons.triangleAlert, tone: StatTone.danger),
      ],
      filters: InventoryFilters(
        controller: _text,
        placeholder: 'Descripción, diseño, material…',
        onSearch: () => _n.search(_text.text),
        stock: st.stock,
        counts: st.counts,
        onStock: _n.setStock,
        allLabel: 'Todas',
        outLabel: 'Agotadas',
      ),
      body: st.error != null
          ? FormError(st.error!)
          : st.loaded && st.items.isEmpty
          ? SectionCard(
              padding: EdgeInsets.zero,
              child: EmptyStateView(
                icon: LucideIcons.glasses,
                title: 'Sin resinas',
                text: 'No encontramos resinas con este filtro.',
                actions: [ShadButton(height: 32, onPressed: _form, leading: const Icon(LucideIcons.plus, size: 14), child: const Text('Nueva resina'))],
              ),
            )
          : AppTable(
              busy: st.loading && st.loaded,
              columns: const [
                AppColumn('Descripción', flex: 5),
                AppColumn('Diseño / Línea', flex: 3),
                AppColumn('Material / Tecnología', flex: 3),
                AppColumn('Cantidad', flex: 1, alignEnd: true),
                AppColumn('Precio', flex: 2, alignEnd: true),
                AppColumn('Precio interno', flex: 2, alignEnd: true),
                AppColumn('', width: 96, alignEnd: true),
              ],
              rows: !st.loaded
                  ? [for (var i = 0; i < 8; i++) const [Skeleton(width: 176, height: 12), Skeleton(width: 112, height: 12), Skeleton(width: 112, height: 12), Skeleton(width: 48, height: 12), Skeleton(width: 64, height: 12), Skeleton(width: 64, height: 12), SizedBox.shrink()]]
                  : [
                      for (final r in st.items)
                        [
                          Text(r.description ?? '', overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w500)),
                          Text(join(r.design, r.line), overflow: TextOverflow.ellipsis, style: muted),
                          Text(join(r.material, r.technology), overflow: TextOverflow.ellipsis, style: muted),
                          stockText(context, r.quantity ?? 0),
                          Text((r.price ?? 0).toCurrency()),
                          Text((r.priceInternal ?? 0).toCurrency(), style: muted),
                          rowEditDelete(context, onEdit: () => _form(r), onDelete: () => _delete(r)),
                        ],
                    ],
              footer: st.loaded ? Paginator(page: st.page, pageSize: st.pageSize, total: st.total, onPage: _n.goToPage, onPageSize: _n.changePageSize) : null,
            ),
    );
  }
}

class _ResinForm extends ConsumerStatefulWidget {
  const _ResinForm({this.resin});
  final ResinModel? resin;

  @override
  ConsumerState<_ResinForm> createState() => _ResinFormState();
}

class _ResinFormState extends ConsumerState<_ResinForm> {
  final _form = GlobalKey<ShadFormState>();
  late final r = widget.resin;
  late final _description = TextEditingController(text: r?.description ?? '');
  late final _design = TextEditingController(text: r?.design ?? '');
  late final _line = TextEditingController(text: r?.line ?? '');
  late final _material = TextEditingController(text: r?.material ?? '');
  late final _technology = TextEditingController(text: r?.technology ?? '');
  late final _price = TextEditingController(text: r == null ? '' : (r!.price ?? 0).toStringAsFixed(2));
  late final _priceInternal = TextEditingController(text: r == null ? '' : (r!.priceInternal ?? 0).toStringAsFixed(2));
  late final _quantity = TextEditingController(text: r == null ? '' : '${r!.quantity ?? 0}');
  bool _saving = false;
  String? _error;

  @override
  void dispose() {
    for (final c in [_description, _design, _line, _material, _technology, _price, _priceInternal, _quantity]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _submit() async {
    if (!(_form.currentState?.validate() ?? false)) return;
    setState(() {
      _saving = true;
      _error = null;
    });
    final parts = [_description, _design, _line, _material, _technology].map((c) => c.text.trim()).where((t) => t.isNotEmpty);
    final error = await ref.read(resinsProvider.notifier).save(
      ResinModel(
        id: r?.id ?? 0,
        description: _description.text.trim(),
        design: _design.text.trim(),
        line: _line.text.trim(),
        material: _material.text.trim(),
        technology: _technology.text.trim(),
        // Texto con el que se busca en Vender (igual que Flutter lo armaba).
        text: parts.join(' '),
        quantity: int.tryParse(_quantity.text) ?? 0,
        price: double.tryParse(_price.text) ?? 0,
        priceInternal: double.tryParse(_priceInternal.text) ?? 0,
      ),
    );
    if (!mounted) return;
    error == null
        ? Navigator.of(context).pop(true)
        : setState(() {
            _saving = false;
            _error = error;
          });
  }

  @override
  Widget build(BuildContext context) {
    Widget pair(Widget a, Widget b) =>
        Row(crossAxisAlignment: CrossAxisAlignment.start, spacing: 16, children: [Expanded(child: a), Expanded(child: b)]);
    final money = [FilteringTextInputFormatter.allow(RegExp(r'[0-9.]'))];
    String? number(String v, String? empty) =>
        v.trim().isEmpty ? empty : (double.tryParse(v) ?? -1) < 0 ? 'Debe ser 0 o más.' : null;
    return AppDialogFrame(
      title: r == null ? 'Nueva resina' : 'Editar resina',
      body: ShadForm(
        key: _form,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 16,
          children: [
            ShadInputFormField(
              label: const Text('Descripción *'),
              placeholder: const Text('Ej. Monofocal antirreflejante'),
              controller: _description,
              validator: (v) => v.trim().isEmpty ? 'Describe la resina.' : null,
            ),
            pair(
              ShadInputFormField(label: const Text('Diseño'), placeholder: const Text('Ej. Monofocal'), controller: _design),
              ShadInputFormField(label: const Text('Línea'), placeholder: const Text('Ej. Estándar'), controller: _line),
            ),
            pair(
              ShadInputFormField(label: const Text('Material'), placeholder: const Text('Ej. CR-39'), controller: _material),
              ShadInputFormField(label: const Text('Tecnología'), placeholder: const Text('Ej. Antirreflejante'), controller: _technology),
            ),
            pair(
              ShadInputFormField(label: const Text('Precio *'), placeholder: const Text('0.00'), controller: _price, inputFormatters: money, validator: (v) => number(v, 'Ingresa un precio.')),
              ShadInputFormField(label: const Text('Precio interno'), placeholder: const Text('0.00'), controller: _priceInternal, inputFormatters: money, validator: (v) => number(v, null)),
            ),
            ShadInputFormField(
              label: const Text('Cantidad *'),
              placeholder: const Text('0'),
              controller: _quantity,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              validator: (v) => number(v, 'Ingresa la cantidad.'),
            ),
            if (_error != null) FormError(_error!),
          ],
        ),
      ),
      actions: [
        ShadButton.ghost(onPressed: () => Navigator.of(context).pop(false), child: const Text('Cancelar')),
        ShadButton(enabled: !_saving, onPressed: _saving ? null : _submit, child: Text(_saving ? 'Guardando…' : r == null ? 'Registrar' : 'Guardar cambios')),
      ],
    );
  }
}
