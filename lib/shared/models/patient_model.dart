import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:oftal_web/shared/utils/db_date.dart';

part 'patient_model.freezed.dart';
part 'patient_model.g.dart';

/// Columnas que se piden de `pacientes` (dev). El id se pide como texto: en web un
/// bigint grande llega como número de JavaScript y pierde dígitos.
const patientColumns =
    'id:id::text, nombre, sucursal, telefono, telefono_secundario, genero, '
    'observaciones, fecha_registro, fecha_nacimiento';

@freezed
@JsonSerializable()
class PatientModel with _$PatientModel {
  // Lo asigna la secuencia de la DB: nunca se manda al insertar.
  @JsonKey(name: 'id', includeFromJson: true, includeToJson: false)
  final String id;
  @JsonKey(name: 'sucursal', defaultValue: '')
  final String branch;
  // `date` con valor por defecto en la DB: solo se lee.
  @JsonKey(
    name: 'fecha_registro',
    includeFromJson: true,
    includeToJson: false,
    fromJson: dbDateFromJson,
  )
  final String registerDate;
  @JsonKey(name: 'nombre', defaultValue: '')
  final String name;
  @JsonKey(
    name: 'fecha_nacimiento',
    includeFromJson: true,
    includeToJson: true,
    fromJson: dbDateFromJson,
    toJson: dbDateToJson,
  )
  final String birthDate;
  @JsonKey(name: 'telefono', defaultValue: '')
  final String phone;
  @JsonKey(
    name: 'telefono_secundario',
    defaultValue: '',
  )
  final String secondaryPhone;
  @JsonKey(name: 'observaciones', defaultValue: '')
  final String observations;
  @JsonKey(
    name: 'genero',
    defaultValue: '',
    toJson: _genderToJson,
  )
  final String gender;

  PatientModel({
    this.id = '',
    required this.branch,
    this.registerDate = '',
    required this.name,
    required this.birthDate,
    required this.phone,
    this.secondaryPhone = '',
    required this.observations,
    required this.gender,
  });

  factory PatientModel.fromJson(Map<String, Object?> json) =>
      _$PatientModelFromJson(json);

  Map<String, dynamic> toJson() => _$PatientModelToJson(this);
}

// La DB solo acepta Masculino/Femenino/Otro o NULL: "" se guarda como NULL.
String? _genderToJson(String value) => value.isEmpty ? null : value;
