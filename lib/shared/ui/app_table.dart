// C-07 Table
import 'package:flutter/material.dart';
import 'package:oftal_web/core/theme/theme.dart';

class AppColumn {
  const AppColumn(this.label, {this.flex = 1, this.width, this.alignEnd = false});
  final String label;
  final int flex;

  /// Ancho fijo en px (si no, reparte por [flex]).
  final double? width;
  final bool alignEnd;
}

/// Tabla en tarjeta (`onv-table-card` + `table[onvTable]`): encabezado gris de 36 px,
/// filas de 44 px con borde arriba y fondo tenue al pasar el mouse.
class AppTable extends StatelessWidget {
  const AppTable({
    super.key,
    required this.columns,
    required this.rows,
    this.footer,
    this.busy = false,
    this.minWidth,
  });

  /// Ancho por unidad de `flex` para calcular el mínimo de la tabla.
  static const _flexUnit = 72.0;

  final List<AppColumn> columns;

  /// Ancho mínimo; si la pantalla es más angosta, la tabla se desliza de lado (como
  /// `min-w-full` + `overflow-auto` de Angular) en vez de apretar las columnas.
  /// Por defecto: anchos fijos + 72 px por unidad de `flex`.
  final double? minWidth;

  /// Una lista de celdas por fila, en el orden de [columns].
  final List<List<Widget>> rows;
  final Widget? footer;
  final bool busy;

  Widget _cell(AppColumn col, Widget child) {
    final aligned = Align(
      alignment: col.alignEnd ? Alignment.centerRight : Alignment.centerLeft,
      child: child,
    );
    final padded = Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpace.s4),
      child: aligned,
    );
    return col.width != null ? SizedBox(width: col.width, child: padded) : Expanded(flex: col.flex, child: padded);
  }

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
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AnimatedOpacity(
            duration: const Duration(milliseconds: 140),
            opacity: busy ? 0.6 : 1,
            child: LayoutBuilder(
              builder: (context, constraints) {
                final minW =
                    minWidth ?? columns.fold<double>(0, (sum, col) => sum + (col.width ?? col.flex * _flexUnit));
                final table = Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Container(
                      height: 36,
                      color: c.muted,
                      child: Row(
                        children: [
                          for (final col in columns)
                            _cell(
                              col,
                              Text(col.label, style: AppText.caption.copyWith(color: c.mutedForeground)),
                            ),
                        ],
                      ),
                    ),
                    for (final row in rows)
                      _HoverRow(children: [for (var i = 0; i < columns.length; i++) _cell(columns[i], row[i])]),
                  ],
                );
                if (constraints.maxWidth >= minW) return table;
                return SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: SizedBox(width: minW, child: table),
                );
              },
            ),
          ),
          if (footer != null)
            DecoratedBox(
              decoration: BoxDecoration(
                border: Border(top: BorderSide(color: c.border)),
              ),
              child: footer,
            ),
        ],
      ),
    );
  }
}

class _HoverRow extends StatefulWidget {
  const _HoverRow({required this.children});
  final List<Widget> children;

  @override
  State<_HoverRow> createState() => _HoverRowState();
}

class _HoverRowState extends State<_HoverRow> {
  bool _hover = false;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return MouseRegion(
      onEnter: (_) => setState(() => _hover = true),
      onExit: (_) => setState(() => _hover = false),
      child: Container(
        constraints: BoxConstraints(minHeight: context.compact ? 32 : AppSizes.row),
        decoration: BoxDecoration(
          color: _hover ? c.subtle : null,
          border: Border(top: BorderSide(color: c.border)),
        ),
        child: DefaultTextStyle.merge(
          style: AppText.body.copyWith(color: c.foreground),
          child: Row(children: widget.children),
        ),
      ),
    );
  }
}
