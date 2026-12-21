import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:oftal_web/shared/models/payment_model.dart';
import 'package:oftal_web/shared/models/daily_payment_model.dart';
import 'package:oftal_web/shared/models/expense_model.dart';

abstract class PaymentRemoteDataSource {
  Future<void> registerPayment({
    required String saleId,
    required double amount,
    required String date,
    required String method,
    String? notes,
  });
  Future<List<PaymentModel>> getPaymentsByRemision(String idRemision);
  Future<List<PaymentModel>> getPaymentsByPatient(String patientId);
  Future<void> deletePaymentsByRemision(String idRemision);
  Future<({List<DailyPaymentModel> payments, List<ExpenseModel> expenses})>
  getPaymentsReport({
    required String from,
    required String to,
    String? branch,
  });
}

class PaymentRemoteDataSourceImpl implements PaymentRemoteDataSource {
  final SupabaseClient client;
  PaymentRemoteDataSourceImpl(this.client);

  /// Una sola llamada: la DB inserta el abono y actualiza `a_cuenta`/`resta` con la
  /// venta bloqueada, y rechaza un abono mayor al saldo.
  @override
  Future<void> registerPayment({
    required String saleId,
    required double amount,
    required String date,
    required String method,
    String? notes,
  }) async {
    await client.rpc(
      'register_payment',
      params: {
        'p_sale_id': saleId,
        'p_amount': amount,
        'p_date': date,
        'p_method': method,
        'p_notes': notes,
      },
    );
  }

  @override
  Future<List<PaymentModel>> getPaymentsByRemision(String idRemision) async {
    final response = await client
        .from('pagos')
        .select('*, perfiles(nombre)')
        .eq('id_remision', idRemision)
        .order('fecha_pago', ascending: true);
    return response.map((json) => PaymentModel.fromJson(json)).toList();
  }

  /// Pagos de todas las ventas del paciente. `ventas!inner` hace que el filtro por
  /// `paciente_id` de la venta embebida de verdad filtre (mismo truco que Angular).
  @override
  Future<List<PaymentModel>> getPaymentsByPatient(String patientId) async {
    final response = await client
        .from('pagos')
        .select('*, perfiles(nombre), ventas!inner(paciente_id)')
        .eq('ventas.paciente_id', patientId)
        .order('fecha_pago', ascending: false)
        .order('id', ascending: false);
    return response.map((json) => PaymentModel.fromJson(json)).toList();
  }

  @override
  Future<void> deletePaymentsByRemision(String idRemision) async {
    await client.from('pagos').delete().eq('id_remision', idRemision);
  }

  /// `payments_report` decide la sucursal en el servidor: el supervisor solo ve la
  /// suya aunque pida otra, el vendedor es rechazado y admin elige ([branch] null =
  /// todas). Pagos y egresos llegan juntos, cada pago ya con su venta.
  @override
  Future<({List<DailyPaymentModel> payments, List<ExpenseModel> expenses})>
  getPaymentsReport({
    required String from,
    required String to,
    String? branch,
  }) async {
    final response = Map<String, dynamic>.from(
      await client.rpc(
            'payments_report',
            params: {'p_from': from, 'p_to': to, 'p_branch': branch},
          )
          as Map,
    );
    final payments = [
      for (final p in (response['payments'] as List<dynamic>? ?? []))
        DailyPaymentModel(
          id: (p['id'] as num?)?.toInt(),
          idRemision: p['sale_id'] as String,
          monto: (p['amount'] as num).toDouble(),
          fechaPago: p['date'] as String? ?? '',
          metodoPago: p['payment_method'] as String?,
          notas: p['notes'] as String?,
          paymentType: p['type'] as String? ?? 'abono_saldo',
          paciente: p['patient_name'] as String?,
          folioRemision: p['folio'] as String?,
          sucursal: p['branch'] as String?,
          totalVenta: (p['sale_total'] as num?)?.toDouble(),
          saldoPendiente: (p['sale_rest'] as num?)?.toDouble(),
        ),
    ];
    final expenses = [
      for (final e in (response['expenses'] as List<dynamic>? ?? []))
        ExpenseModel(
          id: e['id'] as String?,
          fecha: e['date'] as String? ?? '',
          categoriaId: (e['category_id'] as num?)?.toInt(),
          categoriaNombre: e['category_name'] as String?,
          categoriaColor: e['category_color'] as String?,
          descripcion: e['description'] as String? ?? '',
          monto: (e['amount'] as num).toDouble(),
          metodoPago: e['payment_method'] as String? ?? 'efectivo',
          comprobante: e['receipt'] as String?,
          sucursal: e['branch'] as String?,
          registradoPor: e['registered_by'] as String?,
          notas: e['notes'] as String?,
        ),
    ];
    return (payments: payments, expenses: expenses);
  }
}
