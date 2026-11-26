import 'package:fpdart/fpdart.dart';
import 'package:oftal_web/core/errors/failures.dart';
import 'package:oftal_web/shared/models/shared_models.dart';

abstract class ResinRepository {
  Future<Either<Failure, List<ResinModel>>> searchResins(String query);
  Future<Either<Failure, ({List<ResinModel> items, bool hasMore})>> fetchPage({
    required int offset,
    required int limit,
  });
  Future<Either<Failure, ResinModel>> insertResin(ResinModel resin);
  Future<Either<Failure, Unit>> updateResin(ResinModel resin);
  Future<Either<Failure, String>> deleteResin(int id);
  Future<Either<Failure, ({List<ResinModel> items, int total})>> listInventory({
    String query = '',
    String stock = 'all',
    int page = 1,
    int pageSize = 25,
  });
  Future<Either<Failure, ({int all, int low, int out})>> countByStock({String query = ''});
  Future<Either<Failure, ({List<ResinModel> items, int total})>> searchPage({
    String query = '',
    int page = 1,
    int pageSize = 10,
  });
}
