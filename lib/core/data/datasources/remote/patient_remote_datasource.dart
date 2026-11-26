import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:oftal_web/shared/models/shared_models.dart';
import 'package:oftal_web/shared/utils/escape_like.dart';

/// Nivel del paciente según su historial: none (borrar), reviews (borrar con medidas;
/// un vendedor necesita supervisor) o sales (solo archivar, admin+).
typedef PatientLifecycleStatus = ({String tier, int reviewCount, int saleCount});

abstract class PatientRemoteDataSource {
  Future<List<PatientModel>> searchPatients(String query);
  Future<({List<PatientModel> items, bool hasMore})> searchPatientsPage({
    String query = '',
    int offset = 0,
    int limit = 10,
  });
  Future<List<PatientModel>> getLastPatients({int limit = 5});
  /// Página [page] (desde 1) con el total, como la tabla de Angular.
  Future<({List<PatientModel> items, int total})> searchTable({
    String query = '',
    int page = 1,
    int pageSize = 25,
    bool archived = false,
  });
  Future<PatientLifecycleStatus> resolveLifecycle(String id);
  /// Devuelve 'deleted' o 'archived'.
  Future<String> applyLifecycle(
    String id, {
    String? supervisorEmail,
    String? supervisorPassword,
  });
  Future<void> restorePatient(String id);
  /// Incluye archivados (la ficha muestra la etiqueta "Archivado"). Null si no existe.
  Future<({PatientModel patient, bool archived})?> getById(String id);
  Future<int> countByBranch(String branch);
  Future<void> insertPatient(PatientModel patient);
  Future<void> deletePatient(String id);
  Future<void> updatePatient(PatientModel patient);
}

class PatientRemoteDataSourceImpl implements PatientRemoteDataSource {
  final SupabaseClient client;
  PatientRemoteDataSourceImpl(this.client);

  /// Pacientes activos: los archivados no salen en búsquedas ni en Vender.
  PostgrestFilterBuilder<List<Map<String, dynamic>>> _activePatients() =>
      client.from('pacientes').select(patientColumns).isFilter('archivado_en', null);

  /// Cada palabra debe aparecer en el nombre, en cualquier orden:
  /// "garcia juan" encuentra "JUAN GARCIA".
  PostgrestFilterBuilder<List<Map<String, dynamic>>> _byName(
    PostgrestFilterBuilder<List<Map<String, dynamic>>> q,
    String query,
  ) {
    for (final word in query.split(RegExp(r'\s+')).where((w) => w.isNotEmpty)) {
      q = q.ilike('nombre', '%${escapeLike(word)}%');
    }
    return q;
  }

  @override
  Future<List<PatientModel>> searchPatients(String query) async {
    final response = await _byName(_activePatients(), query)
        .order('fecha_registro', ascending: false)
        .limit(50);
    return response.map((json) => PatientModel.fromJson(json)).toList();
  }

  @override
  Future<({List<PatientModel> items, bool hasMore})> searchPatientsPage({
    String query = '',
    int offset = 0,
    int limit = 10,
  }) async {
    final response = await _byName(_activePatients(), query)
        .order('fecha_registro', ascending: false)
        // Desempate estable: sin él, dos pacientes del mismo día saltan entre páginas.
        .order('id', ascending: false)
        .range(offset, offset + limit);
    final rows = response.map((json) => PatientModel.fromJson(json)).toList();
    final hasMore = rows.length > limit;
    return (
      items: hasMore ? rows.sublist(0, limit) : rows,
      hasMore: hasMore,
    );
  }

  @override
  Future<({List<PatientModel> items, int total})> searchTable({
    String query = '',
    int page = 1,
    int pageSize = 25,
    bool archived = false,
  }) async {
    var q = client.from('pacientes').select(patientColumns);
    q = archived ? q.not('archivado_en', 'is', null) : q.isFilter('archivado_en', null);
    final from = (page - 1) * pageSize;
    final response = await _byName(q, query)
        .order('fecha_registro', ascending: false)
        .order('id', ascending: false)
        .range(from, from + pageSize - 1)
        .count(CountOption.exact);
    return (
      items: response.data.map((json) => PatientModel.fromJson(json)).toList(),
      total: response.count,
    );
  }

  @override
  Future<({PatientModel patient, bool archived})?> getById(String id) async {
    final row = await client
        .from('pacientes')
        .select('$patientColumns, archivado_en')
        .eq('id', id)
        .maybeSingle();
    if (row == null) return null;
    return (patient: PatientModel.fromJson(row), archived: row['archivado_en'] != null);
  }

  @override
  Future<PatientLifecycleStatus> resolveLifecycle(String id) async {
    final data = await _lifecycle({'action': 'resolve', 'patientId': id});
    return (
      tier: data['tier'] as String? ?? 'none',
      reviewCount: (data['reviewCount'] as num?)?.toInt() ?? 0,
      saleCount: (data['saleCount'] as num?)?.toInt() ?? 0,
    );
  }

  @override
  Future<String> applyLifecycle(
    String id, {
    String? supervisorEmail,
    String? supervisorPassword,
  }) async {
    final data = await _lifecycle({
      'action': 'apply',
      'patientId': id,
      'supervisorEmail': ?supervisorEmail,
      'supervisorPassword': ?supervisorPassword,
    });
    return data['result'] as String? ?? 'deleted';
  }

  @override
  Future<void> restorePatient(String id) async {
    await _lifecycle({'action': 'restore', 'patientId': id});
  }

  /// El Edge Function `patients-lifecycle` (service role) es el único que puede borrar,
  /// archivar o restaurar; responde `{ error: "mensaje" }` cuando algo sale mal.
  Future<Map<String, dynamic>> _lifecycle(Map<String, Object?> body) async {
    try {
      final response = await client.functions.invoke('patients-lifecycle', body: body);
      final data = response.data;
      return data is Map ? Map<String, dynamic>.from(data) : const {};
    } on FunctionException catch (e) {
      final details = e.details;
      if (details is Map && details['error'] is String) {
        throw Exception(details['error']);
      }
      rethrow;
    }
  }

  @override
  Future<List<PatientModel>> getLastPatients({int limit = 5}) async {
    final response = await _activePatients()
        .order('fecha_registro', ascending: false)
        .order('id', ascending: false)
        .limit(limit);
    return response.map((json) => PatientModel.fromJson(json)).toList();
  }

  @override
  Future<int> countByBranch(String branch) async {
    final response = await client
        .from('pacientes')
        .select('id')
        .eq('sucursal', branch)
        .isFilter('archivado_en', null)
        .count();
    return response.count;
  }

  @override
  Future<void> insertPatient(PatientModel patient) async {
    // Sin id ni fecha_registro: la secuencia y el valor por defecto de la DB los asignan.
    await client.from('pacientes').insert(patient.toJson());
  }

  /// Ya no se borra directo (la DB lo prohíbe): el servidor decide si borra o archiva.
  @override
  Future<void> deletePatient(String id) => applyLifecycle(id);

  @override
  Future<void> updatePatient(PatientModel patient) async {
    // .select() devuelve las filas cambiadas: si RLS lo impide no hay error, solo 0 filas.
    final rows = await client
        .from('pacientes')
        .update(patient.toJson())
        .eq('id', patient.id)
        .select('id');
    if (rows.isEmpty) {
      throw Exception(
        'El paciente ya no existe o no tienes permiso para editarlo.',
      );
    }
  }
}
