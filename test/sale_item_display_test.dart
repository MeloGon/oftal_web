import 'package:flutter_test/flutter_test.dart';
import 'package:oftal_web/shared/models/sales_details_model.dart';
import 'package:oftal_web/shared/utils/sale_item_display.dart';

void main() {
  group('getSaleItemDisplayLines (F-004)', () {
    test('desdobla una fila histórica combinada de lente + montura en 2 líneas', () {
      final item = SalesDetailsModel(
        id: 42,
        description: 'Monofocal AR',
        design: 'Monofocal',
        material: 'Policarbonato',
        technology: 'Blue Block',
        quantity: '1',
        price: 180.0,
        mountBrand: 'Ray-Ban',
        mountModel: 'RB5228',
        mountColor: 'Negro',
        mountQuantity: '1',
        mountPrice: 220.0,
      );

      final lines = getSaleItemDisplayLines(item);
      expect(lines, hasLength(2));

      expect(lines[0].kind, 'lens');
      expect(lines[0].label, 'Monofocal AR');
      expect(lines[0].sublabel, 'Monofocal / Policarbonato / Blue Block');
      expect(lines[0].quantity, '1');
      expect(lines[0].price, 180.0);

      expect(lines[1].kind, 'mount');
      expect(lines[1].label, 'Ray-Ban RB5228');
      expect(lines[1].sublabel, 'Color: Negro');
      expect(lines[1].quantity, '1');
      expect(lines[1].price, 220.0);
    });

    test('devuelve 1 sola línea cuando es únicamente montura', () {
      final item = SalesDetailsModel(
        id: 7,
        mountBrand: 'Oakley',
        mountModel: 'OX8046',
        mountColor: 'Azul',
        mountQuantity: '2',
        mountPrice: 350.0,
      );

      final lines = getSaleItemDisplayLines(item);
      expect(lines, hasLength(1));
      expect(lines.first.kind, 'mount');
      expect(lines.first.label, 'Oakley OX8046');
      expect(lines.first.sublabel, 'Color: Azul');
      expect(lines.first.quantity, '2');
      expect(lines.first.price, 350.0);
    });

    test('devuelve línea genérica Producto si la fila viene vacía', () {
      final item = SalesDetailsModel(id: 9);
      final lines = getSaleItemDisplayLines(item);
      expect(lines, hasLength(1));
      expect(lines.first.kind, 'product');
      expect(lines.first.label, 'Producto');
      expect(lines.first.quantity, '1');
      expect(lines.first.price, 0.0);
    });
  });
}
