import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:oftal_web/core/data/providers/infrastructure_providers.dart';
import 'package:oftal_web/shared/layouts/dashboard/dashboard_nav.dart';
import 'package:oftal_web/shared/models/shared_models.dart';
import 'package:oftal_web/shared/providers/providers.dart';
import 'package:oftal_web/shared/ui/ui.dart';

/// Eliminar/archivar/restaurar según el historial (= `PatientLifecycleActions` de Angular).
/// Sin historial: se borra. Con medidas: se borra, y un vendedor necesita supervisor.
/// Con ventas: solo se archiva, y solo admin o superior. [onDone] refresca quien llama.
abstract final class PatientLifecycleActions {
  static Future<void> askDelete(
    BuildContext context,
    WidgetRef ref,
    PatientModel patient, {
    required VoidCallback onDone,
  }) async {
    final repo = ref.read(patientRepositoryProvider);
    final role = ref.read(authProvider).profile?.role;
    final resolved = await repo.resolveLifecycle(patient.id);
    if (!context.mounted) return;
    final status = resolved.fold((f) {
      showToast(context, tone: ToastTone.danger, title: 'No se pudo revisar el historial', text: f.message);
      return null;
    }, (s) => s);
    if (status == null) return;

    String plural(int n, String one, String many) => n == 1 ? one : many;

    if (status.tier == 'sales') {
      if (!hasRole(role, 'admin')) {
        showToast(
          context,
          tone: ToastTone.danger,
          title: 'No se puede eliminar',
          text: 'Tiene ventas registradas: solo un administrador o superior puede archivarlo.',
        );
        return;
      }
      final n = status.saleCount;
      final ok = await confirmDialog(
        context,
        title: '¿Archivar a ${patient.name}?',
        text:
            'Tiene $n ${plural(n, 'venta', 'ventas')} registrada${plural(n, '', 's')}: no se puede eliminar, pero sí archivar. Deja de aparecer en búsquedas y en Vender; se puede restaurar después.',
        confirmLabel: 'Archivar paciente',
        danger: false,
      );
      if (!ok || !context.mounted) return;
      await _finish(context, ref, patient, onDone);
      return;
    }

    if (status.tier == 'reviews' && !hasRole(role, 'supervisor')) {
      final n = status.reviewCount;
      final ok = await showSupervisorAuthDialog(
        context,
        description:
            '${patient.name} tiene $n ${plural(n, 'medida', 'medidas')} registrada${plural(n, '', 's')}. Se borrarán junto con el paciente.',
        confirmLabel: 'Autorizar y eliminar',
        authorize: (email, password) async => (await repo.applyLifecycle(
          patient.id,
          supervisorEmail: email,
          supervisorPassword: password,
        )).fold((f) => f.message, (_) => null),
      );
      if (ok && context.mounted) {
        showToast(context, tone: ToastTone.success, title: 'Paciente eliminado', text: patient.name);
        onDone();
      }
      return;
    }

    final n = status.reviewCount;
    final ok = await confirmDialog(
      context,
      title: '¿Eliminar a ${patient.name}?',
      text: status.tier == 'reviews'
          ? 'Tiene $n ${plural(n, 'medida', 'medidas')} registrada${plural(n, '', 's')}: se borrarán junto con el paciente. No se puede deshacer.'
          : 'Se borra el registro del paciente y no se puede deshacer. Sus ventas no se eliminan.',
      confirmLabel: 'Eliminar paciente',
    );
    if (!ok || !context.mounted) return;
    await _finish(context, ref, patient, onDone);
  }

  static Future<void> askRestore(
    BuildContext context,
    WidgetRef ref,
    PatientModel patient, {
    required VoidCallback onDone,
  }) async {
    final ok = await confirmDialog(
      context,
      title: '¿Restaurar a ${patient.name}?',
      text: 'Vuelve a aparecer en búsquedas y en Vender.',
      confirmLabel: 'Restaurar paciente',
      danger: false,
    );
    if (!ok || !context.mounted) return;
    final result = await ref.read(patientRepositoryProvider).restorePatient(patient.id);
    if (!context.mounted) return;
    result.fold(
      (f) => showToast(context, tone: ToastTone.danger, title: 'No se pudo restaurar', text: f.message),
      (_) {
        showToast(context, tone: ToastTone.success, title: 'Paciente restaurado', text: patient.name);
        onDone();
      },
    );
  }

  static Future<void> _finish(
    BuildContext context,
    WidgetRef ref,
    PatientModel patient,
    VoidCallback onDone,
  ) async {
    final result = await ref.read(patientRepositoryProvider).applyLifecycle(patient.id);
    if (!context.mounted) return;
    result.fold(
      (f) => showToast(context, tone: ToastTone.danger, title: 'No se pudo completar', text: f.message),
      (r) {
        showToast(
          context,
          tone: ToastTone.success,
          title: r == 'archived' ? 'Paciente archivado' : 'Paciente eliminado',
          text: patient.name,
        );
        onDone();
      },
    );
  }
}
