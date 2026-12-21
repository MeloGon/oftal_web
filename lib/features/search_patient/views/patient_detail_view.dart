import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:oftal_web/core/theme/theme.dart';
import 'package:oftal_web/features/sales_history/views/dialogs/register_payment_dialog.dart';
import 'package:oftal_web/features/sales_history/views/dialogs/sale_details_dialog.dart';
import 'package:oftal_web/features/sales_history/views/dialogs/sale_status.dart';
import 'package:oftal_web/features/search_patient/viewmodels/patient_detail_provider.dart';
import 'package:oftal_web/features/search_patient/viewmodels/search_patient_provider.dart';
import 'package:oftal_web/features/search_patient/views/widgets/add_review_dialog.dart';
import 'package:oftal_web/features/search_patient/views/widgets/add_patient_dialog.dart';
import 'package:oftal_web/features/search_patient/views/widgets/edit_review_dialog.dart';
import 'package:oftal_web/features/search_patient/views/widgets/patient_lifecycle_actions.dart';
import 'package:oftal_web/router/router_name.dart';
import 'package:oftal_web/shared/extensions/extensions.dart';
import 'package:oftal_web/shared/layouts/dashboard/dashboard_nav.dart';
import 'package:oftal_web/shared/models/shared_models.dart';
import 'package:oftal_web/shared/providers/providers.dart';
import 'package:oftal_web/shared/ui/ui.dart';
import 'package:shadcn_ui/shadcn_ui.dart';

enum _Tab { reviews, sales, payments }

/// Ficha del paciente (S-03): revisiones, ventas y pagos (= `patient-detail.page`).
class PatientDetailView extends ConsumerStatefulWidget {
  const PatientDetailView({super.key, required this.patientId});
  final String patientId;

  @override
  ConsumerState<PatientDetailView> createState() => _PatientDetailViewState();
}

class _PatientDetailViewState extends ConsumerState<PatientDetailView> {
  _Tab _tab = _Tab.reviews;

  PatientDetail get _notifier => ref.read(patientDetailProvider(widget.patientId).notifier);

  @override
  Widget build(BuildContext context) {
    final st = ref.watch(patientDetailProvider(widget.patientId));
    final c = context.colors;
    final padding = MediaQuery.sizeOf(context).width >= 768 ? 24.0 : 16.0;

    // Los diálogos reutilizados guardan a través de los providers de Buscar paciente e
    // Historial: cuando terminan (isLoading pasa a false) se recarga la ficha.
    ref.listen(searchPatientProvider.select((s) => s.isLoading), (prev, next) {
      if (prev == true && next == false) {
        _notifier.loadPatient();
        _notifier.loadReviews();
      }
    });

    final Widget body;
    if (st.patientError != null) {
      body = FormError(st.patientError!);
    } else if (st.patientLoaded && st.patient == null) {
      body = const SectionCard(
        padding: EdgeInsets.zero,
        child: EmptyStateView(
          icon: LucideIcons.userX,
          title: 'Paciente no encontrado',
          text: 'Puede que ya no exista o que el enlace esté mal.',
        ),
      );
    } else if (!st.patientLoaded) {
      body = const SectionCard(
        padding: EdgeInsets.all(AppSpace.s5),
        child: Row(
          spacing: 12,
          children: [
            Skeleton(width: 56, height: 56),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 8,
              children: [Skeleton(width: 192, height: 16), Skeleton(width: 128, height: 12)],
            ),
          ],
        ),
      );
    } else {
      final patient = st.patient!;
      body = Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: AppSpace.s4,
        children: [
          _Header(
            patient: patient,
            archived: st.archived,
            onEdit: () async {
              if (await showEditPatientDialog(context, patient) != null) _notifier.loadPatient();
            },
            onDelete: () => PatientLifecycleActions.askDelete(
              context,
              ref,
              patient,
              onDone: () {
                ref.read(searchPatientProvider.notifier).getPatients();
                context.go(RouterName.searchPatient);
              },
            ),
            onRestore: () => PatientLifecycleActions.askRestore(
              context,
              ref,
              patient,
              onDone: () {
                _notifier.loadPatient();
                ref.read(searchPatientProvider.notifier).getPatients();
              },
            ),
          ),
          AppTabs<_Tab>(
            active: _tab,
            onChanged: (t) => setState(() => _tab = t),
            tabs: [
              (value: _Tab.reviews, label: 'Revisiones', count: st.reviewsLoaded ? st.reviews.length : null),
              (value: _Tab.sales, label: 'Ventas', count: st.salesLoaded ? st.salesTotal : null),
              (value: _Tab.payments, label: 'Pagos', count: st.paymentsLoaded ? st.payments.length : null),
            ],
          ),
          switch (_tab) {
            _Tab.reviews => _ReviewsTab(st: st, patient: patient, notifier: _notifier),
            _Tab.sales => _SalesTab(st: st, notifier: _notifier),
            _Tab.payments => _PaymentsTab(st: st),
          },
        ],
      );
    }

    return SingleChildScrollView(
      padding: EdgeInsets.all(padding),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: AppSizes.contentMax),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: AppSpace.s4,
            children: [
              Align(
                alignment: Alignment.centerLeft,
                child: ShadButton.link(
                  padding: EdgeInsets.zero,
                  foregroundColor: c.mutedForeground,
                  hoverForegroundColor: c.foreground,
                  onPressed: () => context.go(RouterName.searchPatient),
                  leading: const Icon(LucideIcons.arrowLeft, size: 15),
                  child: Text('Buscar paciente', style: AppText.bodySm.copyWith(fontWeight: FontWeight.w500)),
                ),
              ),
              body,
            ],
          ),
        ),
      ),
    );
  }
}

class _Header extends ConsumerWidget {
  const _Header({
    required this.patient,
    required this.archived,
    required this.onEdit,
    required this.onDelete,
    required this.onRestore,
  });
  final PatientModel patient;
  final bool archived;
  final VoidCallback onEdit;
  final VoidCallback onDelete;
  final VoidCallback onRestore;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colors;
    final canRestore = hasRole(ref.watch(authProvider.select((s) => s.profile?.role)), 'admin');
    final info = Row(
      mainAxisSize: MainAxisSize.min,
      spacing: 12,
      children: [
        AppAvatar(patient.name, size: 56),
        Flexible(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 4,
            children: [
              Wrap(
                spacing: 8,
                runSpacing: 4,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Text(patient.name, style: AppText.heading.copyWith(color: c.foreground)),
                  if (patient.branch.isNotEmpty)
                    AppBadge(patient.branch, tone: BadgeTone.outline, icon: LucideIcons.mapPin),
                  if (archived) const AppBadge('Archivado', tone: BadgeTone.warning),
                ],
              ),
              Wrap(
                spacing: 12,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  if (patient.phone.isNotEmpty)
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      spacing: 4,
                      children: [
                        Icon(LucideIcons.phone, size: 14, color: c.mutedForeground),
                        Text(patient.phone, style: AppText.bodySm.copyWith(color: c.mutedForeground)),
                      ],
                    ),
                  Text(
                    'Registrado el ${patient.registerDate.replaceAll('-', '/')}',
                    style: AppText.bodySm.copyWith(color: c.mutedForeground),
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
    final actions = Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        ShadButton.outline(
          onPressed: () => context.go(RouterName.sell),
          leading: const Icon(LucideIcons.shoppingCart, size: 15),
          child: const Text('Ir a vender'),
        ),
        ShadButton.outline(
          onPressed: onEdit,
          leading: const Icon(LucideIcons.squarePen, size: 15),
          child: const Text('Editar'),
        ),
        if (archived)
          if (canRestore)
            ShadButton.outline(
              onPressed: onRestore,
              leading: const Icon(LucideIcons.archiveRestore, size: 15),
              child: const Text('Restaurar'),
            )
          else
            const SizedBox.shrink()
        else
          ShadButton.outline(
            onPressed: onDelete,
            foregroundColor: c.dangerSubtleForeground,
            hoverForegroundColor: c.dangerSubtleForeground,
            hoverBackgroundColor: c.dangerSubtle,
            leading: const Icon(LucideIcons.trash2, size: 15),
            child: const Text('Eliminar…'),
          ),
      ],
    );
    return SectionCard(
      padding: const EdgeInsets.all(AppSpace.s5),
      child: MediaQuery.sizeOf(context).width >= 768
          ? Row(children: [Expanded(child: info), actions])
          : Column(crossAxisAlignment: CrossAxisAlignment.start, spacing: 16, children: [info, actions]),
    );
  }
}

// ─── Revisiones ───────────────────────────────────────────────

class _ReviewsTab extends ConsumerWidget {
  const _ReviewsTab({required this.st, required this.patient, required this.notifier});
  final PatientDetailState st;
  final PatientModel patient;
  final PatientDetail notifier;

  Future<void> _addMeasure(BuildContext context, WidgetRef ref) async {
    ref.read(searchPatientProvider.notifier).prepareMeasure(patient);
    if (await AddReviewDialog().show(context, ref)) notifier.loadReviews();
  }

  Future<void> _remove(BuildContext context, ReviewModel review) async {
    final ok = await confirmDialog(
      context,
      title: '¿Eliminar la medida del ${review.date?.replaceAll('-', '/') ?? ''}?',
      text: 'Se borra esta medida del paciente. No se puede deshacer.',
      confirmLabel: 'Eliminar medida',
    );
    if (!ok) return;
    final error = await notifier.deleteReview(review.idReview);
    if (!context.mounted) return;
    error == null
        ? showToast(context, tone: ToastTone.success, title: 'Medida eliminada', text: patient.name)
        : showToast(context, tone: ToastTone.danger, title: 'No se pudo eliminar', text: error);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colors;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 12,
      children: [
        Align(
          alignment: Alignment.centerLeft,
          child: ShadButton.outline(
            height: 32,
            onPressed: () => _addMeasure(context, ref),
            leading: const Icon(LucideIcons.userPlus, size: 14),
            child: const Text('Agregar medida'),
          ),
        ),
        if (!st.reviewsLoaded)
          const Skeleton(height: 96)
        else if (st.reviews.isEmpty)
          const SectionCard(
            padding: EdgeInsets.zero,
            child: EmptyStateView(
              icon: LucideIcons.clipboardList,
              title: 'Sin medidas',
              text: 'Este paciente no tiene medidas registradas.',
            ),
          )
        else
          for (final r in st.reviews)
            Container(
              clipBehavior: Clip.antiAlias,
              decoration: BoxDecoration(border: Border.all(color: c.border), borderRadius: AppRadius.lg),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                    decoration: BoxDecoration(
                      color: c.muted.withValues(alpha: 0.4),
                      border: Border(bottom: BorderSide(color: c.border)),
                    ),
                    child: Row(
                      children: [
                        Text(r.date?.replaceAll('-', '/') ?? '—', style: AppText.bodySm.copyWith(fontWeight: FontWeight.w500, color: c.foreground)),
                        if ((r.branchName ?? '').isNotEmpty) ...[
                          const SizedBox(width: 8),
                          AppBadge(r.branchName!, tone: BadgeTone.outline, icon: LucideIcons.mapPin),
                        ],
                        const Spacer(),
                        ShadIconButton.ghost(
                          width: 32,
                          height: 32,
                          onPressed: () async {
                            if (await EditReviewDialog().show(context, ref, r)) notifier.loadReviews();
                          },
                          icon: Icon(LucideIcons.squarePen, size: 15, color: c.mutedForeground),
                        ),
                        ShadIconButton.ghost(
                          width: 32,
                          height: 32,
                          hoverBackgroundColor: c.dangerSubtle,
                          onPressed: () => _remove(context, r),
                          icon: Icon(LucideIcons.trash2, size: 15, color: c.mutedForeground),
                        ),
                      ],
                    ),
                  ),
                  Padding(padding: const EdgeInsets.all(16), child: _ReviewBody(r)),
                ],
              ),
            ),
      ],
    );
  }
}

class _ReviewBody extends StatelessWidget {
  const _ReviewBody(this.r);
  final ReviewModel r;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    String v(String? s) => (s ?? '').trim();
    bool has(List<String?> xs) => xs.any((x) => v(x).isNotEmpty);
    final base = AppText.bodySm.copyWith(color: c.mutedForeground);

    Widget pair(String label, String? value) => Text.rich(
      TextSpan(children: [
        TextSpan(text: '$label: ', style: base.copyWith(fontWeight: FontWeight.w500, color: c.foreground)),
        TextSpan(text: v(value), style: base),
      ]),
    );

    Widget miniTable(String title, List<(String, String?, String?)> rows) => Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: AppText.caption.copyWith(color: c.mutedForeground)),
        const SizedBox(height: 4),
        Table(
          columnWidths: const {0: FixedColumnWidth(80)},
          children: [
            TableRow(children: [
              const SizedBox(),
              Text('OD', style: AppText.caption.copyWith(color: c.mutedForeground)),
              Text('OI', style: AppText.caption.copyWith(color: c.mutedForeground)),
            ]),
            for (final (label, od, oi) in rows)
              if (has([od, oi]))
                TableRow(children: [
                  Padding(padding: const EdgeInsets.symmetric(vertical: 4), child: Text(label, style: base.copyWith(fontWeight: FontWeight.w500, color: c.foreground))),
                  Padding(padding: const EdgeInsets.symmetric(vertical: 4), child: Text(v(od).isEmpty ? '—' : v(od), style: base.copyWith(color: c.foreground))),
                  Padding(padding: const EdgeInsets.symmetric(vertical: 4), child: Text(v(oi).isEmpty ? '—' : v(oi), style: base.copyWith(color: c.foreground))),
                ]),
          ],
        ),
      ],
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 12,
      children: [
        if (v(r.reasonConsult).isNotEmpty) pair('Motivo', r.reasonConsult),
        if (v(r.clinicHistory).isNotEmpty) pair('Historia clínica', r.clinicHistory),
        if (v(r.graduationType).isNotEmpty) pair('Tipo de graduación', r.graduationType),
        if (has([r.odEsf, r.oiEsf, r.odCil, r.oiCil, r.odEje, r.oiEje, r.odAv, r.oiAv]))
          RxView(
            od: (esf: v(r.odEsf), cil: v(r.odCil), eje: v(r.odEje), av: v(r.odAv)),
            oi: (esf: v(r.oiEsf), cil: v(r.oiCil), eje: v(r.oiEje), av: v(r.oiAv)),
          ),
        if (has([r.odCbLc, r.oiCbLc, r.odDiamLc, r.oiDiamLc]))
          miniTable('Lentes de contacto', [('CB LC', r.odCbLc, r.oiCbLc), ('DIAM LC', r.odDiamLc, r.oiDiamLc)]),
        if (has([r.avSinRxOdLejos, r.avSinRxOiLejos, r.cvOdLejos, r.cvOiLejos, r.avSinRxOdCerca, r.avSinRxOiCerca]))
          miniTable('AV sin RX', [
            ('Lejos', r.avSinRxOdLejos, r.avSinRxOiLejos),
            ('CV lejos', r.cvOdLejos, r.cvOiLejos),
            ('Cerca', r.avSinRxOdCerca, r.avSinRxOiCerca),
          ]),
        if (has([r.avConRxOdCerca, r.avConRxOiCerca]))
          miniTable('AV con RX', [('Cerca', r.avConRxOdCerca, r.avConRxOiCerca)]),
        if (has([r.add, r.dip]))
          Wrap(spacing: 16, children: [
            if (v(r.add).isNotEmpty) pair('ADD', r.add),
            if (v(r.dip).isNotEmpty) pair('DIP', r.dip),
          ]),
        if (v(r.optometricDiagnosis).isNotEmpty) pair('Diagnóstico optométrico', r.optometricDiagnosis),
        if (v(r.observation).isNotEmpty)
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(color: c.muted.withValues(alpha: 0.4), borderRadius: AppRadius.md),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Observaciones', style: AppText.caption.copyWith(color: c.mutedForeground)),
                Text(v(r.observation), style: base),
              ],
            ),
          ),
      ],
    );
  }
}

// ─── Ventas y pagos ───────────────────────────────────────────

class _SalesTab extends ConsumerWidget {
  const _SalesTab({required this.st, required this.notifier});
  final PatientDetailState st;
  final PatientDetail notifier;

  Future<void> _details(BuildContext context, SalesModel sale) async {
    if (await showSaleDetailsDialog(context, sale)) _reload();
  }

  Future<void> _pay(BuildContext context, SalesModel sale) async {
    if (await showRegisterPaymentDialog(context, sale)) _reload();
  }

  void _reload() {
    notifier.loadSales();
    notifier.loadPayments();
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colors;
    if (!st.salesLoaded) return const Skeleton(height: 160);
    if (st.sales.isEmpty) {
      return const SectionCard(
        padding: EdgeInsets.zero,
        child: EmptyStateView(icon: LucideIcons.shoppingCart, title: 'Sin ventas', text: 'Este paciente no tiene ventas registradas.'),
      );
    }
    return AppTable(
      columns: const [
        AppColumn('Folio', flex: 2),
        AppColumn('Fecha', flex: 2),
        AppColumn('Sucursal', flex: 2),
        AppColumn('Estado', flex: 2),
        AppColumn('Total', flex: 2, alignEnd: true),
        AppColumn('Saldo', flex: 2, alignEnd: true),
        AppColumn('', width: 88, alignEnd: true),
      ],
      rows: [
        for (final s in st.sales)
          [
            Text(s.folioSale ?? '—', style: AppText.code.copyWith(fontSize: 14, color: c.foreground)),
            Text(s.updatedDate == null ? '—' : s.updatedDate!.split('-').reversed.join('/')),
            Text((s.branch ?? '').isEmpty ? '—' : s.branch!),
            saleStatusBadge(s),
            Text((s.totalWithDiscount ?? s.total ?? 0).toCurrency()),
            Text(
              (s.rest ?? 0).toCurrency(),
              style: (s.rest ?? 0) > 0
                  ? TextStyle(fontWeight: FontWeight.w600, color: c.warningSubtleForeground)
                  : null,
            ),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                ShadIconButton.ghost(
                  width: 32,
                  height: 32,
                  onPressed: () => _details(context, s),
                  icon: Icon(LucideIcons.eye, size: 16, color: c.mutedForeground),
                ),
                if ((s.rest ?? 0) > 0)
                  ShadIconButton.ghost(
                    width: 32,
                    height: 32,
                    onPressed: () => _pay(context, s),
                    icon: Icon(LucideIcons.handCoins, size: 16, color: c.mutedForeground),
                  ),
              ],
            ),
          ],
      ],
      footer: Paginator(
        page: st.salesPage,
        pageSize: PatientDetail.salesPageSize,
        total: st.salesTotal,
        onPage: notifier.loadSales,
      ),
    );
  }
}

class _PaymentsTab extends StatelessWidget {
  const _PaymentsTab({required this.st});
  final PatientDetailState st;

  @override
  Widget build(BuildContext context) {
    if (!st.paymentsLoaded) return const Skeleton(height: 96);
    if (st.payments.isEmpty) {
      return const SectionCard(
        padding: EdgeInsets.zero,
        child: EmptyStateView(icon: LucideIcons.handCoins, title: 'Sin pagos', text: 'Este paciente no tiene abonos registrados.'),
      );
    }
    String cap(String? s) => (s ?? '').isEmpty ? '—' : s![0].toUpperCase() + s.substring(1);
    return AppTable(
      columns: const [
        AppColumn('Fecha', flex: 2),
        AppColumn('Tipo', flex: 2),
        AppColumn('Método', flex: 2),
        AppColumn('Registrado por', flex: 3),
        AppColumn('Monto', flex: 2, alignEnd: true),
      ],
      rows: [
        for (final p in st.payments)
          [
            Text(p.fechaPago.isEmpty ? '—' : p.fechaPago.split('-').reversed.join('/')),
            Text(p.paymentType == 'nueva_venta' ? 'Pago inicial' : 'Abono'),
            Text(cap(p.metodoPago)),
            Text((p.registradoPorNombre ?? '').isEmpty ? '—' : p.registradoPorNombre!),
            Text(p.monto.toCurrency()),
          ],
      ],
    );
  }
}
