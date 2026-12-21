import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:oftal_web/core/theme/theme.dart';
import 'package:oftal_web/features/search_patient/views/widgets/add_patient_dialog.dart';
import 'package:oftal_web/features/sell/viewmodels/sell_provider.dart';
import 'package:oftal_web/shared/models/shared_models.dart';
import 'package:oftal_web/shared/ui/ui.dart';
import 'package:shadcn_ui/shadcn_ui.dart';

/// Tarjeta con encabezado separado por un borde (las tarjetas de los pasos de Vender).
class StepPanel extends StatelessWidget {
  const StepPanel({super.key, required this.title, this.subtitle, required this.child, this.highlighted = false});
  final String title;
  final String? subtitle;
  final Widget child;
  final bool highlighted;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Container(
      decoration: BoxDecoration(
        color: c.card,
        border: Border.all(color: highlighted ? c.primary : c.border, width: highlighted ? 2 : 1),
        borderRadius: AppRadius.lg,
        boxShadow: AppShadows.sm,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
            decoration: BoxDecoration(border: Border(bottom: BorderSide(color: c.border))),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: AppText.subheading.copyWith(color: c.foreground)),
                if (subtitle != null) Text(subtitle!, style: AppText.bodySm.copyWith(color: c.mutedForeground)),
              ],
            ),
          ),
          Padding(padding: const EdgeInsets.all(20), child: child),
        ],
      ),
    );
  }
}

/// Campo de búsqueda con botón "Buscar" (Enter también busca).
class SearchField extends StatelessWidget {
  const SearchField({super.key, required this.controller, required this.placeholder, required this.onSearch});
  final TextEditingController controller;
  final String placeholder;
  final VoidCallback onSearch;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Row(
      spacing: 8,
      children: [
        Expanded(
          child: ShadInput(
            controller: controller,
            placeholder: Text(placeholder),
            leading: Icon(LucideIcons.search, size: 16, color: c.mutedForeground),
            onSubmitted: (_) => onSearch(),
          ),
        ),
        ShadButton(onPressed: onSearch, child: const Text('Buscar')),
      ],
    );
  }
}

class PatientStep extends ConsumerStatefulWidget {
  const PatientStep({super.key});

  @override
  ConsumerState<PatientStep> createState() => _PatientStepState();
}

class _PatientStepState extends ConsumerState<PatientStep> {
  final _text = TextEditingController();

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  void _search() => ref.read(sellProvider.notifier).searchPatients(_text.text.trim());

  Future<void> _addPatient() async {
    final name = await showAddPatientDialog(context);
    if (name == null || !mounted) return;
    showToast(context, tone: ToastTone.success, title: 'Paciente creado', text: name);
    _text.text = name;
    _search();
  }

  @override
  Widget build(BuildContext context) {
    final st = ref.watch(sellProvider);
    final notifier = ref.read(sellProvider.notifier);
    final c = context.colors;
    final wide = MediaQuery.sizeOf(context).width >= 1024;

    final Widget results;
    if (st.searchingPatients) {
      results = Column(
        children: [
          for (var i = 0; i < 4; i++)
            const Padding(
              padding: EdgeInsets.all(10),
              child: Row(spacing: 10, children: [Skeleton(width: 32, height: 32), Skeleton(width: 192, height: 12)]),
            ),
        ],
      );
    } else if (st.patients.isNotEmpty) {
      results = Column(
        spacing: 2,
        children: [
          for (final p in st.patients)
            HoverTile(
              onTap: () => notifier.selectPatient(p),
              child: Row(
                spacing: 12,
                children: [
                  AppAvatar(p.name),
                  Expanded(
                    child: Text(p.name, overflow: TextOverflow.ellipsis, style: AppText.body.copyWith(fontWeight: FontWeight.w500, color: c.foreground)),
                  ),
                  Text(p.branch, style: AppText.bodySm.copyWith(color: c.mutedForeground)),
                ],
              ),
            ),
        ],
      );
    } else if (!st.patientsSearched && st.patient == null) {
      results = const EmptyStateView(
        icon: LucideIcons.search,
        title: 'Busca al paciente',
        text: 'Escribe un nombre y presiona Buscar.',
      );
    } else if (st.patientsSearched) {
      results = EmptyStateView(
        icon: LucideIcons.search,
        title: 'Sin resultados',
        text: 'Revisa la ortografía o prueba con otro nombre.',
        actions: [
          ShadButton.outline(
            height: 32,
            onPressed: _addPatient,
            leading: const Icon(LucideIcons.userPlus, size: 14),
            child: const Text('Agregar paciente nuevo'),
          ),
        ],
      );
    } else {
      results = const SizedBox.shrink();
    }

    final search = StepPanel(
      title: '¿Para quién es la venta?',
      subtitle: 'Busca por nombre. Si es nuevo, agrégalo desde aquí.',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 12,
        children: [
          SearchField(controller: _text, placeholder: 'Nombre del paciente', onSearch: _search),
          if (st.patientsError != null) FormError(st.patientsError!),
          results,
        ],
      ),
    );

    final Widget chosen = st.patient == null
        ? (wide
              ? Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: c.card,
                    border: Border.all(color: c.borderStrong),
                    borderRadius: AppRadius.lg,
                  ),
                  child: const EmptyStateView(
                    icon: LucideIcons.search,
                    title: 'Elige un paciente',
                    text: 'Aparecerá aquí con su graduación más reciente.',
                  ),
                )
              : const SizedBox.shrink())
        : _ChosenPatient(patient: st.patient!, review: st.selectedReview);

    return wide
        ? Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 16,
            children: [Expanded(child: search), Expanded(child: chosen)],
          )
        : Column(crossAxisAlignment: CrossAxisAlignment.stretch, spacing: 16, children: [search, chosen]);
  }
}

class _ChosenPatient extends StatelessWidget {
  const _ChosenPatient({required this.patient, required this.review});
  final PatientModel patient;
  final ReviewModel? review;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Container(
      decoration: BoxDecoration(
        color: c.card,
        border: Border.all(color: c.primary, width: 2),
        borderRadius: AppRadius.lg,
        boxShadow: AppShadows.sm,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
            decoration: BoxDecoration(border: Border(bottom: BorderSide(color: c.border))),
            child: Row(
              spacing: 12,
              children: [
                AppAvatar(patient.name, size: 56),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(patient.name, overflow: TextOverflow.ellipsis, style: AppText.subheading.copyWith(color: c.foreground)),
                      Text(
                        [patient.branch, if (patient.phone.isNotEmpty) patient.phone].join(' · '),
                        overflow: TextOverflow.ellipsis,
                        style: AppText.bodySm.copyWith(color: c.mutedForeground),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(20),
            child: review == null
                ? Text('Este paciente no tiene medidas registradas todavía.', style: AppText.bodySm.copyWith(color: c.mutedForeground))
                : ReviewRx(review: review!, title: 'Graduación que se usará'),
          ),
        ],
      ),
    );
  }
}

/// "Graduación · fecha" + la tabla OD/OI.
class ReviewRx extends StatelessWidget {
  const ReviewRx({super.key, required this.review, this.title = 'Graduación'});
  final ReviewModel review;
  final String title;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    String v(String? s) => (s ?? '').trim();
    final r = review;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 6,
      children: [
        Text('$title · ${(r.date ?? '').replaceAll('-', '/')}', style: AppText.caption.copyWith(color: c.mutedForeground)),
        RxView(
          od: (esf: v(r.odEsf), cil: v(r.odCil), eje: v(r.odEje), av: v(r.odAv)),
          oi: (esf: v(r.oiEsf), cil: v(r.oiCil), eje: v(r.oiEje), av: v(r.oiAv)),
        ),
      ],
    );
  }
}
