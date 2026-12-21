import 'package:oftal_web/core/data/providers/infrastructure_providers.dart';
import 'package:oftal_web/shared/models/shared_models.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'patient_detail_provider.g.dart';

class PatientDetailState {
  const PatientDetailState({
    this.patient,
    this.archived = false,
    this.patientLoaded = false,
    this.patientError,
    this.reviews = const [],
    this.reviewsLoaded = false,
    this.sales = const [],
    this.salesTotal = 0,
    this.salesPage = 1,
    this.salesLoaded = false,
    this.payments = const [],
    this.paymentsLoaded = false,
  });

  final PatientModel? patient;
  final bool archived;
  final bool patientLoaded;
  final String? patientError;
  final List<ReviewModel> reviews;
  final bool reviewsLoaded;
  final List<SalesModel> sales;
  final int salesTotal;
  final int salesPage;
  final bool salesLoaded;
  final List<PaymentModel> payments;
  final bool paymentsLoaded;

  PatientDetailState copyWith({
    PatientModel? patient,
    bool? archived,
    bool? patientLoaded,
    String? patientError,
    List<ReviewModel>? reviews,
    bool? reviewsLoaded,
    List<SalesModel>? sales,
    int? salesTotal,
    int? salesPage,
    bool? salesLoaded,
    List<PaymentModel>? payments,
    bool? paymentsLoaded,
  }) => PatientDetailState(
    patient: patient ?? this.patient,
    archived: archived ?? this.archived,
    patientLoaded: patientLoaded ?? this.patientLoaded,
    patientError: patientError ?? this.patientError,
    reviews: reviews ?? this.reviews,
    reviewsLoaded: reviewsLoaded ?? this.reviewsLoaded,
    sales: sales ?? this.sales,
    salesTotal: salesTotal ?? this.salesTotal,
    salesPage: salesPage ?? this.salesPage,
    salesLoaded: salesLoaded ?? this.salesLoaded,
    payments: payments ?? this.payments,
    paymentsLoaded: paymentsLoaded ?? this.paymentsLoaded,
  );
}

/// Ficha del paciente (= `PatientDetailStore` de Angular): datos, medidas, ventas
/// (paginadas de 10) y pagos. Un provider por paciente (`family`).
@riverpod
class PatientDetail extends _$PatientDetail {
  static const salesPageSize = 10;

  @override
  PatientDetailState build(String id) {
    Future.microtask(loadAll);
    return const PatientDetailState();
  }

  Future<void> loadAll() async {
    await Future.wait([loadPatient(), loadReviews(), loadSales(), loadPayments()]);
  }

  Future<void> loadPatient() async {
    final result = await ref.read(patientRepositoryProvider).getById(id);
    if (!ref.mounted) return;
    result.fold(
      (f) => state = state.copyWith(patientLoaded: true, patientError: f.message),
      (r) => state = r == null
          ? PatientDetailState(patientLoaded: true, reviews: state.reviews, reviewsLoaded: state.reviewsLoaded)
          : state.copyWith(patient: r.patient, archived: r.archived, patientLoaded: true),
    );
  }

  Future<void> loadReviews() async {
    final result = await ref.read(reviewRepositoryProvider).getReviewsByPatient(id);
    if (!ref.mounted) return;
    result.fold(
      (_) => state = state.copyWith(reviewsLoaded: true),
      (reviews) => state = state.copyWith(reviews: reviews, reviewsLoaded: true),
    );
  }

  Future<void> loadSales([int? page]) async {
    final p = page ?? state.salesPage;
    final result = await ref
        .read(saleRepositoryProvider)
        .getSalesByPatient(id, page: p, pageSize: salesPageSize);
    if (!ref.mounted) return;
    result.fold(
      (_) => state = state.copyWith(salesLoaded: true),
      (r) => state = state.copyWith(sales: r.items, salesTotal: r.total, salesPage: p, salesLoaded: true),
    );
  }

  Future<void> loadPayments() async {
    final result = await ref.read(paymentRepositoryProvider).getPaymentsByPatient(id);
    if (!ref.mounted) return;
    result.fold(
      (_) => state = state.copyWith(paymentsLoaded: true),
      (payments) => state = state.copyWith(payments: payments, paymentsLoaded: true),
    );
  }

  /// Devuelve el mensaje de error, o null si se eliminó.
  Future<String?> deleteReview(String reviewId) async {
    final result = await ref.read(reviewRepositoryProvider).deleteReview(reviewId);
    return result.fold((f) => f.message, (_) {
      loadReviews();
      return null;
    });
  }
}
