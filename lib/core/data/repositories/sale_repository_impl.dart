import 'package:fpdart/fpdart.dart';
import 'package:supabase_flutter/supabase_flutter.dart' show PostgrestException;
import 'package:oftal_web/core/data/datasources/remote/sale_remote_datasource.dart';
import 'package:oftal_web/core/domain/repositories/sale_repository.dart';
import 'package:oftal_web/core/errors/failures.dart';
import 'package:oftal_web/shared/models/shared_models.dart';

class SaleRepositoryImpl implements SaleRepository {
  final SaleRemoteDataSource _dataSource;
  SaleRepositoryImpl(this._dataSource);

  @override
  Future<Either<Failure, List<SalesModel>>> getSalesByDateRange(
    String from,
    String to,
  ) async {
    try {
      return Right(await _dataSource.getSalesByDateRange(from, to));
    } catch (e) {
      return Left(Failure.server(e.toString()));
    }
  }

  @override
  Future<Either<Failure, ({List<SalesModel> items, bool hasMore})>> getSalesPage({
    String? filter,
    String? query,
    bool isDate = false,
    bool onlyPending = false,
    int offset = 0,
    int limit = 20,
  }) async {
    try {
      return Right(
        await _dataSource.getSalesPage(
          filter: filter,
          query: query,
          isDate: isDate,
          onlyPending: onlyPending,
          offset: offset,
          limit: limit,
        ),
      );
    } catch (e) {
      return Left(Failure.server(e.toString()));
    }
  }

  @override
  Future<Either<Failure, List<SalesModel>>> getRecentSales({
    int limit = 20,
    bool onlyPending = false,
  }) async {
    try {
      return Right(
        await _dataSource.getRecentSales(limit: limit, onlyPending: onlyPending),
      );
    } catch (e) {
      return Left(Failure.server(e.toString()));
    }
  }

  @override
  Future<Either<Failure, int>> countSalesToday({
    required String authorName,
  }) async {
    try {
      return Right(
        await _dataSource.countSalesToday(authorName: authorName),
      );
    } catch (e) {
      return Left(Failure.server(e.toString()));
    }
  }

  @override
  Future<Either<Failure, int>> countPatientsByBranch({
    required String branch,
  }) async {
    try {
      return Right(
        await _dataSource.countPatientsByBranch(branch: branch),
      );
    } catch (e) {
      return Left(Failure.server(e.toString()));
    }
  }

  @override
  Future<Either<Failure, List<String>>> getSalesDatesInRange({
    required String branch,
    required String from,
    required String to,
  }) async {
    try {
      return Right(
        await _dataSource.getSalesDatesInRange(
          branch: branch,
          from: from,
          to: to,
        ),
      );
    } catch (e) {
      return Left(Failure.server(e.toString()));
    }
  }

  @override
  Future<Either<Failure, List<SalesDetailsModel>>> getSaleDetails(
    String saleId,
  ) async {
    try {
      return Right(await _dataSource.getSaleDetails(saleId));
    } catch (e) {
      return Left(Failure.server(e.toString()));
    }
  }

  @override
  Future<Either<Failure, SalesModel>> createSale({
    required SalesModel sale,
    required List<SalesDetailsModel> items,
    String? discountReason,
    String? paymentMethod,
  }) async {
    try {
      return Right(
        await _dataSource.createSale(
          sale: sale,
          items: items,
          discountReason: discountReason,
          paymentMethod: paymentMethod,
        ),
      );
    } on PostgrestException catch (e) {
      // `create_sale` valida en el servidor y responde con un mensaje para el usuario.
      return Left(Failure.server(e.message));
    } catch (e) {
      return Left(Failure.server(e.toString()));
    }
  }

  @override
  Future<Either<Failure, Unit>> deleteSale(
    String saleId, {
    String? supervisorEmail,
    String? supervisorPassword,
  }) async {
    try {
      await _dataSource.deleteSale(
        saleId,
        supervisorEmail: supervisorEmail,
        supervisorPassword: supervisorPassword,
      );
      return const Right(unit);
    } catch (e) {
      return Left(Failure.server(e.toString().replaceFirst(RegExp(r'^Exception: '), '')));
    }
  }

  @override
  Future<Either<Failure, List<({String name, int salesCount})>>> listSellers() async {
    try {
      return Right(await _dataSource.listSellers());
    } catch (e) {
      return Left(Failure.server(e.toString()));
    }
  }

  @override
  Future<Either<Failure, Unit>> updateSaleDate(
    String saleId,
    String date,
  ) async {
    try {
      await _dataSource.updateSaleDate(saleId, date);
      return const Right(unit);
    } catch (e) {
      return Left(Failure.server(e.toString()));
    }
  }

  @override
  Future<Either<Failure, ({List<SalesModel> items, int total})>> getSalesByPatient(
    String patientId, {
    int page = 1,
    int pageSize = 10,
  }) async {
    try {
      return Right(
        await _dataSource.getSalesByPatient(patientId, page: page, pageSize: pageSize),
      );
    } catch (e) {
      return Left(Failure.server(e.toString()));
    }
  }

  @override
  Future<Either<Failure, ({List<SalesModel> items, int total})>> searchTable({
    String query = '',
    String? branch,
    String? seller,
    String? date,
    String status = 'all',
    int page = 1,
    int pageSize = 25,
  }) async {
    try {
      return Right(
        await _dataSource.searchTable(
          query: query,
          branch: branch,
          seller: seller,
          date: date,
          status: status,
          page: page,
          pageSize: pageSize,
        ),
      );
    } catch (e) {
      return Left(Failure.server(e.toString()));
    }
  }

  @override
  Future<Either<Failure, ({int all, int balance, int paid})>> countByStatus({
    String query = '',
    String? branch,
    String? seller,
    String? date,
  }) async {
    try {
      return Right(await _dataSource.countByStatus(query: query, branch: branch, seller: seller, date: date));
    } catch (e) {
      return Left(Failure.server(e.toString()));
    }
  }
}
