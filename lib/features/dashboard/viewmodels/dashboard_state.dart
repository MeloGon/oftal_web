import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:oftal_web/shared/models/shared_models.dart';

part 'dashboard_state.freezed.dart';

@freezed
abstract class DashboardState with _$DashboardState {
  const factory DashboardState({
    DashboardSummaryModel? summary,
    @Default(false) bool isLoading,
    String? errorMessage,
    @Default(DashboardPeriod.today) DashboardPeriod period,
    /// Sucursal elegida (solo admin o superior; null = todas).
    String? branch,
    @Default(<ActivityEntry>[]) List<ActivityEntry> activity,
    @Default(false) bool activityLoaded,
    String? activityError,
  }) = _DashboardState;
}
