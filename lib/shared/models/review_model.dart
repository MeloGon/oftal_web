import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:oftal_web/shared/utils/db_date.dart';

part 'review_model.freezed.dart';
part 'review_model.g.dart';

/// Columnas que se piden de `revisiones` (dev). Los ids como texto: en web un bigint
/// grande pierde dígitos.
const reviewColumns =
    'id:id::text, paciente_id:paciente_id::text, paciente_nombre, sucursal, fecha, '
    'motivo_consulta, historia_clinica, tipo_graduacion, diagnostico_optometrico, '
    'od_esf, od_cil, od_eje, od_av, oi_esf, oi_cil, oi_eje, oi_av, '
    'adicion, dip, od_cb_lc, od_diam_lc, oi_cb_lc, oi_diam_lc, '
    'av_sin_rx_od_lejos, av_sin_rx_oi_lejos, cv_od_lejos, cv_oi_lejos, '
    'av_sin_rx_od_cerca, av_sin_rx_oi_cerca, av_con_rx_od_cerca, av_con_rx_oi_cerca, '
    'observaciones';

@freezed
@JsonSerializable()
class ReviewModel with _$ReviewModel {
  // Lo asigna la secuencia de la DB: nunca se manda al insertar.
  @JsonKey(name: 'id', includeFromJson: true, includeToJson: false)
  final String idReview;
  // FK a `pacientes.id`, como texto (mismo motivo que `PatientModel.id`).
  @JsonKey(name: 'paciente_id', includeFromJson: true, includeToJson: true)
  final String? patientId;
  @JsonKey(name: 'paciente_nombre', includeFromJson: true, includeToJson: true)
  final String? patientName;
  @JsonKey(
    name: 'fecha',
    includeFromJson: true,
    includeToJson: true,
    fromJson: _dateFromJson,
    toJson: _dateToJson,
  )
  final String? date;
  @JsonKey(
    name: 'motivo_consulta',
    includeFromJson: true,
    includeToJson: true,
    includeIfNull: true,
  )
  final String? reasonConsult;
  @JsonKey(name: 'historia_clinica', includeFromJson: true, includeToJson: true)
  final String? clinicHistory;
  @JsonKey(name: 'od_esf', includeFromJson: true, includeToJson: true)
  final String? odEsf;
  @JsonKey(name: 'od_cil', includeFromJson: true, includeToJson: true)
  final String? odCil;
  @JsonKey(name: 'od_eje', includeFromJson: true, includeToJson: true)
  final String? odEje;
  @JsonKey(name: 'od_av', includeFromJson: true, includeToJson: true)
  final String? odAv;
  @JsonKey(name: 'oi_esf', includeFromJson: true, includeToJson: true)
  final String? oiEsf;
  @JsonKey(name: 'oi_cil', includeFromJson: true, includeToJson: true)
  final String? oiCil;
  @JsonKey(name: 'oi_eje', includeFromJson: true, includeToJson: true)
  final String? oiEje;
  @JsonKey(name: 'oi_av', includeFromJson: true, includeToJson: true)
  final String? oiAv;
  @JsonKey(name: 'adicion', includeFromJson: true, includeToJson: true)
  final String? add;
  @JsonKey(name: 'observaciones', includeFromJson: true, includeToJson: true)
  final String? observation;
  @JsonKey(name: 'dip', includeFromJson: true, includeToJson: true)
  final String? dip;
  @JsonKey(name: 'sucursal', includeFromJson: true, includeToJson: true)
  final String? branchName;
  @JsonKey(name: 'od_cb_lc', includeFromJson: true, includeToJson: true)
  final String? odCbLc;
  @JsonKey(name: 'od_diam_lc', includeFromJson: true, includeToJson: true)
  final String? odDiamLc;
  @JsonKey(name: 'oi_cb_lc', includeFromJson: true, includeToJson: true)
  final String? oiCbLc;
  @JsonKey(name: 'oi_diam_lc', includeFromJson: true, includeToJson: true)
  final String? oiDiamLc;
  @JsonKey(
    name: 'tipo_graduacion',
    includeFromJson: true,
    includeToJson: true,
  )
  final String? graduationType;
  @JsonKey(
    name: 'av_sin_rx_od_lejos',
    includeFromJson: true,
    includeToJson: true,
  )
  final String? avSinRxOdLejos;
  @JsonKey(
    name: 'av_sin_rx_oi_lejos',
    includeFromJson: true,
    includeToJson: true,
  )
  final String? avSinRxOiLejos;
  @JsonKey(name: 'cv_od_lejos', includeFromJson: true, includeToJson: true)
  final String? cvOdLejos;
  @JsonKey(name: 'cv_oi_lejos', includeFromJson: true, includeToJson: true)
  final String? cvOiLejos;
  @JsonKey(
    name: 'av_sin_rx_od_cerca',
    includeFromJson: true,
    includeToJson: true,
  )
  final String? avSinRxOdCerca;
  @JsonKey(
    name: 'av_sin_rx_oi_cerca',
    includeFromJson: true,
    includeToJson: true,
  )
  final String? avSinRxOiCerca;
  @JsonKey(
    name: 'av_con_rx_od_cerca',
    includeFromJson: true,
    includeToJson: true,
  )
  final String? avConRxOdCerca;
  @JsonKey(
    name: 'av_con_rx_oi_cerca',
    includeFromJson: true,
    includeToJson: true,
  )
  final String? avConRxOiCerca;
  @JsonKey(
    name: 'diagnostico_optometrico',
    includeFromJson: true,
    includeToJson: true,
  )
  final String? optometricDiagnosis;

  ReviewModel({
    this.idReview = '',
    this.patientId,
    this.patientName,
    this.date,
    this.reasonConsult,
    this.clinicHistory,
    this.odEsf,
    this.odCil,
    this.odEje,
    this.odAv,
    this.oiEsf,
    this.oiCil,
    this.oiEje,
    this.oiAv,
    this.add,
    this.observation,
    this.dip,
    this.branchName,
    this.odCbLc,
    this.odDiamLc,
    this.oiCbLc,
    this.oiDiamLc,
    this.graduationType,
    this.avSinRxOdLejos,
    this.avSinRxOiLejos,
    this.cvOdLejos,
    this.cvOiLejos,
    this.avSinRxOdCerca,
    this.avSinRxOiCerca,
    this.avConRxOdCerca,
    this.avConRxOiCerca,
    this.optometricDiagnosis,
  });

  factory ReviewModel.fromJson(Map<String, Object?> json) =>
      _$ReviewModelFromJson(json);

  Map<String, dynamic> toJson() => _$ReviewModelToJson(this);
}

String? _dateFromJson(Object? value) =>
    value == null ? null : dbDateFromJson(value);

String? _dateToJson(String? value) =>
    value == null ? null : dbDateToJson(value);
