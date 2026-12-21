import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:oftal_web/router/router_name.dart';
import 'package:oftal_web/core/enums/enums.dart';
import 'package:oftal_web/features/search_patient/viewmodels/search_patient_provider.dart';
import 'package:oftal_web/features/search_patient/views/widgets/add_review_dialog.dart';
import 'package:oftal_web/shared/models/shared_models.dart';
import 'package:oftal_web/shared/widgets/widgets.dart';
import 'package:oftal_web/core/theme/theme.dart';
import 'package:oftal_web/features/search_patient/views/widgets/add_patient_dialog.dart';
import 'package:oftal_web/features/search_patient/views/widgets/patient_lifecycle_actions.dart';
import 'package:oftal_web/shared/layouts/dashboard/dashboard_nav.dart';
import 'package:oftal_web/shared/providers/providers.dart';
import 'package:oftal_web/shared/ui/ui.dart';
import 'package:shadcn_ui/shadcn_ui.dart';

class SearchPatientView extends ConsumerStatefulWidget {
  const SearchPatientView({super.key});

  @override
  ConsumerState<SearchPatientView> createState() => _SearchPatientViewState();
}

class _SearchPatientViewState extends ConsumerState<SearchPatientView> {
  @override
  Widget build(BuildContext context) {
    final searchPatientState = ref.watch(searchPatientProvider);
    final notifier = ref.read(searchPatientProvider.notifier);

    ref.listen(searchPatientProvider, (previous, next) {
      if (next.errorMessage.isNotEmpty && previous?.errorMessage != next.errorMessage) {
        CustomSnackbar().show(
          context,
          next.snackbarConfig ?? SnackbarConfigModel(title: 'Error', type: SnackbarEnum.error),
          next.errorMessage,
        );
        Future.microtask(
          () => ref.read(searchPatientProvider.notifier).clearErrorMessage(),
        );
      }
      if (next.isAddViewMeasureDialogOpen && previous?.isAddViewMeasureDialogOpen != next.isAddViewMeasureDialogOpen) {
        if (context.mounted) {
          AddReviewDialog().show(context, ref).then((_) {
            ref.read(searchPatientProvider.notifier).closeAddViewMeasureDialog();
          });
        }
      }
      if (next.isEditDialogOpen && !(previous?.isEditDialogOpen ?? false)) {
        if (context.mounted && next.patientToEdit != null) {
          ref.read(searchPatientProvider.notifier).closeEditDialog();
          showEditPatientDialog(context, next.patientToEdit!).then((name) {
            if (name != null) ref.read(searchPatientProvider.notifier).getPatients();
          });
        }
      }
    });

    final st = searchPatientState;
    final c = context.colors;
    final canSeeArchived = hasRole(ref.watch(authProvider.select((s) => s.profile?.role)), 'admin');
    final padding = MediaQuery.sizeOf(context).width >= 768 ? 24.0 : 16.0;

    Future<void> addPatient() async {
      final name = await showAddPatientDialog(context);
      if (name != null && context.mounted) {
        showToast(context, tone: ToastTone.success, title: 'Paciente creado', text: name);
        notifier.getPatients();
      }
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
              // ─── Búsqueda (P-02): Enter o "Buscar" ─────────────
              SectionCard(
                padding: const EdgeInsets.all(AppSpace.s4),
                child: _SearchBarLayout(
                  children: [
                    ShadInputFormField(
                      label: const Text('Buscar paciente'),
                      placeholder: const Text('Nombre del paciente'),
                      controller: notifier.searchController,
                      leading: Icon(LucideIcons.search, size: 16, color: c.mutedForeground),
                      onSubmitted: (_) => notifier.search(),
                    ),
                    ShadButton(onPressed: notifier.search, child: const Text('Buscar')),
                    if (!st.archived)
                      ShadButton.outline(
                        onPressed: addPatient,
                        leading: const Icon(LucideIcons.userPlus, size: 16),
                        child: const Text('Agregar paciente'),
                      ),
                    if (canSeeArchived)
                      st.archived
                          ? ShadButton.secondary(
                              backgroundColor: c.primarySubtle,
                              foregroundColor: c.primarySubtleForeground,
                              onPressed: notifier.toggleArchived,
                              leading: const Icon(LucideIcons.archive, size: 16),
                              child: const Text('Viendo archivados'),
                            )
                          : ShadButton.outline(
                              onPressed: notifier.toggleArchived,
                              leading: const Icon(LucideIcons.archive, size: 16),
                              child: const Text('Ver archivados'),
                            ),
                    if (st.loaded)
                      SizedBox(
                        height: AppSizes.controlMd,
                        child: Center(
                          child: Text(
                            '${st.total} ${st.total == 1 ? 'paciente' : 'pacientes'}',
                            style: AppText.label.copyWith(fontWeight: FontWeight.w600, color: c.foreground),
                          ),
                        ),
                      ),
                  ],
                ),
              ),

              // ─── Resultados ───────────────────────────────────
              if (st.loaded && st.patients.isEmpty)
                SectionCard(
                  padding: EdgeInsets.zero,
                  child: st.query.isNotEmpty
                      ? EmptyStateView(
                          icon: LucideIcons.searchX,
                          title: 'Sin resultados',
                          text:
                              'No encontramos pacientes con «${st.query}». Revisa la ortografía o prueba con otro nombre.',
                          actions: [
                            ShadButton.outline(
                              height: 32,
                              onPressed: notifier.clearSearch,
                              child: const Text('Limpiar búsqueda'),
                            ),
                          ],
                        )
                      : st.archived
                      ? const EmptyStateView(
                          icon: LucideIcons.archive,
                          title: 'Sin pacientes archivados',
                          text: 'Los que se archiven por tener ventas aparecerán aquí.',
                        )
                      : EmptyStateView(
                          icon: LucideIcons.users,
                          title: 'Aún no hay pacientes',
                          text: 'Los pacientes que registres aparecerán aquí.',
                          actions: [
                            ShadButton(
                              height: 32,
                              onPressed: addPatient,
                              leading: const Icon(LucideIcons.userPlus, size: 14),
                              child: const Text('Agregar paciente'),
                            ),
                          ],
                        ),
                )
              else
                AppTable(
                  busy: st.isLoading && st.loaded,
                  minWidth: 560,
                  columns: const [
                    AppColumn('Paciente', flex: 6),
                    AppColumn('Teléfono', flex: 2),
                    AppColumn('', width: 96, alignEnd: true),
                  ],
                  rows: !st.loaded
                      ? [
                          for (var i = 0; i < 8; i++)
                            const [
                              Padding(
                                padding: EdgeInsets.symmetric(vertical: AppSpace.s2),
                                child: Row(
                                  spacing: 10,
                                  children: [
                                    Skeleton(width: 32, height: 32),
                                    Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      spacing: 6,
                                      children: [Skeleton(width: 176, height: 12), Skeleton(width: 240, height: 22)],
                                    ),
                                  ],
                                ),
                              ),
                              Skeleton(width: 96, height: 12),
                              SizedBox.shrink(),
                            ],
                        ]
                      : [
                          for (final p in st.patients)
                            [
                              // Nombre y, debajo, sucursal y fecha de registro como badges.
                              Padding(
                                padding: const EdgeInsets.symmetric(vertical: AppSpace.s2),
                                child: Row(
                                  spacing: 10,
                                  children: [
                                    AppAvatar(p.name),
                                    Flexible(
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        spacing: 4,
                                        children: [
                                          MouseRegion(
                                            cursor: SystemMouseCursors.click,
                                            child: GestureDetector(
                                              onTap: () => context.go('${RouterName.searchPatient}/${p.id}'),
                                              child: Text(
                                                p.name,
                                                overflow: TextOverflow.ellipsis,
                                                style: const TextStyle(fontWeight: FontWeight.w500),
                                              ),
                                            ),
                                          ),
                                          Wrap(
                                            spacing: 6,
                                            runSpacing: 4,
                                            children: [
                                              AppBadge(
                                                p.branch.isEmpty ? '—' : p.branch,
                                                label: 'Sucursal',
                                                tone: BadgeTone.outline,
                                                icon: LucideIcons.mapPin,
                                              ),
                                              AppBadge(
                                                p.registerDate.isEmpty ? '—' : p.registerDate.replaceAll('-', '/'),
                                                label: 'Registro',
                                                icon: LucideIcons.calendar,
                                              ),
                                            ],
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              Text(p.phone.isEmpty ? '—' : p.phone),
                              st.archived
                                  ? ShadButton.outline(
                                      height: 32,
                                      padding: const EdgeInsets.symmetric(horizontal: 10),
                                      onPressed: () => PatientLifecycleActions.askRestore(
                                        context,
                                        ref,
                                        p,
                                        onDone: notifier.getPatients,
                                      ),
                                      leading: const Icon(LucideIcons.archiveRestore, size: 14),
                                      child: const Text('Restaurar'),
                                    )
                                  : Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        ShadIconButton.ghost(
                                          width: 32,
                                          height: 32,
                                          onPressed: () async {
                                            if (await showEditPatientDialog(context, p) != null) notifier.getPatients();
                                          },
                                          icon: Icon(LucideIcons.squarePen, size: 15, color: c.mutedForeground),
                                        ),
                                        RowMenu(
                                          items: [
                                            RowMenuItem(
                                              'Ver medidas',
                                              () => context.go('${RouterName.searchPatient}/${p.id}'),
                                            ),
                                            RowMenuItem('Agregar medida', () => notifier.openAddViewMeasureDialog(p)),
                                            RowMenuItem(
                                              'Eliminar…',
                                              () => PatientLifecycleActions.askDelete(
                                                context,
                                                ref,
                                                p,
                                                onDone: notifier.getPatients,
                                              ),
                                              icon: LucideIcons.trash2,
                                              danger: true,
                                              dividerBefore: true,
                                            ),
                                          ],
                                        ),
                                      ],
                                    ),
                            ],
                        ],
                  footer: st.loaded
                      ? Paginator(
                          page: st.page,
                          pageSize: st.pageSize,
                          total: st.total,
                          onPage: notifier.goToPage,
                          onPageSize: notifier.changePageSize,
                        )
                      : null,
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Campo que ocupa el espacio libre y botones a la derecha en una sola fila (como el
/// `flex-wrap` de Angular); en pantallas angostas, uno debajo de otro.
class _SearchBarLayout extends StatelessWidget {
  const _SearchBarLayout({required this.children});
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    if (MediaQuery.sizeOf(context).width < 900) {
      return Wrap(
        spacing: 12,
        runSpacing: 12,
        crossAxisAlignment: WrapCrossAlignment.end,
        children: [
          SizedBox(width: double.infinity, child: children.first),
          ...children.skip(1),
        ],
      );
    }
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      spacing: 12,
      children: [
        Expanded(child: children.first),
        ...children.skip(1),
      ],
    );
  }
}
