import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:oftal_web/core/constants/constants.dart';
import 'package:oftal_web/shared/models/shared_models.dart';

abstract class DashboardRemoteDataSource {
  Future<DashboardSummaryModel> getSummary({
    String? branch,
    DashboardPeriod period = DashboardPeriod.today,
  });
  Future<List<ActivityEntry>> getActivity({int limit = 8});
}

class DashboardRemoteDataSourceImpl implements DashboardRemoteDataSource {
  final SupabaseClient client;
  DashboardRemoteDataSourceImpl(this.client);

  /// Una sola llamada. El rol y la sucursal los lee la DB del usuario con sesión;
  /// [branch] solo lo respeta para admin (null = toda la empresa).
  @override
  Future<DashboardSummaryModel> getSummary({
    String? branch,
    DashboardPeriod period = DashboardPeriod.today,
  }) async {
    final response = await client.rpc(
      'dashboard_summary',
      params: {
        'p_branch': branch,
        'p_tz': CompanyConfig.timeZone,
        'p_period': period.value,
      },
    );
    return DashboardSummaryModel.fromJson(
      Map<String, dynamic>.from(response as Map),
    );
  }

  /// Solo admin o superior; el servidor la niega a los demás.
  @override
  Future<List<ActivityEntry>> getActivity({int limit = 8}) async {
    final response = await client.rpc(
      'dashboard_activity',
      params: {'p_limit': limit},
    );
    return [
      for (final a in response as List<dynamic>)
        ActivityEntry.fromJson(Map<String, dynamic>.from(a as Map)),
    ];
  }
}
