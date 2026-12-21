import 'package:fpdart/fpdart.dart';
import 'package:oftal_web/core/data/datasources/remote/patient_remote_datasource.dart';
import 'package:oftal_web/core/errors/failures.dart';
import 'package:oftal_web/shared/models/shared_models.dart';

abstract class PatientRepository {
  Future<Either<Failure, List<PatientModel>>> searchPatients(String query);
  Future<Either<Failure, ({List<PatientModel> items, bool hasMore})>>
  searchPatientsPage({String query = '', int offset = 0, int limit = 10});
  Future<Either<Failure, List<PatientModel>>> getLastPatients({int limit = 5});
  Future<Either<Failure, int>> countByBranch(String branch);
  Future<Either<Failure, Unit>> insertPatient(PatientModel patient);
  Future<Either<Failure, Unit>> deletePatient(String id);
  Future<Either<Failure, ({List<PatientModel> items, int total})>> searchTable({
    String query = '',
    int page = 1,
    int pageSize = 25,
    bool archived = false,
  });
  Future<Either<Failure, PatientLifecycleStatus>> resolveLifecycle(String id);
  Future<Either<Failure, String>> applyLifecycle(
    String id, {
    String? supervisorEmail,
    String? supervisorPassword,
  });
  Future<Either<Failure, Unit>> restorePatient(String id);
  Future<Either<Failure, ({PatientModel patient, bool archived})?>> getById(String id);
  Future<Either<Failure, Unit>> updatePatient(PatientModel patient);
}
