import 'package:flutter/material.dart';
import 'package:oftal_web/shared/providers/providers.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:oftal_web/core/theme/theme.dart';
import 'package:oftal_web/features/settings/viewmodels/mounts/mounts_provider.dart';
import 'package:oftal_web/features/settings/views/inventory/inventory_widgets.dart';
import 'package:oftal_web/shared/extensions/extensions.dart';
import 'package:oftal_web/shared/models/shared_models.dart';
import 'package:oftal_web/shared/ui/ui.dart';
import 'package:shadcn_ui/shadcn_ui.dart';

/// Inventario de armazones (= `mounts.page` de Angular).
class MountsView extends ConsumerStatefulWidget {
  const MountsView({super.key});

  @override
  ConsumerState<MountsView> createState() => _MountsViewState();
}

class _MountsViewState extends ConsumerState<MountsView> {
  final _text = TextEditingController();
  Mounts get _n => ref.read(mountsProvider.notifier);

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  Future<void> _form([MountModel? m]) async {
    final ok = await showAppDialog<bool>(context, (_) => _MountForm(mount: m));
    if (ok == true && mounted) showToast(context, tone: ToastTone.success, title: m == null ? 'Armazón creado' : 'Armazón actualizado');
  }

  Future<void> _delete(MountModel m) async {
    final ok = await confirmDialog(
      context,
      title: '¿Eliminar este armazón?',
      text: '"${m.brand} ${m.model}": si nunca se vendió se elimina; si ya se vendió se archiva y deja de aparecer.',
      confirmLabel: 'Eliminar armazón',
    );
    if (!ok || !mounted) return;
    final r = await _n.remove(m);
    if (!mounted) return;
    if (r.error != null) {
      showToast(context, tone: ToastTone.danger, title: 'No se pudo eliminar', text: r.error);
    } else if (r.outcome == 'archived') {
      showToast(context, tone: ToastTone.success, title: 'Armazón archivado', text: 'Ya se vendió, así que se oculta en vez de borrarse.');
    } else {
      showToast(context, tone: ToastTone.success, title: 'Armazón eliminado');
    }
  }

  @override
  Widget build(BuildContext context) {
    final st = ref.watch(mountsProvider);
    final c = context.colors;
    return InventoryPage(
      newLabel: 'Nuevo armazón',
      onNew: _form,
      kpis: [
        StatCard(label: 'Registros', value: '${st.counts.all}', icon: LucideIcons.scanEye),
        StatCard(label: 'Stock bajo', value: '${st.counts.low}', icon: LucideIcons.triangleAlert, tone: StatTone.warning),
        StatCard(label: 'Agotados', value: '${st.counts.out}', icon: LucideIcons.triangleAlert, tone: StatTone.danger),
      ],
      filters: InventoryFilters(
        controller: _text,
        placeholder: 'Marca o modelo',
        onSearch: () => _n.search(_text.text),
        stock: st.stock,
        counts: st.counts,
        onStock: _n.setStock,
        allLabel: 'Todos',
        outLabel: 'Agotados',
        extra: SizedBox(
          width: 192,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 6,
            children: [
              Text('Sucursal', style: AppText.label.copyWith(color: c.foreground)),
              ShadSelect<String>(
                initialValue: st.branch ?? '',
                selectedOptionBuilder: (context, v) => Text(v.isEmpty ? 'Todas las sucursales' : v),
                onChanged: (v) => _n.setBranch(v == null || v.isEmpty ? null : v),
                options: [
                  const ShadOption(value: '', child: Text('Todas las sucursales')),
                  for (final b in ref.watch(branchNamesProvider)) ShadOption(value: b, child: Text(b)),
                ],
              ),
            ],
          ),
        ),
      ),
      body: st.error != null
          ? FormError(st.error!)
          : st.loaded && st.items.isEmpty
          ? SectionCard(
              padding: EdgeInsets.zero,
              child: EmptyStateView(
                icon: LucideIcons.scanEye,
                title: 'Sin armazones',
                text: 'No encontramos armazones con este filtro.',
                actions: [ShadButton(height: 32, onPressed: _form, leading: const Icon(LucideIcons.plus, size: 14), child: const Text('Nuevo armazón'))],
              ),
            )
          : AppTable(
              busy: st.loading && st.loaded,
              columns: const [
                AppColumn('Marca / Modelo', flex: 4),
                AppColumn('Color', flex: 2),
                AppColumn('Código de barras', flex: 3),
                AppColumn('Sucursal', flex: 2),
                AppColumn('Existencias', flex: 2, alignEnd: true),
                AppColumn('Precio', flex: 2, alignEnd: true),
                AppColumn('', width: 96, alignEnd: true),
              ],
              rows: !st.loaded
                  ? [for (var i = 0; i < 8; i++) const [Skeleton(width: 160, height: 12), Skeleton(width: 64, height: 12), Skeleton(width: 96, height: 12), Skeleton(width: 96, height: 12), Skeleton(width: 48, height: 12), Skeleton(width: 64, height: 12), SizedBox.shrink()]]
                  : [
                      for (final m in st.items)
                        [
                          Padding(
                            padding: const EdgeInsets.symmetric(vertical: 4),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text('${m.brand} ${m.model}'.trim(), style: const TextStyle(fontWeight: FontWeight.w500)),
                                if (m.description.isNotEmpty)
                                  Text(m.description, style: AppText.caption.copyWith(fontWeight: FontWeight.w400, color: c.mutedForeground)),
                              ],
                            ),
                          ),
                          Text(m.color.isEmpty ? '—' : m.color),
                          Text(m.barcode.isEmpty ? '—' : m.barcode, style: AppText.code.copyWith(color: c.foreground)),
                          Text(m.opticName.isEmpty ? 'Sin sucursal' : m.opticName),
                          stockText(context, m.stock),
                          Text(m.price.toCurrency()),
                          rowEditDelete(context, onEdit: () => _form(m), onDelete: () => _delete(m)),
                        ],
                    ],
              footer: st.loaded ? Paginator(page: st.page, pageSize: st.pageSize, total: st.total, onPage: _n.goToPage, onPageSize: _n.changePageSize) : null,
            ),
    );
  }
}

class _MountForm extends ConsumerStatefulWidget {
  const _MountForm({this.mount});
  final MountModel? mount;

  @override
  ConsumerState<_MountForm> createState() => _MountFormState();
}

class _MountFormState extends ConsumerState<_MountForm> {
  final _form = GlobalKey<ShadFormState>();
  late final m = widget.mount;
  late final _brand = TextEditingController(text: m?.brand ?? '');
  late final _model = TextEditingController(text: m?.model ?? '');
  late final _color = TextEditingController(text: m?.color ?? '');
  late final _barcode = TextEditingController(text: m?.barcode ?? '');
  late final _description = TextEditingController(text: m?.description ?? '');
  late final _price = TextEditingController(text: m == null ? '' : m!.price.toStringAsFixed(2));
  late final _stock = TextEditingController(text: m == null ? '' : '${m!.stock}');
  late String _branch = m?.opticName ?? '';
  bool _saving = false;
  String? _error;

  @override
  void dispose() {
    for (final c in [_brand, _model, _color, _barcode, _description, _price, _stock]) {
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
    final error = await ref.read(mountsProvider.notifier).save(
      MountModel(
        id: m?.id ?? '',
        brand: _brand.text.trim(),
        model: _model.text.trim(),
        color: _color.text.trim(),
        description: _description.text.trim(),
        price: double.tryParse(_price.text) ?? 0,
        opticName: _branch,
        barcode: _barcode.text.trim(),
        stock: int.tryParse(_stock.text) ?? 0,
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
    final c = context.colors;
    Widget pair(Widget a, Widget b) =>
        Row(crossAxisAlignment: CrossAxisAlignment.start, spacing: 16, children: [Expanded(child: a), Expanded(child: b)]);
    String? number(String v, String empty) => v.trim().isEmpty ? empty : (double.tryParse(v) ?? -1) < 0 ? 'Debe ser 0 o más.' : null;
    return AppDialogFrame(
      title: m == null ? 'Nuevo armazón' : 'Editar armazón',
      body: ShadForm(
        key: _form,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 16,
          children: [
            pair(
              ShadInputFormField(label: const Text('Marca *'), placeholder: const Text('Ej. RAY-BAN'), controller: _brand, validator: (v) => v.trim().isEmpty ? 'Ingresa la marca.' : null),
              ShadInputFormField(label: const Text('Modelo *'), placeholder: const Text('Ej. RB2140'), controller: _model, validator: (v) => v.trim().isEmpty ? 'Ingresa el modelo.' : null),
            ),
            pair(
              ShadInputFormField(label: const Text('Color'), placeholder: const Text('Ej. Negro'), controller: _color),
              ShadInputFormField(label: const Text('Código de barras'), placeholder: const Text('Ej. 7501234567890'), controller: _barcode),
            ),
            ShadInputFormField(label: const Text('Descripción (opcional)'), placeholder: const Text('Ej. Acetato completo'), controller: _description),
            pair(
              ShadInputFormField(
                label: const Text('Precio *'),
                placeholder: const Text('0.00'),
                controller: _price,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[0-9.]'))],
                validator: (v) => number(v, 'Ingresa un precio.'),
              ),
              ShadInputFormField(
                label: const Text('Existencias *'),
                placeholder: const Text('0'),
                controller: _stock,
                keyboardType: TextInputType.number,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                validator: (v) => number(v, 'Ingresa las existencias.'),
              ),
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 6,
              children: [
                Text('Sucursal', style: AppText.label.copyWith(color: c.foreground)),
                ShadSelect<String>(
                  initialValue: _branch,
                  selectedOptionBuilder: (context, v) => Text(v.isEmpty ? 'Sin sucursal' : v),
                  onChanged: (v) => setState(() => _branch = v ?? ''),
                  options: [
                    const ShadOption(value: '', child: Text('Sin sucursal')),
                    for (final b in ref.watch(openBranchNamesProvider)) ShadOption(value: b, child: Text(b)),
                  ],
                ),
              ],
            ),
            if (_error != null) FormError(_error!),
          ],
        ),
      ),
      actions: [
        ShadButton.ghost(onPressed: () => Navigator.of(context).pop(false), child: const Text('Cancelar')),
        ShadButton(enabled: !_saving, onPressed: _saving ? null : _submit, child: Text(_saving ? 'Guardando…' : m == null ? 'Registrar' : 'Guardar cambios')),
      ],
    );
  }
}
