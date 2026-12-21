import 'package:flutter/material.dart';
import 'package:oftal_web/shared/providers/providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:oftal_web/core/theme/theme.dart';
import 'package:oftal_web/features/expenses/viewmodels/expenses_provider.dart';
import 'package:oftal_web/features/expenses/views/dialogs/category_dialog.dart';
import 'package:oftal_web/features/expenses/views/dialogs/expense_form_dialog.dart';
import 'package:oftal_web/features/sales_history/views/dialogs/sale_status.dart';
import 'package:oftal_web/shared/extensions/extensions.dart';
import 'package:oftal_web/shared/models/shared_models.dart';
import 'package:oftal_web/shared/ui/ui.dart';
import 'package:shadcn_ui/shadcn_ui.dart';

/// Egresos, igual que `expenses.page` de Angular.
class ExpensesView extends ConsumerStatefulWidget {
  const ExpensesView({super.key});

  @override
  ConsumerState<ExpensesView> createState() => _ExpensesViewState();
}

class _ExpensesViewState extends ConsumerState<ExpensesView> {
  late final _text = TextEditingController(text: ref.read(expensesProvider).query);

  Expenses get _n => ref.read(expensesProvider.notifier);

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  Future<void> _delete(ExpenseModel e) async {
    final ok = await confirmDialog(
      context,
      title: '¿Eliminar este egreso?',
      text: '"${e.descripcion}" no se puede deshacer.',
      confirmLabel: 'Eliminar egreso',
    );
    if (!ok || !mounted) return;
    final error = await _n.remove(e.id!);
    if (!mounted) return;
    error == null
        ? showToast(context, tone: ToastTone.success, title: 'Egreso eliminado')
        : showToast(context, tone: ToastTone.danger, title: 'No se pudo eliminar', text: error);
  }

  @override
  Widget build(BuildContext context) {
    final st = ref.watch(expensesProvider);
    final c = context.colors;
    final padding = MediaQuery.sizeOf(context).width >= 768 ? 24.0 : 16.0;
    final wide = MediaQuery.sizeOf(context).width >= 900;
    String cap(String s) => s.isEmpty ? s : s[0].toUpperCase() + s.substring(1);

    Widget kpi(String label, String value, IconData icon, Color bg, Color fg) => Container(
      padding: const EdgeInsets.all(AppSpace.s5),
      decoration: BoxDecoration(color: c.card, border: Border.all(color: c.border), borderRadius: AppRadius.lg, boxShadow: AppShadows.sm),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            Expanded(child: Text(label, style: AppText.bodySm.copyWith(fontWeight: FontWeight.w500, color: c.mutedForeground))),
            Container(width: 32, height: 32, decoration: BoxDecoration(color: bg, borderRadius: AppRadius.md), child: Icon(icon, size: 16, color: fg)),
          ]),
          const SizedBox(height: 12),
          Text(value, style: AppText.kpi.copyWith(fontSize: 24, fontWeight: FontWeight.w700, color: c.foreground)),
        ],
      ),
    );
    final kpis = [
      kpi('Total de la página', st.pageTotal.toCurrency(), LucideIcons.wallet, c.dangerSubtle, c.dangerSubtleForeground),
      kpi('Registros', '${st.total}', LucideIcons.receipt, c.primarySubtle, c.primarySubtleForeground),
      kpi('Categorías', '${st.categories.length}', LucideIcons.tag, c.successSubtle, c.successSubtleForeground),
    ];

    final searchField = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 6,
      children: [
        Text('Buscar', style: AppText.label.copyWith(color: c.foreground)),
        ShadInput(
          controller: _text,
          placeholder: const Text('Descripción o comprobante'),
          leading: Icon(LucideIcons.search, size: 16, color: c.mutedForeground),
          onSubmitted: (_) => _n.search(_text.text),
        ),
      ],
    );
    final branchField = SizedBox(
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
    );
    final buttons = [
      ShadButton(onPressed: () => _n.search(_text.text), child: const Text('Buscar')),
      ShadButton.outline(
        onPressed: () {
          _text.clear();
          _n.clearFilters();
        },
        child: const Text('Limpiar'),
      ),
    ];

    return SingleChildScrollView(
      padding: EdgeInsets.all(padding),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: AppSizes.contentMax),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: AppSpace.s4,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                spacing: 8,
                children: [
                  ShadButton.outline(
                    onPressed: () => showCategoryDialog(context),
                    leading: const Icon(LucideIcons.slidersHorizontal, size: 16),
                    child: const Text('Categorías'),
                  ),
                  ShadButton(
                    onPressed: () => showExpenseFormDialog(context),
                    leading: const Icon(LucideIcons.plus, size: 16),
                    child: const Text('Nuevo egreso'),
                  ),
                ],
              ),
              wide
                  ? IntrinsicHeight(
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        spacing: 12,
                        children: [for (final k in kpis) Expanded(child: k)],
                      ),
                    )
                  : Column(crossAxisAlignment: CrossAxisAlignment.stretch, spacing: 12, children: kpis),
              SectionCard(
                padding: const EdgeInsets.all(AppSpace.s4),
                child: wide
                    ? Row(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        spacing: 12,
                        children: [Expanded(child: searchField), branchField, ...buttons],
                      )
                    : Wrap(
                        spacing: 12,
                        runSpacing: 12,
                        crossAxisAlignment: WrapCrossAlignment.end,
                        children: [SizedBox(width: double.infinity, child: searchField), branchField, ...buttons],
                      ),
              ),
              if (st.error != null) FormError(st.error!),
              if (st.loaded && st.items.isEmpty && st.error == null)
                SectionCard(
                  padding: EdgeInsets.zero,
                  child: EmptyStateView(
                    icon: LucideIcons.receipt,
                    title: 'Sin egresos',
                    text: 'No encontramos egresos con este filtro, o todavía no registraste ninguno.',
                    actions: [
                      ShadButton(
                        height: 32,
                        onPressed: () => showExpenseFormDialog(context),
                        leading: const Icon(LucideIcons.plus, size: 14),
                        child: const Text('Nuevo egreso'),
                      ),
                    ],
                  ),
                )
              else
                AppTable(
                  busy: st.loading && st.loaded,
                  columns: const [
                    AppColumn('Descripción', flex: 5),
                    AppColumn('Fecha', flex: 2),
                    AppColumn('Método', flex: 2),
                    AppColumn('Sucursal', flex: 2),
                    AppColumn('Registrado por', flex: 2),
                    AppColumn('Monto', flex: 2, alignEnd: true),
                    AppColumn('', width: 96, alignEnd: true),
                  ],
                  rows: !st.loaded
                      ? [
                          for (var i = 0; i < 8; i++)
                            const [
                              Skeleton(width: 176, height: 12),
                              Skeleton(width: 80, height: 12),
                              Skeleton(width: 80, height: 12),
                              Skeleton(width: 96, height: 12),
                              Skeleton(width: 96, height: 12),
                              Skeleton(width: 64, height: 12),
                              SizedBox.shrink(),
                            ],
                        ]
                      : [
                          for (final e in st.items)
                            [
                              Padding(
                                padding: const EdgeInsets.symmetric(vertical: 4),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      spacing: 8,
                                      children: [
                                        if ((e.categoriaColor ?? '').isNotEmpty)
                                          Container(width: 8, height: 8, decoration: BoxDecoration(color: hexColor(e.categoriaColor!), shape: BoxShape.circle)),
                                        Flexible(child: Text(e.descripcion, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w500))),
                                      ],
                                    ),
                                    Text(
                                      [e.categoriaNombre ?? 'Sin categoría', if ((e.comprobante ?? '').isNotEmpty) e.comprobante!].join(' · '),
                                      style: AppText.caption.copyWith(fontWeight: FontWeight.w400, color: c.mutedForeground),
                                    ),
                                  ],
                                ),
                              ),
                              Text(ddmmyyyy(e.fecha)),
                              Text(cap(e.metodoPago)),
                              Text((e.sucursal ?? '').isEmpty ? 'Global' : e.sucursal!),
                              Text((e.registradoPor ?? '').isEmpty ? '—' : e.registradoPor!),
                              Text(e.monto.toCurrency(), style: TextStyle(fontWeight: FontWeight.w600, color: c.danger)),
                              Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  ShadIconButton.ghost(
                                    width: 32,
                                    height: 32,
                                    onPressed: () => showExpenseFormDialog(context, expense: e),
                                    icon: Icon(LucideIcons.squarePen, size: 15, color: c.mutedForeground),
                                  ),
                                  ShadIconButton.ghost(
                                    width: 32,
                                    height: 32,
                                    hoverBackgroundColor: c.dangerSubtle,
                                    onPressed: () => _delete(e),
                                    icon: Icon(LucideIcons.trash2, size: 15, color: c.dangerSubtleForeground),
                                  ),
                                ],
                              ),
                            ],
                        ],
                  footer: st.loaded
                      ? Paginator(page: st.page, pageSize: st.pageSize, total: st.total, onPage: _n.goToPage, onPageSize: _n.changePageSize)
                      : null,
                ),
            ],
          ),
        ),
      ),
    );
  }
}
