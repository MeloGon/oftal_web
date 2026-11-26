import 'package:freezed_annotation/freezed_annotation.dart';

part 'mount_model.freezed.dart';
part 'mount_model.g.dart';

/// Columnas que se piden de `armazones` (dev). El id como texto: los armazones viejos
/// tienen ids de hasta 17 dígitos que en web pierden precisión como número.
const mountColumns =
    'id:id::text, marca, modelo, color, descripcion, precio, sucursal, '
    'codigo_barras, existencias';

@freezed
@JsonSerializable()
class MountModel with _$MountModel {
  // Lo asigna la secuencia de la DB: nunca se manda al insertar.
  @JsonKey(name: 'id', includeFromJson: true, includeToJson: false)
  final String id;
  @JsonKey(name: 'marca', defaultValue: '')
  final String brand;
  @JsonKey(name: 'modelo', defaultValue: '')
  final String model;
  @JsonKey(name: 'color', defaultValue: '')
  final String color;
  @JsonKey(name: 'descripcion', defaultValue: '')
  final String description;
  @JsonKey(name: 'precio', defaultValue: 0.0)
  final double price;
  // Antes "NOMBRE DE LA OPTICA"; en dev es la sucursal del armazón.
  @JsonKey(name: 'sucursal', defaultValue: '')
  final String opticName;
  @JsonKey(name: 'codigo_barras', defaultValue: '')
  final String barcode;
  @JsonKey(name: 'existencias', defaultValue: 0)
  final int stock;

  MountModel({
    this.id = '',
    required this.brand,
    required this.model,
    required this.color,
    required this.description,
    required this.price,
    required this.opticName,
    required this.barcode,
    required this.stock,
  });

  factory MountModel.fromJson(Map<String, Object?> json) =>
      _$MountModelFromJson(json);

  Map<String, dynamic> toJson() => _$MountModelToJson(this);
}
