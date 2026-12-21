import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:oftal_web/shared/models/audit_log_model.dart';
import 'package:oftal_web/shared/utils/escape_like.dart';

typedef AppFeature = ({String key, bool value, String description});
typedef TeamVendor = ({String id, String name, String branch, bool canChangeDate});

/// Funcionalidades: interruptores de `app_config` (admin+), permiso de cambiar fecha por
/// vendedor y la regla de descuentos por sucursal. El servidor revisa el alcance de cada
/// rol (un supervisor solo ve y cambia lo de su sucursal).
class SettingsRemoteDataSource {
  SettingsRemoteDataSource(this.client);
  final SupabaseClient client;

  Future<List<AppFeature>> listFeatures() async {
    final rows = await client.from('app_config').select('key, value, description').order('key', ascending: true);
    return [
      for (final r in rows)
        (key: r['key'] as String, value: r['value'] == 'true', description: r['description'] as String? ?? ''),
    ];
  }

  Future<void> setFeature(String key, bool value) async {
    final rows = await client.from('app_config').update({'value': '$value'}).eq('key', key).select('key');
    if (rows.isEmpty) throw Exception('No tienes permiso para cambiar esta función.');
  }

  Future<List<TeamVendor>> listTeamVendors() async {
    final rows = await client.rpc('list_team_vendors') as List<dynamic>;
    return [
      for (final r in rows)
        (
          id: r['id'] as String,
          name: r['nombre'] as String? ?? '',
          branch: r['sucursal'] as String? ?? '',
          canChangeDate: r['puedeCambiarFecha'] as bool? ?? false,
        ),
    ];
  }

  Future<void> setVendorChangeDate(String vendorId, bool value) =>
      client.rpc('set_vendor_change_date_permission', params: {'p_vendor_id': vendorId, 'p_value': value});

  Future<List<String>> branchesRequiringDiscountAuth() async {
    final rows = await client.from('sucursal_config').select('sucursal, descuento_requiere_autorizacion');
    return [for (final r in rows) if (r['descuento_requiere_autorizacion'] == true) r['sucursal'] as String];
  }

  Future<void> setBranchDiscountAuth(String branch, bool value) =>
      client.rpc('set_branch_discount_auth', params: {'p_sucursal': branch, 'p_value': value});

  /// Actualiza las banderas de protección con contraseña de la cuenta actual (auditado).
  Future<void> setMySecurityLock({
    required bool protectSettings,
    required bool protectDashboard,
  }) => client.rpc(
    'set_my_security_lock',
    params: {
      'p_protect_settings': protectSettings,
      'p_protect_dashboard': protectDashboard,
    },
  );

  /// Auditoría: acción, entidad, id o correo; de la más reciente a la más antigua.
  Future<({List<AuditLogModel> items, int total})> searchAudit({String query = '', int page = 1, int pageSize = 25}) async {
    var q = client.from('audit_logs').select('id, action, entity, entity_id, user_email, detail, created_at');
    final text = query.trim();
    if (text.isNotEmpty) {
      final e = escapeLikeInOr(text);
      q = q.or('action.ilike.%$e%,entity.ilike.%$e%,entity_id.ilike.%$e%,user_email.ilike.%$e%');
    }
    final from = (page - 1) * pageSize;
    final r = await q.order('created_at', ascending: false).range(from, from + pageSize - 1).count(CountOption.exact);
    return (items: r.data.map(AuditLogModel.fromJson).toList(), total: r.count);
  }

  /// Total, fecha más antigua y cuántas filas borrará el cron (> 3 meses).
  Future<({int total, DateTime? oldest, int pendingCleanup})> auditStats() async {
    final rows = await client.rpc('audit_logs_stats') as List<dynamic>;
    final r = rows.isEmpty ? const <String, dynamic>{} : Map<String, dynamic>.from(rows.first as Map);
    return (
      total: (r['total'] as num?)?.toInt() ?? 0,
      oldest: r['oldest'] == null ? null : DateTime.tryParse(r['oldest'] as String)?.toLocal(),
      pendingCleanup: (r['pending_cleanup'] as num?)?.toInt() ?? 0,
    );
  }
}
