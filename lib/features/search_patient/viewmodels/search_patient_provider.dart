import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:oftal_web/core/data/providers/infrastructure_providers.dart';
import 'package:oftal_web/core/enums/enums.dart';
import 'package:oftal_web/features/search_patient/viewmodels/review_form_controllers.dart';
import 'package:oftal_web/features/search_patient/viewmodels/search_patient_state.dart';
import 'package:oftal_web/shared/models/shared_models.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'search_patient_provider.g.dart';

@riverpod
class SearchPatient extends _$SearchPatient {
  final searchController = TextEditingController();
  bool get searchIsEmpty => searchController.text.isEmpty;

  @override
  SearchPatientState build() {
    Future.microtask(getPatients);
    ref.onDispose(() {
      searchController.dispose();
    });
    return const SearchPatientState();
  }

  Future<void> getPatients() async {
    state = state.copyWith(isLoading: true);
    final result = await ref
        .read(patientRepositoryProvider)
        .searchTable(
          query: state.query,
          page: state.page,
          pageSize: state.pageSize,
          archived: state.archived,
        );
    result.fold(
      (failure) => state = state.copyWith(
        errorMessage: failure.message,
        snackbarConfig: SnackbarConfigModel(
          title: 'Error',
          type: SnackbarEnum.error,
        ),
        isLoading: false,
        loaded: true,
      ),
      (data) {
        // Si se borró el último de la página, vuelve a la anterior.
        final lastPage = (data.total / state.pageSize).ceil();
        if (data.items.isEmpty && state.page > 1 && state.page > lastPage) {
          state = state.copyWith(page: lastPage < 1 ? 1 : lastPage);
          getPatients();
          return;
        }
        state = state.copyWith(
          patients: data.items,
          total: data.total,
          isLoading: false,
          loaded: true,
        );
      },
    );
  }

  /// Nueva búsqueda desde la primera página.
  void search() {
    state = state.copyWith(page: 1, query: searchController.text.trim());
    getPatients();
  }

  void clearSearch() {
    searchController.clear();
    search();
  }

  void goToPage(int page) {
    state = state.copyWith(page: page);
    getPatients();
  }

  void changePageSize(int size) {
    state = state.copyWith(pageSize: size, page: 1);
    getPatients();
  }

  void toggleArchived() {
    state = state.copyWith(archived: !state.archived, page: 1);
    getPatients();
  }

  /// Guarda una medida nueva de [state.measurePatient] con fecha [date]. Devuelve el error o null.
  Future<String?> createReview(
    ReviewFormControllers form,
    DateTime date,
  ) async {
    final patient = state.measurePatient;
    if (patient == null) return 'Elige un paciente.';
    final review = form.applyTo(
      ReviewModel(
        patientId: patient.id,
        patientName: patient.name,
        branchName: patient.branch,
        date: DateFormat('dd-MM-yyyy').format(date),
      ),
    );
    final result = await ref
        .read(reviewRepositoryProvider)
        .insertReview(review);
    return result.fold((f) => f.message, (_) => null);
  }

  /// Deja listo el paciente de "Agregar medida" sin abrir el diálogo desde aquí
  /// (lo abre quien llama, p. ej. la ficha del paciente).
  void prepareMeasure(PatientModel patient) {
    state = state.copyWith(patientName: patient.name, measurePatient: patient);
  }

  void openAddViewMeasureDialog(PatientModel patient) {
    state = state.copyWith(
      isAddViewMeasureDialogOpen: true,
      patientName: patient.name,
      measurePatient: patient,
    );
  }

  void closeAddViewMeasureDialog() {
    state = state.copyWith(
      isAddViewMeasureDialogOpen: false,
      patientName: '',
      measurePatient: null,
    );
  }

  void clearErrorMessage() {
    state = state.copyWith(errorMessage: '', snackbarConfig: null);
  }

  void openEditDialog(PatientModel patient) {
    state = state.copyWith(isEditDialogOpen: true, patientToEdit: patient);
  }

  void closeEditDialog() {
    state = state.copyWith(isEditDialogOpen: false, patientToEdit: null);
  }

  /// Guarda los cambios de una medida. Devuelve el error o null.
  Future<String?> saveReview(ReviewModel review) async {
    final result = await ref
        .read(reviewRepositoryProvider)
        .updateReview(review);
    return result.fold((f) => f.message, (_) => null);
  }

  Future<void> deletePatient(String id) async {
    state = state.copyWith(isLoading: true);
    final result = await ref.read(patientRepositoryProvider).deletePatient(id);
    result.fold(
      (failure) => state = state.copyWith(
        errorMessage: failure.message,
        snackbarConfig: SnackbarConfigModel(
          title: 'Error',
          type: SnackbarEnum.error,
        ),
        isLoading: false,
      ),
      (_) {
        getPatients();
        state = state.copyWith(
          errorMessage: 'Paciente eliminado correctamente',
          snackbarConfig: SnackbarConfigModel(
            title: 'Aviso',
            type: SnackbarEnum.success,
          ),
          isLoading: false,
        );
      },
    );
  }

  void clearIsLoading() {
    state = state.copyWith(isLoading: false);
  }
}
