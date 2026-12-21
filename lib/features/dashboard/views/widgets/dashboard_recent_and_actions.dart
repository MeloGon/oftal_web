import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:oftal_web/core/domain/module_permissions.dart';
import 'package:oftal_web/core/theme/theme.dart';
import 'package:oftal_web/features/dashboard/views/widgets/dashboard_formatters.dart';
import 'package:oftal_web/router/router_name.dart';
import 'package:oftal_web/shared/models/shared_models.dart';
import 'package:oftal_web/shared/providers/providers.dart';
import 'package:oftal_web/shared/ui/ui.dart';
import 'package:shadcn_ui/shadcn_ui.dart';

class DashboardRecentSalesCard extends StatelessWidget {
  const DashboardRecentSalesCard({super.key, required this.summary});
  final DashboardSummaryModel summary;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final fmt = DateFormat('dd/MM/yyyy');
    return SectionCard(
      title: 'Ventas recientes',
      trailing: DashboardLink('Ver todas →', onTap: () => context.go(RouterName.salesHistory)),
      child: summary.recentSales.isEmpty
          ? EmptyStateView(
              icon: LucideIcons.receipt,
              title: 'Aún no hay ventas',
              text: 'Cuando registres una venta aparecerá aquí.',
              actions: [
                ShadButton(
                  onPressed: () => context.go(RouterName.sell),
                  child: const Text('Nueva venta'),
                ),
              ],
            )
          : Column(
              children: [
                for (final (i, sale) in summary.recentSales.indexed)
                  Container(
                    padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 4),
                    decoration: BoxDecoration(
                      border: i == 0 ? null : Border(top: BorderSide(color: c.border)),
                    ),
                    child: Row(
                      spacing: 12,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                (sale.patient ?? '').isEmpty ? 'Sin paciente' : sale.patient!,
                                overflow: TextOverflow.ellipsis,
                                style: AppText.body.copyWith(
                                  fontWeight: FontWeight.w500,
                                  color: c.foreground,
                                ),
                              ),
                              Text.rich(
                                TextSpan(
                                  children: [
                                    TextSpan(text: sale.folioSale ?? '', style: AppText.code),
                                    if (sale.updatedDate != null)
                                      TextSpan(
                                        text: ' · ${fmt.format(DateTime.parse(sale.updatedDate!))}',
                                      ),
                                    if ((sale.authorName ?? '').isNotEmpty)
                                      TextSpan(text: ' · ${sale.authorName}'),
                                  ],
                                ),
                                overflow: TextOverflow.ellipsis,
                                style: AppText.caption.copyWith(color: c.mutedForeground),
                              ),
                            ],
                          ),
                        ),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          spacing: 4,
                          children: [
                            Text(
                              formatDashboardMoney(sale.total ?? 0),
                              style: AppText.body.copyWith(
                                fontWeight: FontWeight.w500,
                                color: c.foreground,
                              ),
                            ),
                            (sale.rest ?? 0) > 0
                                ? AppBadge(
                                    'Saldo ${formatDashboardMoney(sale.rest!)}',
                                    tone: BadgeTone.warning,
                                  )
                                : const AppBadge('Pagado', tone: BadgeTone.success),
                          ],
                        ),
                      ],
                    ),
                  ),
              ],
            ),
    );
  }
}

class DashboardQuickActionsCard extends ConsumerWidget {
  const DashboardQuickActionsCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final role = ref.watch(authProvider.select((s) => s.profile?.role));
    final overrides =
        ref.watch(currentModuleOverridesProvider).value ?? const <ModulePermissionOverride>[];

    Widget action(IconData icon, String label, String path, {bool primary = false}) {
      final child = Text(label);
      final leading = Icon(icon, size: 16);
      return primary
          ? ShadButton(
              mainAxisAlignment: MainAxisAlignment.start,
              leading: leading,
              onPressed: () => context.go(path),
              child: child,
            )
          : ShadButton.outline(
              mainAxisAlignment: MainAxisAlignment.start,
              leading: leading,
              onPressed: () => context.go(path),
              child: child,
            );
    }

    final buttons = <Widget>[
      if (hasModuleAccess(role, 'sell', overrides))
        action(LucideIcons.shoppingCart, 'Nueva venta', RouterName.sell, primary: true),
      if (hasModuleAccess(role, 'search_patient', overrides))
        action(LucideIcons.search, 'Buscar paciente', RouterName.searchPatient),
      if (hasModuleAccess(role, 'sales_history', overrides))
        action(LucideIcons.receipt, 'Historial de ventas', RouterName.salesHistory),
    ];

    if (buttons.isEmpty) return const SizedBox.shrink();

    return SectionCard(
      title: 'Accesos rápidos',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: AppSpace.s2,
        children: buttons,
      ),
    );
  }
}

class DashboardLowStockCard extends StatelessWidget {
  const DashboardLowStockCard({super.key, required this.summary});
  final DashboardSummaryModel summary;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final s = summary;
    final out = s.outOfStockCount;
    return SectionCard(
      title: 'Stock bajo',
      trailing: out > 0 ? AppBadge('$out ${out == 1 ? 'agotado' : 'agotados'}') : null,
      child: s.lowStock.isEmpty
          ? const EmptyStateView(
              icon: LucideIcons.scanEye,
              title: 'Stock al día',
              text: 'Ningún armazón tiene solo 1 o 2 unidades.',
            )
          : Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (final (i, item) in s.lowStock.indexed)
                  Container(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    decoration: BoxDecoration(
                      border: i == 0 ? null : Border(top: BorderSide(color: c.border)),
                    ),
                    child: Row(
                      spacing: 12,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                item.name,
                                overflow: TextOverflow.ellipsis,
                                style: AppText.body.copyWith(
                                  fontWeight: FontWeight.w500,
                                  color: c.foreground,
                                ),
                              ),
                              Text.rich(
                                TextSpan(
                                  children: [
                                    if (item.color.isNotEmpty) TextSpan(text: item.color),
                                    if (item.code.isNotEmpty) ...[
                                      const TextSpan(text: ' · '),
                                      TextSpan(text: item.code, style: AppText.code),
                                    ],
                                    if (s.scope == 'all' && item.branch.isNotEmpty)
                                      TextSpan(text: ' · ${item.branch}'),
                                  ],
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: AppText.caption.copyWith(color: c.mutedForeground),
                              ),
                            ],
                          ),
                        ),
                        AppBadge(
                          item.stock == 1 ? 'Queda 1' : 'Quedan ${item.stock}',
                          tone: item.stock <= 1 ? BadgeTone.danger : BadgeTone.warning,
                        ),
                      ],
                    ),
                  ),
                if (s.lowStockCount > s.lowStock.length)
                  Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Text(
                      'y ${s.lowStockCount - s.lowStock.length} más con 1 o 2 unidades',
                      style: AppText.caption.copyWith(color: c.mutedForeground),
                    ),
                  ),
              ],
            ),
    );
  }
}
