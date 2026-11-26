import 'package:flutter/material.dart';
import 'package:oftal_web/core/theme/theme.dart';
import 'package:oftal_web/features/settings/viewmodels/inventory/inventory_state.dart';
import 'package:oftal_web/shared/ui/ui.dart';
import 'package:shadcn_ui/shadcn_ui.dart';

/// Esqueleto común de Armazones y Resinas: botón "Nuevo", 3 KPIs, filtros y tabla.
class InventoryPage extends StatelessWidget {
  const InventoryPage({
    super.key,
    required this.newLabel,
    required this.onNew,
    required this.kpis,
    required this.filters,
    required this.body,
  });

  final String newLabel;
  final VoidCallback onNew;
  final List<Widget> kpis;
  final Widget filters;
  final Widget body;

  @override
  Widget build(BuildContext context) {
    final padding = MediaQuery.sizeOf(context).width >= 768 ? 24.0 : 16.0;
    final wide = MediaQuery.sizeOf(context).width >= 900;
    return SingleChildScrollView(
      padding: EdgeInsets.all(padding),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: AppSizes.contentMax),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: AppSpace.s4,
            children: [
              Align(
                alignment: Alignment.centerRight,
                child: ShadButton(onPressed: onNew, leading: const Icon(LucideIcons.plus, size: 16), child: Text(newLabel)),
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
              filters,
              body,
            ],
          ),
        ),
      ),
    );
  }
}

/// Barra de filtros: buscador + extras (sucursal) + estado de stock + "Buscar".
class InventoryFilters extends StatelessWidget {
  const InventoryFilters({
    super.key,
    required this.controller,
    required this.placeholder,
    required this.onSearch,
    required this.stock,
    required this.counts,
    required this.onStock,
    required this.allLabel,
    required this.outLabel,
    this.extra,
  });

  final TextEditingController controller;
  final String placeholder;
  final VoidCallback onSearch;
  final StockFilter stock;
  final ({int all, int low, int out}) counts;
  final ValueChanged<StockFilter> onStock;
  final String allLabel;
  final String outLabel;
  final Widget? extra;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final wide = MediaQuery.sizeOf(context).width >= 1100;
    final search = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 6,
      children: [
        Text('Buscar', style: AppText.label.copyWith(color: c.foreground)),
        ShadInput(
          controller: controller,
          placeholder: Text(placeholder),
          leading: Icon(LucideIcons.search, size: 16, color: c.mutedForeground),
          onSubmitted: (_) => onSearch(),
        ),
      ],
    );
    final segmented = Segmented<StockFilter>(
      options: [
        (StockFilter.all, '$allLabel  ${counts.all}'),
        (StockFilter.low, 'Stock bajo  ${counts.low}'),
        (StockFilter.out, '$outLabel  ${counts.out}'),
      ],
      value: stock,
      onChanged: onStock,
    );
    final button = ShadButton(onPressed: onSearch, child: const Text('Buscar'));
    return SectionCard(
      padding: const EdgeInsets.all(AppSpace.s4),
      child: wide
          ? Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              spacing: 12,
              children: [Expanded(child: search), ?extra, segmented, button],
            )
          : Wrap(
              spacing: 12,
              runSpacing: 12,
              crossAxisAlignment: WrapCrossAlignment.end,
              children: [SizedBox(width: double.infinity, child: search), ?extra, segmented, button],
            ),
    );
  }
}

/// Existencias en rojo si se agotó, ámbar con 1 o 2.
Text stockText(BuildContext context, int stock) {
  final c = context.colors;
  return Text(
    '$stock',
    style: TextStyle(
      fontWeight: stock <= 2 ? FontWeight.w600 : FontWeight.w400,
      color: stock == 0 ? c.danger : stock <= 2 ? c.warning : c.foreground,
    ),
  );
}

/// Editar + eliminar de una fila.
Widget rowEditDelete(BuildContext context, {required VoidCallback onEdit, required VoidCallback onDelete}) {
  final c = context.colors;
  return Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      ShadIconButton.ghost(width: 32, height: 32, onPressed: onEdit, icon: Icon(LucideIcons.squarePen, size: 15, color: c.mutedForeground)),
      ShadIconButton.ghost(
        width: 32,
        height: 32,
        hoverBackgroundColor: c.dangerSubtle,
        onPressed: onDelete,
        icon: Icon(LucideIcons.trash2, size: 15, color: c.dangerSubtleForeground),
      ),
    ],
  );
}
