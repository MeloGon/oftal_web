import 'package:fpdart/fpdart.dart';
import 'package:oftal_web/core/data/datasources/remote/dashboard_remote_datasource.dart';
import 'package:oftal_web/core/domain/repositories/dashboard_repository.dart';
import 'package:oftal_web/core/errors/failures.dart';
import 'package:oftal_web/shared/models/shared_models.dart';

class DashboardRepositoryImpl implements DashboardRepository {
  final DashboardRemoteDataSource _dataSource;
  DashboardRepositoryImpl(this._dataSource);

  @override
  Future<Either<Failure, DashboardSummaryModel>> getSummary({
    String? branch,
    DashboardPeriod period = DashboardPeriod.today,
  }) async {
    try {
      return Right(
        await _dataSource.getSummary(branch: branch, period: period),
      );
    } catch (e) {
      return Left(Failure.server(e.toString()));
    }
  }

  @override
  Future<Either<Failure, List<ActivityEntry>>> getActivity({
    int limit = 8,
  }) async {
    try {
      return Right(await _dataSource.getActivity(limit: limit));
    } catch (e) {
      return Left(Failure.server(e.toString()));
    }
  }
}
