import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:oftal_web/core/theme/theme.dart';
import 'package:oftal_web/features/search_patient/viewmodels/patient_detail_provider.dart';
import 'package:oftal_web/features/search_patient/viewmodels/search_patient_provider.dart';
import 'package:oftal_web/features/search_patient/views/widgets/add_review_dialog.dart';
import 'package:oftal_web/features/search_patient/views/widgets/edit_review_dialog.dart';
import 'package:oftal_web/shared/models/shared_models.dart';
import 'package:oftal_web/shared/ui/ui.dart';
import 'package:shadcn_ui/shadcn_ui.dart';

class PatientReviewsTab extends ConsumerWidget {
  const PatientReviewsTab({
    super.key,
    required this.st,
    required this.patient,
    required this.notifier,
  });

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
              decoration: BoxDecoration(
                border: Border.all(color: c.border),
                borderRadius: AppRadius.lg,
              ),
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
                        Text(
                          r.date?.replaceAll('-', '/') ?? '—',
                          style: AppText.bodySm.copyWith(
                            fontWeight: FontWeight.w500,
                            color: c.foreground,
                          ),
                        ),
                        if ((r.branchName ?? '').isNotEmpty) ...[
                          const SizedBox(width: 8),
                          AppBadge(r.branchName!, tone: BadgeTone.outline, icon: LucideIcons.mapPin),
                        ],
                        const Spacer(),
                        ShadIconButton.ghost(
                          width: 32,
                          height: 32,
                          onPressed: () async {
                            if (await EditReviewDialog().show(context, ref, r)) {
                              notifier.loadReviews();
                            }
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
      TextSpan(
        children: [
          TextSpan(
            text: '$label: ',
            style: base.copyWith(fontWeight: FontWeight.w500, color: c.foreground),
          ),
          TextSpan(text: v(value), style: base),
        ],
      ),
    );

    Widget miniTable(String title, List<(String, String?, String?)> rows) => Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: AppText.caption.copyWith(color: c.mutedForeground)),
        const SizedBox(height: 4),
        Table(
          columnWidths: const {0: FixedColumnWidth(80)},
          children: [
            TableRow(
              children: [
                const SizedBox(),
                Text('OD', style: AppText.caption.copyWith(color: c.mutedForeground)),
                Text('OI', style: AppText.caption.copyWith(color: c.mutedForeground)),
              ],
            ),
            for (final (label, od, oi) in rows)
              if (has([od, oi]))
                TableRow(
                  children: [
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 4),
                      child: Text(
                        label,
                        style: base.copyWith(fontWeight: FontWeight.w500, color: c.foreground),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 4),
                      child: Text(
                        v(od).isEmpty ? '—' : v(od),
                        style: base.copyWith(color: c.foreground),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 4),
                      child: Text(
                        v(oi).isEmpty ? '—' : v(oi),
                        style: base.copyWith(color: c.foreground),
                      ),
                    ),
                  ],
                ),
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
          miniTable('Lentes de contacto', [
            ('CB LC', r.odCbLc, r.oiCbLc),
            ('DIAM LC', r.odDiamLc, r.oiDiamLc),
          ]),
        if (has([
          r.avSinRxOdLejos,
          r.avSinRxOiLejos,
          r.cvOdLejos,
          r.cvOiLejos,
          r.avSinRxOdCerca,
          r.avSinRxOiCerca,
        ]))
          miniTable('AV sin RX', [
            ('Lejos', r.avSinRxOdLejos, r.avSinRxOiLejos),
            ('CV lejos', r.cvOdLejos, r.cvOiLejos),
            ('Cerca', r.avSinRxOdCerca, r.avSinRxOiCerca),
          ]),
        if (has([r.avConRxOdCerca, r.avConRxOiCerca]))
          miniTable('AV con RX', [('Cerca', r.avConRxOdCerca, r.avConRxOiCerca)]),
        if (has([r.add, r.dip]))
          Wrap(
            spacing: 16,
            children: [
              if (v(r.add).isNotEmpty) pair('ADD', r.add),
              if (v(r.dip).isNotEmpty) pair('DIP', r.dip),
            ],
          ),
        if (v(r.optometricDiagnosis).isNotEmpty)
          pair('Diagnóstico optométrico', r.optometricDiagnosis),
        if (v(r.observation).isNotEmpty)
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: c.muted.withValues(alpha: 0.4),
              borderRadius: AppRadius.md,
            ),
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
