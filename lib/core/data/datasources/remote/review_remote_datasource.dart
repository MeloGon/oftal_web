import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:oftal_web/shared/models/shared_models.dart';

abstract class ReviewRemoteDataSource {
  Future<List<ReviewModel>> getReviewsByPatient(String patientId);
  Future<void> insertReview(ReviewModel review);
  Future<void> updateReview(ReviewModel review);
  Future<void> deleteReview(String id);
}

class ReviewRemoteDataSourceImpl implements ReviewRemoteDataSource {
  final SupabaseClient client;
  ReviewRemoteDataSourceImpl(this.client);

  /// Por `paciente_id`, no por nombre: con `ilike` salían las de otros pacientes con
  /// nombre parecido.
  @override
  Future<List<ReviewModel>> getReviewsByPatient(String patientId) async {
    final response = await client
        .from('revisiones')
        .select(reviewColumns)
        .eq('paciente_id', patientId)
        .order('fecha', ascending: false)
        .order('id', ascending: false);
    return response.map((json) => ReviewModel.fromJson(json)).toList();
  }

  @override
  Future<void> insertReview(ReviewModel review) async {
    // Sin id: lo asigna la secuencia. La DB exige paciente_id en revisiones nuevas.
    await client.from('revisiones').insert(review.toJson());
  }

  /// Solo las medidas: paciente, sucursal y fecha no se editan.
  @override
  Future<void> updateReview(ReviewModel review) async {
    // .select() devuelve las filas cambiadas: si RLS lo impide no hay error, solo 0 filas.
    final rows = await client
        .from('revisiones')
        .update({
          'motivo_consulta': review.reasonConsult,
          'historia_clinica': review.clinicHistory,
          'od_esf': review.odEsf,
          'od_cil': review.odCil,
          'od_eje': review.odEje,
          'od_av': review.odAv,
          'oi_esf': review.oiEsf,
          'oi_cil': review.oiCil,
          'oi_eje': review.oiEje,
          'oi_av': review.oiAv,
          'adicion': review.add,
          'observaciones': review.observation,
          'dip': review.dip,
          'od_cb_lc': review.odCbLc,
          'od_diam_lc': review.odDiamLc,
          'oi_cb_lc': review.oiCbLc,
          'oi_diam_lc': review.oiDiamLc,
          'tipo_graduacion': review.graduationType,
          'av_sin_rx_od_lejos': review.avSinRxOdLejos,
          'av_sin_rx_oi_lejos': review.avSinRxOiLejos,
          'cv_od_lejos': review.cvOdLejos,
          'cv_oi_lejos': review.cvOiLejos,
          'av_sin_rx_od_cerca': review.avSinRxOdCerca,
          'av_sin_rx_oi_cerca': review.avSinRxOiCerca,
          'av_con_rx_od_cerca': review.avConRxOdCerca,
          'av_con_rx_oi_cerca': review.avConRxOiCerca,
          'diagnostico_optometrico': review.optometricDiagnosis,
        })
        .eq('id', review.idReview)
        .select('id');
    if (rows.isEmpty) {
      throw Exception(
        'La medida ya no existe o no tienes permiso para editarla.',
      );
    }
  }

  @override
  Future<void> deleteReview(String id) async {
    final rows = await client.from('revisiones').delete().eq('id', id).select('id');
    if (rows.isEmpty) {
      throw Exception('La medida ya no existe o no tienes permiso para eliminarla.');
    }
  }
}
