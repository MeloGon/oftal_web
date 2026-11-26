import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:oftal_web/shared/models/shared_models.dart';

part 'search_patient_state.freezed.dart';

@freezed
abstract class SearchPatientState with _$SearchPatientState {
  const factory SearchPatientState({
    @Default(false) bool isLoading,
    @Default('') String errorMessage,
    @Default([]) List<PatientModel> patients,
    SnackbarConfigModel? snackbarConfig,
    @Default([]) List<ReviewModel> reviews,
    @Default(false) bool isAddViewMeasureDialogOpen,
    @Default(false) bool isEditDialogOpen,
    PatientModel? patientToEdit,
    /// Página actual, desde 1.
    @Default(1) int page,
    @Default(25) int pageSize,
    @Default(0) int total,
    /// Falso hasta la primera respuesta: distingue "cargando" de "sin resultados".
    @Default(false) bool loaded,
    /// Viendo los pacientes archivados (solo admin+).
    @Default(false) bool archived,
    /// Texto de la última búsqueda hecha (para el estado vacío).
    @Default('') String query,
    @Default('') String patientName,
    // Paciente de los diálogos de medidas (agregar / ver).
    PatientModel? measurePatient,
  }) = _SearchPatientState;
}
