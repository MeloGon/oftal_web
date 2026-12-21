import 'package:oftal_web/shared/models/sales_details_model.dart';

class SaleItemDisplayLine {
  const SaleItemDisplayLine({
    required this.key,
    required this.kind,
    required this.label,
    required this.sublabel,
    required this.quantity,
    required this.price,
  });

  final String key;
  /// `'lens'`, `'mount'` o `'product'`.
  final String kind;
  final String label;
  final String? sublabel;
  final String quantity;
  final double price;
}

/// Desdobla una fila de `venta_items` en 1 o 2 líneas visibles.
/// En ventas históricas una misma fila puede contener simultáneamente el lente/oftálmico
/// (`descripcion`, `diseno`, `material`, `tecnologia`, `precio`) y la montura
/// (`montura_marca`, `montura_modelo`, `montura_color`, `montura_precio`).
List<SaleItemDisplayLine> getSaleItemDisplayLines(SalesDetailsModel item) {
  final description = item.description?.trim() ?? '';
  final text = item.text?.trim() ?? '';
  final specs = [
    item.design,
    item.line,
    item.material,
    item.technology,
    item.serie,
  ].where((part) => part != null && part.trim().isNotEmpty).map((e) => e!.trim()).join(' / ');

  final hasLens =
      item.idOftalmico != null ||
      description.isNotEmpty ||
      specs.isNotEmpty ||
      text.isNotEmpty ||
      (item.price != null && item.price! > 0);

  final mount = item.mount?.trim() ?? '';
  final brandModel = [
    item.mountBrand,
    item.mountModel,
  ].where((part) => part != null && part.trim().isNotEmpty).map((e) => e!.trim()).join(' ').trim();
  final mountColor = item.mountColor?.trim() ?? '';
  final mountText = item.mountText?.trim() ?? '';

  final hasMount =
      (item.idMount?.trim().isNotEmpty ?? false) ||
      mount.isNotEmpty ||
      brandModel.isNotEmpty ||
      mountColor.isNotEmpty ||
      mountText.isNotEmpty ||
      (item.mountPrice != null && item.mountPrice! > 0);

  final idKey = '${item.id ?? item.hashCode}';
  final lines = <SaleItemDisplayLine>[];

  if (hasLens) {
    final label = description.isNotEmpty
        ? description
        : text.isNotEmpty
        ? text
        : specs.isNotEmpty
        ? specs
        : 'Lente';
    final sublabel = specs.isNotEmpty && specs != label
        ? specs
        : text.isNotEmpty && text != label
        ? text
        : null;
    final qty = item.quantity?.trim() ?? '';
    lines.add(
      SaleItemDisplayLine(
        key: '$idKey:lens',
        kind: 'lens',
        label: label,
        sublabel: sublabel,
        quantity: qty.isEmpty ? '1' : qty,
        price: item.price ?? 0,
      ),
    );
  }

  if (hasMount) {
    final label = brandModel.isNotEmpty
        ? brandModel
        : mount.isNotEmpty
        ? mount
        : mountText.isNotEmpty
        ? mountText
        : 'Armazón';
    final sublabel = mountColor.isNotEmpty
        ? 'Color: $mountColor'
        : mount.isNotEmpty && brandModel.isNotEmpty && mount != brandModel
        ? mount
        : null;
    final qty = item.mountQuantity?.trim() ?? '';
    lines.add(
      SaleItemDisplayLine(
        key: '$idKey:mount',
        kind: 'mount',
        label: label,
        sublabel: sublabel,
        quantity: qty.isEmpty ? '1' : qty,
        price: item.mountPrice ?? 0,
      ),
    );
  }

  if (lines.isEmpty) {
    final q1 = item.quantity?.trim() ?? '';
    final q2 = item.mountQuantity?.trim() ?? '';
    lines.add(
      SaleItemDisplayLine(
        key: '$idKey:product',
        kind: 'product',
        label: 'Producto',
        sublabel: null,
        quantity: q1.isNotEmpty ? q1 : (q2.isNotEmpty ? q2 : '1'),
        price: 0,
      ),
    );
  }

  return lines;
}
