import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:oftal_web/core/theme/theme.dart';
import 'package:oftal_web/features/search_patient/viewmodels/patient_detail_provider.dart';
import 'package:oftal_web/features/search_patient/viewmodels/search_patient_provider.dart';
import 'package:oftal_web/features/search_patient/views/widgets/add_patient_dialog.dart';
import 'package:oftal_web/features/search_patient/views/widgets/patient_detail_header.dart';
import 'package:oftal_web/features/search_patient/views/widgets/patient_lifecycle_actions.dart';
import 'package:oftal_web/features/search_patient/views/widgets/patient_reviews_tab.dart';
import 'package:oftal_web/features/search_patient/views/widgets/patient_sales_and_payments_tabs.dart';
import 'package:oftal_web/router/router_name.dart';
import 'package:oftal_web/shared/ui/ui.dart';
import 'package:shadcn_ui/shadcn_ui.dart';

enum _Tab { reviews, sales, payments }

/// Ficha del paciente (S-03): revisiones, ventas y pagos.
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
          PatientDetailHeader(
            patient: patient,
            archived: st.archived,
            onEdit: () async {
              if (await showEditPatientDialog(context, patient) != null) {
                _notifier.loadPatient();
              }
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
              (
                value: _Tab.reviews,
                label: 'Revisiones',
                count: st.reviewsLoaded ? st.reviews.length : null,
              ),
              (
                value: _Tab.sales,
                label: 'Ventas',
                count: st.salesLoaded ? st.salesTotal : null,
              ),
              (
                value: _Tab.payments,
                label: 'Pagos',
                count: st.paymentsLoaded ? st.payments.length : null,
              ),
            ],
          ),
          switch (_tab) {
            _Tab.reviews => PatientReviewsTab(st: st, patient: patient, notifier: _notifier),
            _Tab.sales => PatientSalesTab(st: st, notifier: _notifier),
            _Tab.payments => PatientPaymentsTab(st: st),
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
                  child: Text(
                    'Buscar paciente',
                    style: AppText.bodySm.copyWith(fontWeight: FontWeight.w500),
                  ),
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
