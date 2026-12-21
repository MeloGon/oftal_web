import 'package:fpdart/fpdart.dart';
import 'package:supabase_flutter/supabase_flutter.dart' show PostgrestException;
import 'package:oftal_web/core/data/datasources/remote/payment_remote_datasource.dart';
import 'package:oftal_web/core/domain/repositories/payment_repository.dart';
import 'package:oftal_web/core/errors/failures.dart';
import 'package:oftal_web/shared/models/payment_model.dart';
import 'package:oftal_web/shared/models/daily_payment_model.dart';
import 'package:oftal_web/shared/models/expense_model.dart';

class PaymentRepositoryImpl implements PaymentRepository {
  final PaymentRemoteDataSource _dataSource;
  PaymentRepositoryImpl(this._dataSource);

  @override
  Future<Either<Failure, Unit>> registerPayment({
    required String saleId,
    required double amount,
    required String date,
    required String method,
    String? notes,
  }) async {
    try {
      await _dataSource.registerPayment(
        saleId: saleId,
        amount: amount,
        date: date,
        method: method,
        notes: notes,
      );
      return const Right(unit);
    } on PostgrestException catch (e) {
      // `register_payment` valida en el servidor (p. ej. abono mayor al saldo).
      return Left(Failure.server(e.message));
    } catch (e) {
      return Left(Failure.server(e.toString()));
    }
  }

  @override
  Future<Either<Failure, List<PaymentModel>>> getPaymentsByRemision(
    String idRemision,
  ) async {
    try {
      return Right(await _dataSource.getPaymentsByRemision(idRemision));
    } catch (e) {
      return Left(Failure.server(e.toString()));
    }
  }

  @override
  Future<Either<Failure, Unit>> deletePaymentsByRemision(
    String idRemision,
  ) async {
    try {
      await _dataSource.deletePaymentsByRemision(idRemision);
      return const Right(unit);
    } catch (e) {
      return Left(Failure.server(e.toString()));
    }
  }

  @override
  Future<
    Either<
      Failure,
      ({List<DailyPaymentModel> payments, List<ExpenseModel> expenses})
    >
  >
  getPaymentsReport({
    required String from,
    required String to,
    String? branch,
  }) async {
    try {
      return Right(
        await _dataSource.getPaymentsReport(from: from, to: to, branch: branch),
      );
    } catch (e) {
      return Left(Failure.server(e.toString()));
    }
  }

  @override
  Future<Either<Failure, List<PaymentModel>>> getPaymentsByPatient(
    String patientId,
  ) async {
    try {
      return Right(await _dataSource.getPaymentsByPatient(patientId));
    } catch (e) {
      return Left(Failure.server(e.toString()));
    }
  }
}
