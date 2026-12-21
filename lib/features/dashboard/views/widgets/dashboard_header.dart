import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:oftal_web/core/theme/theme.dart';
import 'package:oftal_web/features/dashboard/viewmodels/dashboard_provider.dart';
import 'package:oftal_web/features/dashboard/viewmodels/dashboard_state.dart';
import 'package:oftal_web/shared/models/shared_models.dart';
import 'package:oftal_web/shared/providers/providers.dart';
import 'package:oftal_web/shared/ui/ui.dart';
import 'package:shadcn_ui/shadcn_ui.dart';

class DashboardHeader extends ConsumerWidget {
  const DashboardHeader({
    super.key,
    required this.state,
    required this.isAdmin,
    this.showPeriodFilter = true,
  });

  final DashboardState state;
  final bool isAdmin;
  final bool showPeriodFilter;

  /// "Buenos días" (5–11 h) / "Buenas tardes" (12–18 h) / "Buenas noches", hora de Lima.
  String _greeting(String? fullName) {
    final hour = DateTime.now().toUtc().subtract(const Duration(hours: 5)).hour;
    final hello = hour >= 5 && hour < 12
        ? 'Buenos días'
        : hour >= 12 && hour < 19
        ? 'Buenas tardes'
        : 'Buenas noches';
    final name = (fullName ?? '').trim().split(RegExp(r'\s+')).first;
    return name.isEmpty ? hello : '$hello, $name';
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colors;
    final notifier = ref.read(dashboardProviderProvider.notifier);
    final userName = ref.watch(authProvider.select((s) => s.profile?.name));
    return Wrap(
      alignment: WrapAlignment.spaceBetween,
      crossAxisAlignment: WrapCrossAlignment.end,
      spacing: 12,
      runSpacing: 12,
      children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(_greeting(userName), style: AppText.heading.copyWith(color: c.foreground)),
            Text(
              state.summary?.scopeLabel ?? 'Cargando tu resumen…',
              style: AppText.bodySm.copyWith(color: c.mutedForeground),
            ),
          ],
        ),
        Wrap(
          spacing: 12,
          runSpacing: 12,
          crossAxisAlignment: WrapCrossAlignment.end,
          children: [
            if (showPeriodFilter)
              Segmented<DashboardPeriod>(
                options: [for (final p in DashboardPeriod.values) (p, p.label)],
                value: state.period,
                onChanged: notifier.setPeriod,
              )
            else
              const Padding(
                padding: EdgeInsets.only(bottom: 4),
                child: AppBadge('Resumen de hoy'),
              ),
            // Filtro de sucursal: solo admin o superior (el servidor lo ignora para los demás).
            if (isAdmin)
              SizedBox(
                width: 208,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: 6,
                  children: [
                    Text('Sucursal', style: AppText.label.copyWith(color: c.foreground)),
                    ShadSelect<String>(
                      minWidth: 208,
                      initialValue: state.branch ?? '',
                      selectedOptionBuilder: (context, v) => Text(v.isEmpty ? 'Todas' : v),
                      onChanged: (v) => notifier.setBranch(v == null || v.isEmpty ? null : v),
                      options: [
                        const ShadOption(value: '', child: Text('Todas')),
                        for (final b in ref.watch(branchNamesProvider))
                          ShadOption(value: b, child: Text(b)),
                      ],
                    ),
                  ],
                ),
              ),
          ],
        ),
      ],
    );
  }
}

class DashboardErrorBanner extends StatelessWidget {
  const DashboardErrorBanner({super.key, required this.message, required this.onRetry});
  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Container(
      padding: const EdgeInsets.all(AppSpace.s4),
      decoration: BoxDecoration(
        color: c.dangerSubtle,
        border: Border.all(color: c.danger),
        borderRadius: AppRadius.lg,
      ),
      child: Row(
        spacing: 12,
        children: [
          Icon(LucideIcons.triangleAlert, size: 18, color: c.dangerSubtleForeground),
          Expanded(
            child: Text(message, style: AppText.bodySm.copyWith(color: c.dangerSubtleForeground)),
          ),
          ShadButton.outline(
            height: 32,
            onPressed: onRetry,
            leading: const Icon(LucideIcons.refreshCw, size: 14),
            child: const Text('Reintentar'),
          ),
        ],
      ),
    );
  }
}

class DashboardSkeleton extends StatelessWidget {
  const DashboardSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    return Column(
      spacing: AppSpace.s4,
      children: [
        Row(
          spacing: 12,
          children: [
            for (var i = 0; i < 4; i++)
              const Expanded(
                child: SectionCard(
                  padding: EdgeInsets.all(AppSpace.s5),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Skeleton(width: 112, height: 12),
                      SizedBox(height: 16),
                      Skeleton(width: 144, height: 28),
                      SizedBox(height: 8),
                      Skeleton(width: 96, height: 12),
                    ],
                  ),
                ),
              ),
          ],
        ),
        const SectionCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Skeleton(width: 224, height: 16),
              SizedBox(height: 16),
              Skeleton(height: 176),
            ],
          ),
        ),
      ],
    );
  }
}
