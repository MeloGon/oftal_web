import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:oftal_web/core/enums/enums.dart';
import 'package:oftal_web/core/theme/theme.dart';
import 'package:oftal_web/features/sell/viewmodels/sell_provider.dart';
import 'package:oftal_web/features/sell/views/sale_dialogs.dart';
import 'package:oftal_web/features/sell/views/steps/checkout_step.dart';
import 'package:oftal_web/features/sell/views/steps/patient_step.dart';
import 'package:oftal_web/features/sell/views/steps/products_step.dart';
import 'package:oftal_web/router/router_name.dart';
import 'package:oftal_web/shared/extensions/extensions.dart';
import 'package:oftal_web/shared/ui/ui.dart';
import 'package:shadcn_ui/shadcn_ui.dart';

/// Nueva venta en 3 pasos (= `sell.page` de Angular).
class SellView extends ConsumerStatefulWidget {
  const SellView({super.key});

  @override
  ConsumerState<SellView> createState() => _SellViewState();
}

class _SellViewState extends ConsumerState<SellView> {
  int _step = 1;

  Future<void> _openPreview() async {
    final st = ref.read(sellProvider);
    final snapshot = await showSalePreviewDialog(
      context,
      st: st,
      confirm: ref.read(sellProvider.notifier).confirmSale,
    );
    if (snapshot == null || !mounted) return;
    setState(() => _step = 1);
    final view = await showSaleCreatedDialog(context, snapshot);
    if (view && mounted) context.go(RouterName.salesHistory);
  }

  @override
  Widget build(BuildContext context) {
    final st = ref.watch(sellProvider);
    final n = ref.read(sellProvider.notifier);
    final c = context.colors;
    final padding = MediaQuery.sizeOf(context).width >= 768 ? 24.0 : 16.0;
    final count = st.cart.length;

    final steps = <StepItem>[
      (
        label: 'Paciente',
        hint: st.patient?.name ?? 'Busca o agrega al paciente',
        state: _step == 1
            ? AppStepState.current
            : st.patient != null
            ? AppStepState.complete
            : AppStepState.upcoming,
      ),
      (
        label: 'Productos',
        hint: _step < 2
            ? 'Resinas, armazones y otros'
            : _step == 2
            ? '$count ${count == 1 ? 'producto elegido' : 'productos elegidos'}'
            : '$count ${count == 1 ? 'producto' : 'productos'} · ${st.total.toCurrency()}',
        state: _step == 2
            ? AppStepState.current
            : _step > 2
            ? AppStepState.complete
            : AppStepState.upcoming,
      ),
      (
        label: 'Revisar y confirmar',
        hint: _step == 3 ? 'Confirma el cobro' : 'Precios, descuento y cobro',
        state: _step == 3 ? AppStepState.current : AppStepState.upcoming,
      ),
    ];

    final method = PaymentMethodEnum.values.where((m) => m.value == st.paymentMethod).firstOrNull;
    final chargeSummary = st.account <= 0
        ? 'Sin cobro inicial'
        : 'Se cobrarán ${st.account.toCurrency()}${method != null ? ' por ${method.label}' : ''}';

    Widget bigButton(String label, IconData icon, VoidCallback? onTap, {bool iconFirst = false}) => ShadButton(
      height: 44,
      padding: const EdgeInsets.symmetric(horizontal: 20),
      enabled: onTap != null,
      onPressed: onTap,
      leading: iconFirst ? Icon(icon, size: 16) : null,
      trailing: iconFirst ? null : Icon(icon, size: 16),
      child: Text(label, style: const TextStyle(fontSize: 15)),
    );
    final hint = AppText.bodySm.copyWith(color: c.mutedForeground);

    // El último elemento de cada paso es el botón principal.
    final List<Widget> footerItems = switch (_step) {
      1 => [
        ShadButton.ghost(
          onPressed: () {
            n.reset();
            context.go(RouterName.dashboard);
          },
          child: const Text('Cancelar venta'),
        ),
        const Spacer(),
        bigButton(
          'Continuar a productos',
          LucideIcons.arrowRight,
          st.patient == null ? null : () => setState(() => _step = 2),
        ),
      ],
      2 => [
        ShadButton.ghost(
          onPressed: () => setState(() => _step = 1),
          leading: const Icon(LucideIcons.arrowLeft, size: 16),
          child: const Text('Atrás'),
        ),
        const Spacer(),
        Text('Paso 2 de 3', style: hint),
        bigButton(
          'Revisar y confirmar',
          LucideIcons.arrowRight,
          st.cart.isEmpty ? null : () => setState(() => _step = 3),
        ),
      ],
      _ => [
        ShadButton.ghost(
          enabled: !(st.saving),
          onPressed: st.saving ? null : () => setState(() => _step = 2),
          leading: const Icon(LucideIcons.arrowLeft, size: 16),
          child: const Text('Atrás'),
        ),
        Expanded(
          child: Text(
            'Paso 3 de 3 · $chargeSummary',
            textAlign: TextAlign.right,
            overflow: TextOverflow.ellipsis,
            style: hint,
          ),
        ),
        bigButton('Ver y confirmar', LucideIcons.circleCheck, n.canConfirm ? _openPreview : null, iconFirst: true),
      ],
    };
    final footer = Container(
      padding: EdgeInsets.symmetric(horizontal: padding, vertical: 14),
      decoration: BoxDecoration(
        color: c.card,
        border: Border.all(color: c.border),
        borderRadius: AppRadius.lg,
        boxShadow: AppShadows.sm,
      ),
      // Celular: el botón principal baja a su propia línea, a todo el ancho (Angular lo envuelve).
      child: MediaQuery.sizeOf(context).width < 640
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 8,
              children: [
                Row(spacing: 12, children: footerItems.sublist(0, footerItems.length - 1)),
                footerItems.last,
              ],
            )
          : Row(spacing: 12, children: footerItems),
    );

    return SingleChildScrollView(
      padding: EdgeInsets.all(padding),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: AppSizes.contentMax),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: AppSpace.s4,
            children: [
              SectionCard(
                padding: const EdgeInsets.all(AppSpace.s5),
                child: AppStepper(steps: steps, onStep: (i) => setState(() => _step = i + 1)),
              ),
              switch (_step) {
                1 => const PatientStep(),
                2 => const ProductsStep(),
                _ => const CheckoutStep(),
              },
              footer,
            ],
          ),
        ),
      ),
    );
  }
}
