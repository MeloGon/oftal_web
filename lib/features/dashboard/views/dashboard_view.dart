import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:oftal_web/core/theme/theme.dart';
import 'package:oftal_web/features/dashboard/viewmodels/dashboard_provider.dart';
import 'package:oftal_web/features/dashboard/views/dashboard_counter_mode.dart';
import 'package:oftal_web/features/dashboard/views/widgets/dashboard_collections_card.dart';
import 'package:oftal_web/features/dashboard/views/widgets/dashboard_header.dart';
import 'package:oftal_web/features/dashboard/views/widgets/dashboard_kpis_and_charts.dart';
import 'package:oftal_web/features/dashboard/views/widgets/dashboard_rankings_and_activity.dart';
import 'package:oftal_web/features/dashboard/views/widgets/dashboard_recent_and_actions.dart';
import 'package:oftal_web/features/sales_history/views/dialogs/register_payment_dialog.dart';
import 'package:oftal_web/shared/models/shared_models.dart';
import 'package:oftal_web/shared/providers/providers.dart';

/// Dashboard principal (S-02): orquesta Modo Mostrador, KPIs, gráficos, cobranza y actividad.
class DashboardView extends ConsumerStatefulWidget {
  const DashboardView({super.key});

  @override
  ConsumerState<DashboardView> createState() => _DashboardViewState();
}

class _DashboardViewState extends ConsumerState<DashboardView> {
  /// Qué lista del "más vendido" se ve: armazones o marcas. Solo cambia la vista.
  bool _topBrands = false;

  @override
  Widget build(BuildContext context) {
    final profile = ref.watch(authProvider.select((s) => s.profile));
    final unlocked = ref.watch(securityLockProvider.select((s) => s.unlocked));
    final isDashboardLocked = isDashboardProtectedForProfile(profile) && !unlocked;

    ref.listen<SecurityLockState>(securityLockProvider, (prev, next) {
      if (prev?.unlocked != true && next.unlocked) {
        final current = ref.read(dashboardProviderProvider);
        if (current.summary == null && !current.isLoading) {
          ref.read(dashboardProviderProvider.notifier).retry();
        }
      }
    });

    if (isDashboardLocked) {
      return DashboardCounterMode(userName: profile?.name);
    }

    final state = ref.watch(dashboardProviderProvider);
    final notifier = ref.read(dashboardProviderProvider.notifier);
    final isVendorOnly = profile?.role == 'vendedor';
    final s = state.summary;
    final wide = MediaQuery.sizeOf(context).width >= 1024;
    final padding = MediaQuery.sizeOf(context).width >= 768 ? 24.0 : 16.0;

    return SingleChildScrollView(
      padding: EdgeInsets.all(padding),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: AppSizes.contentMax),
          child: AnimatedOpacity(
            duration: const Duration(milliseconds: 140),
            opacity: state.isLoading && s != null ? 0.6 : 1,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: AppSpace.s4,
              children: [
                DashboardHeader(
                  state: state,
                  isAdmin: notifier.isAdmin,
                  showPeriodFilter: !isVendorOnly,
                ),
                if (state.errorMessage != null)
                  DashboardErrorBanner(message: state.errorMessage!, onRetry: notifier.retry),
                if (s != null) ...[
                  DashboardKpis(summary: s),
                  if (!isVendorOnly)
                    _split(
                      wide,
                      left: DashboardSalesChart(summary: s),
                      right: s.paymentMethods == null
                          ? null
                          : DashboardPaymentMethodsCard(summary: s),
                    )
                  else if (s.paymentMethods != null)
                    DashboardPaymentMethodsCard(summary: s),
                  DashboardCollectionsCard(summary: s, wide: wide, onPay: _pay),
                  _split(
                    wide,
                    left: DashboardRecentSalesCard(summary: s),
                    right: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      spacing: AppSpace.s4,
                      children: [
                        const DashboardQuickActionsCard(),
                        DashboardLowStockCard(summary: s),
                      ],
                    ),
                  ),
                  _split(
                    wide,
                    flex: (1, 1),
                    left: DashboardTopProductsCard(
                      summary: s,
                      brands: _topBrands,
                      onMode: (b) => setState(() => _topBrands = b),
                    ),
                    right: s.sellerRanking == null ? null : DashboardSellerRankingCard(summary: s),
                  ),
                  if (s.expensesMonth != null) DashboardExpensesMonthCard(summary: s),
                ] else if (state.errorMessage == null)
                  const DashboardSkeleton(),
                if (notifier.isAdmin) DashboardActivityCard(state: state),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _pay(SalesModel sale) async {
    if (await showRegisterPaymentDialog(context, sale)) {
      ref.read(dashboardProviderProvider.notifier).load();
    }
  }
}

/// Dos columnas en pantallas anchas (3/5 + 2/5 por defecto), una debajo de otra en angostas.
Widget _split(bool wide, {required Widget left, Widget? right, (int, int) flex = (3, 2)}) {
  if (right == null) return left;
  if (!wide) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpace.s4,
      children: [left, right],
    );
  }
  return IntrinsicHeight(
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpace.s4,
      children: [
        Expanded(flex: flex.$1, child: left),
        Expanded(flex: flex.$2, child: right),
      ],
    ),
  );
}
