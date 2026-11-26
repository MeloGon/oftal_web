import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:oftal_web/shared/models/shared_models.dart';

class ReviewFormControllers {
  final reasonConsult = TextEditingController();
  final clinicHistory = TextEditingController();
  final odEsf = TextEditingController();
  final odCil = TextEditingController();
  final odEje = TextEditingController();
  final odAv = TextEditingController();
  final oiEsf = TextEditingController();
  final oiCil = TextEditingController();
  final oiEje = TextEditingController();
  final oiAv = TextEditingController();
  final add = TextEditingController();
  final observationReview = TextEditingController();
  final dip = TextEditingController();
  final odCbLc = TextEditingController();
  final odDiamLc = TextEditingController();
  final oiCbLc = TextEditingController();
  final oiDiamLc = TextEditingController();
  final graduationType = TextEditingController();
  final avSinRxOdLejos = TextEditingController();
  final avSinRxOiLejos = TextEditingController();
  final cvOdLejos = TextEditingController();
  final cvOiLejos = TextEditingController();
  final avSinRxOdCerca = TextEditingController();
  final avSinRxOiCerca = TextEditingController();
  final avConRxOdCerca = TextEditingController();
  final avConRxOiCerca = TextEditingController();
  final optometricDiagnosis = TextEditingController();
  final dateConsult = TextEditingController();
  DateTime selectedConsultDate = DateTime.now();

  void updateConsultDate(DateTime date) {
    selectedConsultDate = date;
    dateConsult.text = DateFormat('dd-MM-yyyy').format(date);
  }

  /// Carga una medida existente (diálogo "Editar medida").
  void fill(ReviewModel r) {
    for (final (c, v) in [
      (reasonConsult, r.reasonConsult),
      (clinicHistory, r.clinicHistory),
      (odEsf, r.odEsf),
      (odCil, r.odCil),
      (odEje, r.odEje),
      (odAv, r.odAv),
      (oiEsf, r.oiEsf),
      (oiCil, r.oiCil),
      (oiEje, r.oiEje),
      (oiAv, r.oiAv),
      (add, r.add),
      (observationReview, r.observation),
      (dip, r.dip),
      (odCbLc, r.odCbLc),
      (odDiamLc, r.odDiamLc),
      (oiCbLc, r.oiCbLc),
      (oiDiamLc, r.oiDiamLc),
      (graduationType, r.graduationType),
      (avSinRxOdLejos, r.avSinRxOdLejos),
      (avSinRxOiLejos, r.avSinRxOiLejos),
      (cvOdLejos, r.cvOdLejos),
      (cvOiLejos, r.cvOiLejos),
      (avSinRxOdCerca, r.avSinRxOdCerca),
      (avSinRxOiCerca, r.avSinRxOiCerca),
      (avConRxOdCerca, r.avConRxOdCerca),
      (avConRxOiCerca, r.avConRxOiCerca),
      (optometricDiagnosis, r.optometricDiagnosis),
    ]) {
      c.text = v ?? '';
    }
  }

  /// Todos los campos de la medida sobre [base] (paciente, sucursal y fecha vienen de ahí).
  ReviewModel applyTo(ReviewModel base) => base.copyWith(
    reasonConsult: reasonConsult.text.trim(),
    clinicHistory: clinicHistory.text.trim(),
    odEsf: odEsf.text.trim(),
    odCil: odCil.text.trim(),
    odEje: odEje.text.trim(),
    odAv: odAv.text.trim(),
    oiEsf: oiEsf.text.trim(),
    oiCil: oiCil.text.trim(),
    oiEje: oiEje.text.trim(),
    oiAv: oiAv.text.trim(),
    add: add.text.trim(),
    observation: observationReview.text.trim(),
    dip: dip.text.trim(),
    odCbLc: odCbLc.text.trim(),
    odDiamLc: odDiamLc.text.trim(),
    oiCbLc: oiCbLc.text.trim(),
    oiDiamLc: oiDiamLc.text.trim(),
    graduationType: graduationType.text.trim(),
    avSinRxOdLejos: avSinRxOdLejos.text.trim(),
    avSinRxOiLejos: avSinRxOiLejos.text.trim(),
    cvOdLejos: cvOdLejos.text.trim(),
    cvOiLejos: cvOiLejos.text.trim(),
    avSinRxOdCerca: avSinRxOdCerca.text.trim(),
    avSinRxOiCerca: avSinRxOiCerca.text.trim(),
    avConRxOdCerca: avConRxOdCerca.text.trim(),
    avConRxOiCerca: avConRxOiCerca.text.trim(),
    optometricDiagnosis: optometricDiagnosis.text.trim(),
  );

  void clearAll() {
    for (final c in _all) {
      c.clear();
    }
    selectedConsultDate = DateTime.now();
  }

  List<TextEditingController> get _all => [
    reasonConsult,
    clinicHistory,
    odEsf,
    odCil,
    odEje,
    odAv,
    oiEsf,
    oiCil,
    oiEje,
    oiAv,
    add,
    observationReview,
    dip,
    odCbLc,
    odDiamLc,
    oiCbLc,
    oiDiamLc,
    graduationType,
    avSinRxOdLejos,
    avSinRxOiLejos,
    cvOdLejos,
    cvOiLejos,
    avSinRxOdCerca,
    avSinRxOiCerca,
    avConRxOdCerca,
    avConRxOiCerca,
    optometricDiagnosis,
    dateConsult,
  ];

  void dispose() {
    for (final c in _all) {
      c.dispose();
    }
  }
}

final reviewFormControllersProvider =
    Provider.autoDispose<ReviewFormControllers>((ref) {
      final c = ReviewFormControllers();
      ref.onDispose(c.dispose);
      return c;
    });
