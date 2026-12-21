import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:oftal_web/shared/utils/db_date.dart';

part 'sales_details_model.freezed.dart';
part 'sales_details_model.g.dart';

/// Columnas que se piden de `venta_items` (dev).
const saleItemColumns =
    'id, venta_id, folio_venta, fecha_ventas_actualizada, paciente_nombre, '
    'id_oftalmico, descripcion, diseno, linea, material, tecnologia, serie, texto, '
    'cantidad, precio, id_montura:id_montura::text, montura, montura_marca, '
    'montura_modelo, montura_color, montura_cantidad, montura_precio, montura_texto';

@freezed
@JsonSerializable()
class SalesDetailsModel with _$SalesDetailsModel {
  @JsonKey(name: 'id', includeFromJson: true, includeToJson: true)
  final int? id;
  @JsonKey(name: 'venta_id', includeFromJson: true, includeToJson: true)
  final String? idRemision;
  @JsonKey(name: 'folio_venta', includeFromJson: true, includeToJson: true)
  final String? folioSale;
  // Texto "dd-MMM-yy" que muestran las vistas; sale de fecha_ventas_actualizada.
  @JsonKey(
    name: 'fecha_venta',
    includeFromJson: true,
    includeToJson: false,
    readValue: _readLegacyDate,
  )
  final String? dateSale;
  @JsonKey(name: 'paciente_nombre', includeFromJson: true, includeToJson: true)
  final String? patient;
  @JsonKey(name: 'id_oftalmico', includeFromJson: true, includeToJson: true)
  final int? idOftalmico;
  @JsonKey(name: 'descripcion', includeFromJson: true, includeToJson: true)
  final String? description;
  @JsonKey(name: 'diseno', includeFromJson: true, includeToJson: true)
  final String? design;
  @JsonKey(name: 'linea', includeFromJson: true, includeToJson: true)
  final String? line;
  @JsonKey(name: 'material', includeFromJson: true, includeToJson: true)
  final String? material;
  @JsonKey(name: 'tecnologia', includeFromJson: true, includeToJson: true)
  final String? technology;
  @JsonKey(name: 'serie', includeFromJson: true, includeToJson: true)
  final String? serie;
  @JsonKey(name: 'texto', includeFromJson: true, includeToJson: true)
  final String? text;
  @JsonKey(name: 'cantidad', includeFromJson: true, includeToJson: true)
  final String? quantity;
  @JsonKey(name: 'precio', includeFromJson: true, includeToJson: true)
  final double? price;
  // Texto: los armazones viejos tienen ids de hasta 17 dígitos (ver MountModel).
  @JsonKey(name: 'id_montura', includeFromJson: true, includeToJson: true)
  final String? idMount;
  @JsonKey(name: 'montura', includeFromJson: true, includeToJson: true)
  final String? mount;
  @JsonKey(name: 'montura_marca', includeFromJson: true, includeToJson: true)
  final String? mountBrand;
  @JsonKey(name: 'montura_modelo', includeFromJson: true, includeToJson: true)
  final String? mountModel;
  @JsonKey(name: 'montura_color', includeFromJson: true, includeToJson: true)
  final String? mountColor;
  @JsonKey(name: 'montura_cantidad', includeFromJson: true, includeToJson: true)
  final String? mountQuantity;
  @JsonKey(name: 'montura_precio', includeFromJson: true, includeToJson: true)
  final double? mountPrice;
  @JsonKey(name: 'montura_texto', includeFromJson: true, includeToJson: true)
  final String? mountText;

  @JsonKey(
    name: 'fecha_ventas_actualizada',
    includeFromJson: true,
    includeToJson: true,
  )
  final String? updatedDate;

  SalesDetailsModel({
    this.id,
    this.idRemision,
    this.dateSale,
    this.patient,
    this.description,
    this.design,
    this.line,
    this.material,
    this.technology,
    this.serie,
    this.text,
    this.quantity,
    this.price,
    this.mount,
    this.mountBrand,
    this.mountModel,
    this.mountQuantity,
    this.mountPrice,
    this.mountText,
    this.updatedDate,
    this.folioSale,
    this.idOftalmico,
    this.idMount,
    this.mountColor,
  });

  factory SalesDetailsModel.fromJson(Map<String, Object?> json) =>
      _$SalesDetailsModelFromJson(json);

  Map<String, dynamic> toJson() => _$SalesDetailsModelToJson(this);
}

Object? _readLegacyDate(Map<dynamic, dynamic> json, String _) =>
    dbDateToLegacy(json['fecha_ventas_actualizada']);
