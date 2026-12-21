import 'package:fpdart/fpdart.dart';
import 'package:oftal_web/core/errors/failures.dart';
import 'package:oftal_web/shared/models/shared_models.dart';

abstract class SaleRepository {
  Future<Either<Failure, List<SalesModel>>> getSalesByDateRange(
    String from,
    String to,
  );
  Future<Either<Failure, ({List<SalesModel> items, bool hasMore})>> getSalesPage({
    String? filter,
    String? query,
    bool isDate = false,
    bool onlyPending = false,
    int offset = 0,
    int limit = 20,
  });
  Future<Either<Failure, List<SalesModel>>> getRecentSales({
    int limit = 20,
    bool onlyPending = false,
  });
  Future<Either<Failure, int>> countSalesToday({required String authorName});
  Future<Either<Failure, int>> countPatientsByBranch({required String branch});
  Future<Either<Failure, List<SalesDetailsModel>>> getSaleDetails(
    String saleId,
  );

  /// Crea venta + líneas + stock + pago inicial en una transacción (`create_sale`).
  /// Devuelve la venta con el id y folio que asignó la DB.
  Future<Either<Failure, SalesModel>> createSale({
    required SalesModel sale,
    required List<SalesDetailsModel> items,
    String? discountReason,
    String? paymentMethod,
  });

  /// Elimina la venta en una transacción del servidor (Edge Function `delete-sale`).
  /// Supervisor+ directo; un vendedor manda las credenciales de un supervisor.
  Future<Either<Failure, Unit>> deleteSale(
    String saleId, {
    String? supervisorEmail,
    String? supervisorPassword,
  });

  /// Vendedores con ventas en la empresa (para el filtro de Historial).
  Future<Either<Failure, List<({String name, int salesCount})>>> listSellers();
  Future<Either<Failure, List<String>>> getSalesDatesInRange({
    required String branch,
    required String from,
    required String to,
  });
  Future<Either<Failure, Unit>> updateSaleDate(String saleId, String date);
  Future<Either<Failure, ({List<SalesModel> items, int total})>> searchTable({
    String query = '',
    String? branch,
    String? seller,
    String? date,
    String status = 'all',
    int page = 1,
    int pageSize = 25,
  });
  Future<Either<Failure, ({int all, int balance, int paid})>> countByStatus({
    String query = '',
    String? branch,
    String? seller,
    String? date,
  });
  Future<Either<Failure, ({List<SalesModel> items, int total})>> getSalesByPatient(
    String patientId, {
    int page = 1,
    int pageSize = 10,
  });
}
