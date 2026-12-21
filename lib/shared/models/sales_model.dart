import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:oftal_web/shared/utils/db_date.dart';

part 'sales_model.freezed.dart';
part 'sales_model.g.dart';

/// Columnas que se piden de `ventas` (dev). `paciente_id` como texto: es bigint y en web
/// un id grande pierde dígitos.
const saleColumns =
    'id, folio, sucursal, fecha_actualizada, fecha_venta_iso, paciente_nombre, '
    'paciente_id:paciente_id::text, autor_nombre, total, descuento, '
    'total_con_descuento, a_cuenta, resta';

@freezed
@JsonSerializable()
class SalesModel with _$SalesModel {
  @JsonKey(name: 'id', includeFromJson: true, includeToJson: true)
  final String? id;
  @JsonKey(name: 'sucursal', includeFromJson: true, includeToJson: true)
  final String? branch;
  // Texto "dd-MMM-yy" (en_US) que ya usan las vistas y el PDF; sale de fecha_actualizada.
  @JsonKey(
    name: 'fecha',
    includeFromJson: true,
    includeToJson: false,
    readValue: _readLegacyDate,
  )
  final String? date;
  @JsonKey(name: 'paciente_nombre', includeFromJson: true, includeToJson: true)
  final String? patient;
  @JsonKey(name: 'paciente_id', includeFromJson: true, includeToJson: true)
  final String? patientId;
  @JsonKey(name: 'autor_nombre', includeFromJson: true, includeToJson: true)
  final String? authorName;
  @JsonKey(name: 'total', includeFromJson: true, includeToJson: true)
  final double? total;
  @JsonKey(name: 'descuento', includeFromJson: true, includeToJson: true)
  final double? discount;
  @JsonKey(
    name: 'total_con_descuento',
    includeFromJson: true,
    includeToJson: true,
  )
  final double? totalWithDiscount;
  @JsonKey(name: 'a_cuenta', includeFromJson: true, includeToJson: true)
  final double? account;
  @JsonKey(name: 'resta', includeFromJson: true, includeToJson: true)
  final double? rest;
  @JsonKey(name: 'folio', includeFromJson: true, includeToJson: true)
  final String? folioSale;
  @JsonKey(
    name: 'fecha_actualizada',
    includeFromJson: true,
    includeToJson: true,
  )
  final String? updatedDate;
  @JsonKey(
    name: 'fecha_venta_iso',
    includeFromJson: true,
    includeToJson: true,
  )
  final String? fechaVentaIso;

  SalesModel({
    required this.id,
    required this.branch,
    required this.date,
    required this.patient,
    this.patientId,
    required this.authorName,
    required this.total,
    required this.discount,
    required this.totalWithDiscount,
    required this.account,
    required this.rest,
    required this.folioSale,
    required this.updatedDate,
    this.fechaVentaIso,
  });

  factory SalesModel.fromJson(Map<String, Object?> json) =>
      _$SalesModelFromJson(json);

  Map<String, dynamic> toJson() => _$SalesModelToJson(this);

  static SalesModel empty() => SalesModel(
    id: '',
    branch: '',
    date: '',
    patient: '',
    authorName: '',
    total: 0,
    discount: 0,
    totalWithDiscount: 0,
    account: 0,
    rest: 0,
    folioSale: '',
    updatedDate: '',
    fechaVentaIso: '',
  );
}

Object? _readLegacyDate(Map<dynamic, dynamic> json, String _) =>
    dbDateToLegacy(json['fecha_actualizada']);
