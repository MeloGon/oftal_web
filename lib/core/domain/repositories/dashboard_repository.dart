import 'package:fpdart/fpdart.dart';
import 'package:oftal_web/core/errors/failures.dart';
import 'package:oftal_web/shared/models/shared_models.dart';

abstract class DashboardRepository {
  Future<Either<Failure, DashboardSummaryModel>> getSummary({
    String? branch,
    DashboardPeriod period = DashboardPeriod.today,
  });
  Future<Either<Failure, List<ActivityEntry>>> getActivity({int limit = 8});
}
