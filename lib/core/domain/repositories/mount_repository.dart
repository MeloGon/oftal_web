import 'package:fpdart/fpdart.dart';
import 'package:oftal_web/core/errors/failures.dart';
import 'package:oftal_web/shared/models/shared_models.dart';

abstract class MountRepository {
  Future<Either<Failure, List<MountModel>>> searchMounts(String query);
  Future<Either<Failure, ({List<MountModel> items, bool hasMore})>> fetchPage({
    required int offset,
    required int limit,
  });
  Future<Either<Failure, MountModel>> insertMount(MountModel mount);
  Future<Either<Failure, Unit>> updateMount(MountModel mount);
  /// Borra si nunca se vendió; si ya se vendió, lo archiva (lo decide la DB).
  Future<Either<Failure, String>> deleteMount(String id);
  Future<Either<Failure, Unit>> incrementStock(String id);
  Future<Either<Failure, ({List<MountModel> items, int total})>> listInventory({
    String query = '',
    String? branch,
    String stock = 'all',
    int page = 1,
    int pageSize = 25,
  });
  Future<Either<Failure, ({int all, int low, int out})>> countByStock({String query = '', String? branch});
  Future<Either<Failure, ({List<MountModel> items, int total})>> searchForSale({
    String query = '',
    String? branch,
    int page = 1,
    int pageSize = 10,
  });
}
