import 'package:fpdart/fpdart.dart';
import 'package:oftal_web/core/data/datasources/remote/mount_remote_datasource.dart';
import 'package:oftal_web/core/domain/repositories/mount_repository.dart';
import 'package:oftal_web/core/errors/failures.dart';
import 'package:oftal_web/shared/models/shared_models.dart';

class MountRepositoryImpl implements MountRepository {
  final MountRemoteDataSource _dataSource;
  MountRepositoryImpl(this._dataSource);

  @override
  Future<Either<Failure, List<MountModel>>> searchMounts(String query) async {
    try {
      return Right(await _dataSource.searchMounts(query));
    } catch (e) {
      return Left(Failure.server(e.toString()));
    }
  }

  @override
  Future<Either<Failure, ({List<MountModel> items, bool hasMore})>> fetchPage({
    required int offset,
    required int limit,
  }) async {
    try {
      return Right(
        await _dataSource.fetchPage(offset: offset, limit: limit),
      );
    } catch (e) {
      return Left(Failure.server(e.toString()));
    }
  }

  @override
  Future<Either<Failure, MountModel>> insertMount(MountModel mount) async {
    try {
      return Right(await _dataSource.insertMount(mount));
    } catch (e) {
      return Left(Failure.server(e.toString()));
    }
  }

  @override
  Future<Either<Failure, Unit>> updateMount(MountModel mount) async {
    try {
      await _dataSource.updateMount(mount);
      return const Right(unit);
    } catch (e) {
      return Left(Failure.server(e.toString()));
    }
  }

  @override
  Future<Either<Failure, String>> deleteMount(String id) async {
    try {
      return Right(await _dataSource.deleteMount(id));
    } catch (e) {
      return Left(Failure.server(e.toString()));
    }
  }

  @override
  Future<Either<Failure, Unit>> incrementStock(String id) async {
    try {
      await _dataSource.incrementStock(id);
      return const Right(unit);
    } catch (e) {
      return Left(Failure.server(e.toString()));
    }
  }

  @override
  Future<Either<Failure, ({List<MountModel> items, int total})>> searchForSale({
    String query = '',
    String? branch,
    int page = 1,
    int pageSize = 10,
  }) async {
    try {
      return Right(
        await _dataSource.searchForSale(query: query, branch: branch, page: page, pageSize: pageSize),
      );
    } catch (e) {
      return Left(Failure.server(e.toString()));
    }
  }

  @override
  Future<Either<Failure, ({List<MountModel> items, int total})>> listInventory({
    String query = '',
    String? branch,
    String stock = 'all',
    int page = 1,
    int pageSize = 25,
  }) async {
    try {
      return Right(await _dataSource.listInventory(query: query, branch: branch, stock: stock, page: page, pageSize: pageSize));
    } catch (e) {
      return Left(Failure.server(e.toString()));
    }
  }

  @override
  Future<Either<Failure, ({int all, int low, int out})>> countByStock({String query = '', String? branch}) async {
    try {
      return Right(await _dataSource.countByStock(query: query, branch: branch));
    } catch (e) {
      return Left(Failure.server(e.toString()));
    }
  }
}
