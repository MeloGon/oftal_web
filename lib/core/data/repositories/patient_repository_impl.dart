import 'package:fpdart/fpdart.dart';
import 'package:oftal_web/core/data/datasources/remote/patient_remote_datasource.dart';
import 'package:oftal_web/core/domain/repositories/patient_repository.dart';
import 'package:oftal_web/core/errors/failures.dart';
import 'package:oftal_web/shared/models/shared_models.dart';

class PatientRepositoryImpl implements PatientRepository {
  final PatientRemoteDataSource _dataSource;
  PatientRepositoryImpl(this._dataSource);

  @override
  Future<Either<Failure, List<PatientModel>>> searchPatients(
    String query,
  ) async {
    try {
      return Right(await _dataSource.searchPatients(query));
    } catch (e) {
      return Left(Failure.server(e.toString()));
    }
  }

  @override
  Future<Either<Failure, ({List<PatientModel> items, bool hasMore})>>
  searchPatientsPage({String query = '', int offset = 0, int limit = 10}) async {
    try {
      return Right(
        await _dataSource.searchPatientsPage(
          query: query,
          offset: offset,
          limit: limit,
        ),
      );
    } catch (e) {
      return Left(Failure.server(e.toString()));
    }
  }

  @override
  Future<Either<Failure, List<PatientModel>>> getLastPatients({
    int limit = 5,
  }) async {
    try {
      return Right(await _dataSource.getLastPatients(limit: limit));
    } catch (e) {
      return Left(Failure.server(e.toString()));
    }
  }

  @override
  Future<Either<Failure, int>> countByBranch(String branch) async {
    try {
      return Right(await _dataSource.countByBranch(branch));
    } catch (e) {
      return Left(Failure.server(e.toString()));
    }
  }

  @override
  Future<Either<Failure, Unit>> insertPatient(PatientModel patient) async {
    try {
      await _dataSource.insertPatient(patient);
      return const Right(unit);
    } catch (e) {
      return Left(Failure.server(e.toString()));
    }
  }

  @override
  Future<Either<Failure, Unit>> deletePatient(String id) async {
    try {
      await _dataSource.deletePatient(id);
      return const Right(unit);
    } catch (e) {
      return Left(Failure.server(e.toString()));
    }
  }

  @override
  Future<Either<Failure, Unit>> updatePatient(PatientModel patient) async {
    try {
      await _dataSource.updatePatient(patient);
      return const Right(unit);
    } catch (e) {
      return Left(Failure.server(e.toString()));
    }
  }

  /// Quita el "Exception: " que agrega `toString()` a los mensajes del servidor.
  Failure _fail(Object e) =>
      Failure.server(e.toString().replaceFirst(RegExp(r'^Exception: '), ''));

  @override
  Future<Either<Failure, ({List<PatientModel> items, int total})>> searchTable({
    String query = '',
    int page = 1,
    int pageSize = 25,
    bool archived = false,
  }) async {
    try {
      return Right(
        await _dataSource.searchTable(
          query: query,
          page: page,
          pageSize: pageSize,
          archived: archived,
        ),
      );
    } catch (e) {
      return Left(_fail(e));
    }
  }

  @override
  Future<Either<Failure, PatientLifecycleStatus>> resolveLifecycle(
    String id,
  ) async {
    try {
      return Right(await _dataSource.resolveLifecycle(id));
    } catch (e) {
      return Left(_fail(e));
    }
  }

  @override
  Future<Either<Failure, String>> applyLifecycle(
    String id, {
    String? supervisorEmail,
    String? supervisorPassword,
  }) async {
    try {
      return Right(
        await _dataSource.applyLifecycle(
          id,
          supervisorEmail: supervisorEmail,
          supervisorPassword: supervisorPassword,
        ),
      );
    } catch (e) {
      return Left(_fail(e));
    }
  }

  @override
  Future<Either<Failure, Unit>> restorePatient(String id) async {
    try {
      await _dataSource.restorePatient(id);
      return const Right(unit);
    } catch (e) {
      return Left(_fail(e));
    }
  }

  @override
  Future<Either<Failure, ({PatientModel patient, bool archived})?>> getById(
    String id,
  ) async {
    try {
      return Right(await _dataSource.getById(id));
    } catch (e) {
      return Left(_fail(e));
    }
  }
}
