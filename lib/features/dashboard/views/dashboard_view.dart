import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:oftal_web/core/domain/module_permissions.dart';
import 'package:oftal_web/core/enums/enums.dart';
import 'package:oftal_web/core/theme/theme.dart';
import 'package:oftal_web/features/dashboard/viewmodels/dashboard_provider.dart';
import 'package:oftal_web/features/dashboard/viewmodels/dashboard_state.dart';
import 'package:oftal_web/features/dashboard/views/dashboard_counter_mode.dart';
import 'package:oftal_web/features/sales_history/views/dialogs/register_payment_dialog.dart';
import 'package:oftal_web/router/router_name.dart';
import 'package:oftal_web/shared/extensions/extensions.dart';
import 'package:oftal_web/shared/models/shared_models.dart';
import 'package:oftal_web/shared/providers/providers.dart';
import 'package:oftal_web/shared/ui/ui.dart';
import 'package:shadcn_ui/shadcn_ui.dart';

String _money(double n) => n.toCurrency();
String _sales(int n) => '$n ${n == 1 ? 'venta' : 'ventas'}';

/// Dashboard (S-02), igual que `dashboard.page.html` de Angular.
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
    final isDashboardLocked =
        isDashboardProtectedForProfile(profile) && !unlocked;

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
          // Al cambiar de periodo o sucursal el resumen anterior se atenúa hasta que llega el nuevo.
          child: AnimatedOpacity(
            duration: const Duration(milliseconds: 140),
            opacity: state.isLoading && s != null ? 0.6 : 1,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: AppSpace.s4,
              children: [
                _Header(
                  state: state,
                  isAdmin: notifier.isAdmin,
                  showPeriodFilter: !isVendorOnly,
                ),
                if (state.errorMessage != null)
                  _ErrorBanner(message: state.errorMessage!, onRetry: notifier.retry),
                if (s != null) ...[
                  _Kpis(s: s),
                  if (!isVendorOnly)
                    _split(
                      wide,
                      left: _SalesChart(s: s),
                      right: s.paymentMethods == null ? null : _PaymentMethods(s: s),
                    )
                  else if (s.paymentMethods != null)
                    _PaymentMethods(s: s),
                  _Collections(s: s, wide: wide, onPay: _pay),
                  _split(
                    wide,
                    left: _RecentSales(s: s),
                    right: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      spacing: AppSpace.s4,
                      children: [const _QuickActions(), _LowStock(s: s)],
                    ),
                  ),
                  _split(
                    wide,
                    flex: (1, 1),
                    left: _TopProducts(
                      s: s,
                      brands: _topBrands,
                      onMode: (b) => setState(() => _topBrands = b),
                    ),
                    right: s.sellerRanking == null ? null : _SellerRanking(s: s),
                  ),
                  if (s.expensesMonth != null) _ExpensesMonth(s: s),
                ] else if (state.errorMessage == null)
                  const _Loading(),
                if (notifier.isAdmin) _Activity(state: state),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _pay(SalesModel sale) async {
    // Cambian la cobranza, el saldo por cobrar y los ingresos.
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

// ─── Encabezado ───────────────────────────────────────────────

class _Header extends ConsumerWidget {
  const _Header({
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

class _ErrorBanner extends StatelessWidget {
  const _ErrorBanner({required this.message, required this.onRetry});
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

// ─── KPIs ─────────────────────────────────────────────────────

class _Kpis extends StatelessWidget {
  const _Kpis({required this.s});
  final DashboardSummaryModel s;

  @override
  Widget build(BuildContext context) {
    final p = s.period;
    final cards = <Widget>[
      StatCard(
        label: 'Mis ventas',
        value: _money(s.mySales.total),
        icon: LucideIcons.shoppingCart,
        caption: '${_sales(s.mySales.count)} a tu nombre ${p.noun}',
        showVariation: true,
        variation: s.mySales.variation,
        compareLabel: p.compareLabel,
        series: s.mySales.series,
      ),
      if (s.income != null)
        StatCard(
          label: 'Ingresos',
          value: _money(s.income!.total),
          icon: LucideIcons.handCoins,
          tone: StatTone.success,
          caption: 'Pagos cobrados ${p.noun}',
          showVariation: true,
          variation: s.income!.variation,
          compareLabel: p.compareLabel,
          series: s.income!.series,
        ),
      // Fotos de hoy: no cambian con el periodo, así que no llevan variación.
      StatCard(
        label: 'Saldo por cobrar',
        value: _money(s.receivable),
        icon: LucideIcons.receipt,
        tone: StatTone.warning,
        caption: 'En las ventas que ves aquí',
      ),
      StatCard(
        label: 'Pacientes',
        value: '${s.patients}',
        icon: LucideIcons.users,
        tone: StatTone.info,
        caption: s.scope == 'all' && s.branch == null
            ? 'En todas las sucursales'
            : 'En la sucursal',
      ),
    ];
    // = grid auto-fit minmax(220px, 1fr): tantas columnas como quepan, mismo ancho.
    return LayoutBuilder(
      builder: (context, box) {
        const gap = 12.0;
        final cols = ((box.maxWidth + gap) / (220 + gap)).floor().clamp(1, cards.length);
        final rows = <Widget>[];
        for (var i = 0; i < cards.length; i += cols) {
          final slice = cards.sublist(i, (i + cols).clamp(0, cards.length));
          rows.add(
            IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: gap,
                children: [
                  for (final card in slice) Expanded(child: card),
                  for (var k = slice.length; k < cols; k++) const Expanded(child: SizedBox()),
                ],
              ),
            ),
          );
        }
        return Column(spacing: gap, children: rows);
      },
    );
  }
}

// ─── Ventas por día y métodos de pago ─────────────────────────

class _SalesChart extends StatelessWidget {
  const _SalesChart({required this.s});
  final DashboardSummaryModel s;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final days = s.salesByDay;
    final count = days.fold(0, (a, d) => a + d.count);
    final total = days.fold(0.0, (a, d) => a + d.total);
    final dayFmt = DateFormat('EEE d', 'es');
    final bars = [
      for (final (i, d) in days.indexed)
        (
          label: i == days.length - 1
              ? 'Hoy'
              : days.length > 7
              ? '${int.parse(d.date.substring(8))}'
              : dayFmt.format(DateTime.parse(d.date)).replaceAll('.', ''),
          value: d.total,
        ),
    ];
    return SectionCard(
      title: s.period == DashboardPeriod.month ? 'Ventas del mes' : 'Ventas de los últimos 7 días',
      trailing: Text(
        '${_sales(count)} · ${_money(total)}',
        style: AppText.bodySm.copyWith(color: c.mutedForeground),
      ),
      child: BarChart(data: bars, format: _money),
    );
  }
}

class _PaymentMethods extends StatelessWidget {
  const _PaymentMethods({required this.s});
  final DashboardSummaryModel s;

  @override
  Widget build(BuildContext context) {
    final methods = s.paymentMethods!;
    String label(String m) => PaymentMethodEnum.values
        .firstWhere((e) => e.value == m, orElse: () => PaymentMethodEnum.otro)
        .label;
    return SectionCard(
      title: 'Métodos de pago ${s.period.of}',
      child: methods.isEmpty
          ? EmptyStateView(
              icon: LucideIcons.handCoins,
              title: 'Sin pagos ${s.period.noun}',
              text: 'Aquí verás cómo te pagan cuando se cobre.',
            )
          : DonutChart(
              format: _money,
              slices: [for (final m in methods) (label: label(m.label), value: m.total, color: null)],
            ),
    );
  }
}

// ─── Cobranza ─────────────────────────────────────────────────

class _Collections extends StatelessWidget {
  const _Collections({required this.s, required this.wide, required this.onPay});
  final DashboardSummaryModel s;
  final bool wide;
  final ValueChanged<SalesModel> onPay;

  static String _ageLabel(int? days) => days == null
      ? 'Sin fecha'
      : days == 0
      ? 'Hoy'
      : days == 1
      ? '1 día'
      : '$days días';

  static BadgeTone _ageTone(int? days) => days == null || days > 30
      ? BadgeTone.danger
      : days > 7
      ? BadgeTone.warning
      : BadgeTone.success;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    if (s.collectionsCount == 0) {
      return const SectionCard(
        title: 'Cobranza',
        child: EmptyStateView(
          icon: LucideIcons.receipt,
          title: 'Sin saldos por cobrar',
          text: 'Todas las ventas que ves aquí están pagadas.',
        ),
      );
    }
    final meta = {
      'recent': ('0 a 7 días', c.success),
      'mid': ('8 a 30 días', c.warning),
      'old': ('Más de 30 días', c.danger),
    };
    int pct(double t) => s.collectionsTotal > 0 ? (t / s.collectionsTotal * 100).round() : 0;

    final buckets = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpace.s4,
      children: [
        // Barra apilada: qué parte del saldo es reciente y cuál es antigua.
        ClipRRect(
          borderRadius: AppRadius.full,
          child: Container(
            height: 10,
            color: c.muted,
            child: Row(
              children: [
                for (final b in s.buckets)
                  if (b.total > 0)
                    Expanded(
                      flex: (b.total * 100).round().clamp(1, 1 << 30),
                      child: Container(color: meta[b.key]?.$2),
                    ),
              ],
            ),
          ),
        ),
        for (final b in s.buckets)
          Row(
            spacing: 12,
            children: [
              Container(
                width: 10,
                height: 10,
                decoration: BoxDecoration(color: meta[b.key]?.$2, shape: BoxShape.circle),
              ),
              Expanded(
                child: Text.rich(
                  TextSpan(
                    text: meta[b.key]?.$1 ?? b.key,
                    children: [
                      TextSpan(
                        text: ' · ${_sales(b.count)}',
                        style: TextStyle(color: c.mutedForeground),
                      ),
                    ],
                  ),
                  style: AppText.bodySm.copyWith(color: c.foreground),
                ),
              ),
              Text('${pct(b.total)}%', style: AppText.bodySm.copyWith(color: c.mutedForeground)),
              SizedBox(
                width: 96,
                child: Text(
                  _money(b.total),
                  textAlign: TextAlign.right,
                  style: AppText.bodySm.copyWith(fontWeight: FontWeight.w500, color: c.foreground),
                ),
              ),
            ],
          ),
      ],
    );

    final debts = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text('Mayores saldos', style: AppText.label.copyWith(color: c.mutedForeground)),
        const SizedBox(height: AppSpace.s1),
        for (final (i, d) in s.topDebts.indexed)
          Container(
            padding: const EdgeInsets.symmetric(vertical: 10),
            decoration: BoxDecoration(
              border: i == 0 ? null : Border(top: BorderSide(color: c.border)),
            ),
            child: Row(
              spacing: 12,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    spacing: 2,
                    children: [
                      Text(
                        (d.sale.patient ?? '').isEmpty ? 'Sin paciente' : d.sale.patient!,
                        overflow: TextOverflow.ellipsis,
                        style: AppText.body.copyWith(fontWeight: FontWeight.w500, color: c.foreground),
                      ),
                      Row(
                        spacing: 8,
                        children: [
                          Text(d.sale.folioSale ?? '', style: AppText.code.copyWith(color: c.mutedForeground)),
                          AppBadge(_ageLabel(d.days), tone: _ageTone(d.days)),
                        ],
                      ),
                    ],
                  ),
                ),
                Text(
                  _money(d.sale.rest ?? 0),
                  style: AppText.body.copyWith(fontWeight: FontWeight.w500, color: c.foreground),
                ),
                ShadButton.outline(
                  height: 32,
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  onPressed: () => onPay(d.sale),
                  leading: const Icon(LucideIcons.handCoins, size: 14),
                  child: const Text('Cobrar'),
                ),
              ],
            ),
          ),
        if (s.collectionsCount > s.topDebts.length)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: _Link(
              'Ver las ${s.collectionsCount} ventas con saldo →',
              onTap: () => context.go(RouterName.salesHistory),
            ),
          ),
      ],
    );

    return SectionCard(
      title: 'Cobranza',
      trailing: Text(
        '${_money(s.collectionsTotal)} por cobrar en ${_sales(s.collectionsCount)}',
        style: AppText.bodySm.copyWith(color: c.mutedForeground),
      ),
      child: Padding(
        padding: const EdgeInsets.only(top: 4),
        child: wide
            ? Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: AppSpace.s6,
                children: [
                  Expanded(flex: 2, child: buckets),
                  Expanded(flex: 3, child: debts),
                ],
              )
            : Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: AppSpace.s6,
                children: [buckets, debts],
              ),
      ),
    );
  }
}

class _Link extends StatelessWidget {
  const _Link(this.text, {required this.onTap});
  final String text;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      child: GestureDetector(
        onTap: onTap,
        child: Text(
          text,
          style: AppText.bodySm.copyWith(fontWeight: FontWeight.w500, color: c.primary),
        ),
      ),
    );
  }
}

// ─── Ventas recientes, accesos rápidos y stock bajo ───────────

class _RecentSales extends StatelessWidget {
  const _RecentSales({required this.s});
  final DashboardSummaryModel s;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final fmt = DateFormat('dd/MM/yyyy');
    return SectionCard(
      title: 'Ventas recientes',
      trailing: _Link('Ver todas →', onTap: () => context.go(RouterName.salesHistory)),
      child: s.recentSales.isEmpty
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
                for (final (i, sale) in s.recentSales.indexed)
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
                                style: AppText.body.copyWith(fontWeight: FontWeight.w500, color: c.foreground),
                              ),
                              Text.rich(
                                TextSpan(
                                  children: [
                                    TextSpan(text: sale.folioSale ?? '', style: AppText.code),
                                    if (sale.updatedDate != null)
                                      TextSpan(text: ' · ${fmt.format(DateTime.parse(sale.updatedDate!))}'),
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
                              _money(sale.total ?? 0),
                              style: AppText.body.copyWith(fontWeight: FontWeight.w500, color: c.foreground),
                            ),
                            (sale.rest ?? 0) > 0
                                ? AppBadge('Saldo ${_money(sale.rest!)}', tone: BadgeTone.warning)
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

class _QuickActions extends ConsumerWidget {
  const _QuickActions();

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

class _LowStock extends StatelessWidget {
  const _LowStock({required this.s});
  final DashboardSummaryModel s;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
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
                                style: AppText.body.copyWith(fontWeight: FontWeight.w500, color: c.foreground),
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

// ─── Más vendido, vendedores y egresos ────────────────────────

String _monthName(String today) => today.isEmpty
    ? ''
    : DateFormat('MMMM', 'es').format(DateTime.parse(today));

class _TopProducts extends StatelessWidget {
  const _TopProducts({required this.s, required this.brands, required this.onMode});
  final DashboardSummaryModel s;
  final bool brands;
  final ValueChanged<bool> onMode;

  @override
  Widget build(BuildContext context) {
    final list = brands ? s.topBrands : s.topModels;
    return SectionCard(
      title: 'Más vendido de ${_monthName(s.today)}',
      trailing: Segmented<bool>(
        options: const [(false, 'Armazones'), (true, 'Marcas')],
        value: brands,
        onChanged: onMode,
      ),
      child: Padding(
        padding: const EdgeInsets.only(top: 4),
        child: list.isEmpty
            ? const EmptyStateView(
                icon: LucideIcons.scanEye,
                title: 'Aún no hay armazones vendidos',
                text: 'Cuando se venda un armazón este mes, aparecerá aquí.',
              )
            : RankBars(
                items: [
                  for (final p in list)
                    (
                      label: p.label,
                      value: p.units.toDouble(),
                      valueLabel: '${p.units} ${p.units == 1 ? 'unidad' : 'unidades'}',
                      hint: _money(p.total),
                    ),
                ],
              ),
      ),
    );
  }
}

class _SellerRanking extends StatelessWidget {
  const _SellerRanking({required this.s});
  final DashboardSummaryModel s;

  @override
  Widget build(BuildContext context) {
    final sellers = s.sellerRanking!;
    return SectionCard(
      title: 'Vendedores de ${_monthName(s.today)}',
      child: Padding(
        padding: const EdgeInsets.only(top: 4),
        child: sellers.isEmpty
            ? const EmptyStateView(
                icon: LucideIcons.shoppingCart,
                title: 'Aún no hay ventas este mes',
                text: 'El ranking aparece con la primera venta del mes.',
              )
            : RankBars(
                avatars: true,
                items: [
                  for (final v in sellers)
                    (label: v.label, value: v.total, valueLabel: _money(v.total), hint: _sales(v.count)),
                ],
              ),
      ),
    );
  }
}

class _ExpensesMonth extends StatelessWidget {
  const _ExpensesMonth({required this.s});
  final DashboardSummaryModel s;

  static Color? _hex(String? hex) {
    final v = int.tryParse((hex ?? '').replaceFirst('#', ''), radix: 16);
    return v == null ? null : Color(0xFF000000 | v);
  }

  @override
  Widget build(BuildContext context) {
    final list = s.expensesMonth!;
    return SectionCard(
      title: 'Egresos del mes por categoría',
      child: list.isEmpty
          ? const EmptyStateView(
              icon: LucideIcons.wallet,
              title: 'Sin egresos este mes',
              text: 'Los gastos que registres en Egresos aparecen aquí.',
            )
          : DonutChart(
              format: _money,
              slices: [for (final e in list) (label: e.label, value: e.total, color: _hex(e.color))],
            ),
    );
  }
}

// ─── Cargando y actividad ─────────────────────────────────────

class _Loading extends StatelessWidget {
  const _Loading();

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

class _Activity extends StatelessWidget {
  const _Activity({required this.state});
  final DashboardState state;

  /// Frase de una línea de auditoría (= `describeActivity` de Angular).
  static String _describe(ActivityEntry e) {
    String text(String k) => e.detail[k] is String ? e.detail[k] as String : '';
    final folio = text('folio').isNotEmpty ? text('folio') : e.entityId;
    switch (e.action) {
      case 'create_sale':
        final actor = text('creado_por_nombre').isNotEmpty ? text('creado_por_nombre') : e.userEmail;
        final seller = text('vendedor');
        return '$actor registró la venta $folio${seller.isNotEmpty ? ' (vendedor: $seller)' : ''}';
      case 'delete_sale':
        return '${e.userEmail} eliminó la venta $folio';
      case 'change_date':
        return '${e.userEmail} cambió la fecha de la venta ${e.entityId}';
      case 'register_payment':
        final amount = (e.detail['monto'] as num?)?.toDouble();
        return '${e.userEmail} registró un pago${amount != null ? ' de ${_money(amount)}' : ''} en la venta ${e.entityId}';
      case 'delete_patient':
        return '${e.userEmail} eliminó un paciente';
      case 'archive_patient':
        return '${e.userEmail} archivó un paciente';
      case 'restore_patient':
        return '${e.userEmail} restauró un paciente';
      default:
        return '${e.userEmail} · ${e.action}';
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final fmt = DateFormat('dd/MM/yyyy HH:mm');
    final Widget body;
    if (state.activityError != null) {
      body = Text(state.activityError!, style: AppText.bodySm.copyWith(color: c.dangerSubtleForeground));
    } else if (!state.activityLoaded) {
      body = const Column(spacing: 12, children: [Skeleton(height: 16), Skeleton(height: 16), Skeleton(height: 16)]);
    } else if (state.activity.isEmpty) {
      body = Text('Todavía no hay actividad registrada.', style: AppText.bodySm.copyWith(color: c.mutedForeground));
    } else {
      body = Column(
        children: [
          for (final (i, a) in state.activity.indexed)
            Container(
              padding: const EdgeInsets.symmetric(vertical: 8),
              decoration: BoxDecoration(
                border: i == 0 ? null : Border(top: BorderSide(color: c.border)),
              ),
              child: Row(
                spacing: 16,
                children: [
                  Expanded(child: Text(_describe(a), style: AppText.bodySm.copyWith(color: c.foreground))),
                  Text(fmt.format(a.createdAt), style: AppText.caption.copyWith(color: c.mutedForeground)),
                ],
              ),
            ),
        ],
      );
    }
    return SectionCard(title: 'Actividad reciente', titleIcon: LucideIcons.shieldCheck, child: body);
  }
}
