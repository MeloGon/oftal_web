import 'package:fpdart/fpdart.dart';
import 'package:oftal_web/core/errors/failures.dart';
import 'package:oftal_web/shared/models/payment_model.dart';
import 'package:oftal_web/shared/models/daily_payment_model.dart';
import 'package:oftal_web/shared/models/expense_model.dart';

abstract class PaymentRepository {
  /// Abono a una venta (`register_payment`): pago + saldo en una transacción.
  Future<Either<Failure, Unit>> registerPayment({
    required String saleId,
    required double amount,
    required String date,
    required String method,
    String? notes,
  });
  Future<Either<Failure, List<PaymentModel>>> getPaymentsByRemision(String idRemision);
  Future<Either<Failure, List<PaymentModel>>> getPaymentsByPatient(String patientId);
  Future<Either<Failure, Unit>> deletePaymentsByRemision(String idRemision);
  /// Reporte de ingresos y egresos con la sucursal decidida por el servidor.
  Future<
    Either<
      Failure,
      ({List<DailyPaymentModel> payments, List<ExpenseModel> expenses})
    >
  >
  getPaymentsReport({required String from, required String to, String? branch});
}
