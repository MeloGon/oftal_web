import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:oftal_web/core/theme/theme.dart';
import 'package:oftal_web/features/settings/viewmodels/audit_logs_provider.dart';
import 'package:oftal_web/shared/ui/ui.dart';
import 'package:shadcn_ui/shadcn_ui.dart';

const _actionLabels = {
  'create_resin': 'Crear resina',
  'update_resin': 'Editar resina',
  'delete_resin': 'Eliminar resina',
  'archive_resin': 'Archivar resina',
  'create_mount': 'Crear armazón',
  'update_mount': 'Editar armazón',
  'delete_mount': 'Eliminar armazón',
  'archive_mount': 'Archivar armazón',
  'create_sale': 'Crear venta',
  'delete_sale': 'Eliminar venta',
  'change_date': 'Cambiar fecha',
  'register_payment': 'Registrar pago',
  'create_seller': 'Crear vendedor',
  'update_seller': 'Editar vendedor',
  'delete_seller': 'Eliminar vendedor',
  'set_role_module_permission': 'Cambiar permiso de módulo',
  'reset_role_module_permissions': 'Restablecer permisos por rol',
  'update_security_lock': 'Cambiar bloqueo de seguridad',
};

/// `{a: 1, b: 2}` → "a: 1 · b: 2".
String _detail(Map<String, dynamic> d) {
  final t = d.entries.map((e) => '${e.key}: ${e.value is Map || e.value is List ? jsonEncode(e.value) : e.value}').join(' · ');
  return t.isEmpty ? '—' : t;
}

/// Auditoría (= `audit-logs.page` de Angular).
class AuditLogsView extends ConsumerStatefulWidget {
  const AuditLogsView({super.key});

  @override
  ConsumerState<AuditLogsView> createState() => _AuditLogsViewState();
}

class _AuditLogsViewState extends ConsumerState<AuditLogsView> {
  final _text = TextEditingController();

  @override
  void initState() {
    super.initState();
    // "Ver auditoría" de Usuarios llega con ?q=<correo>.
    final q = GoRouter.of(context).routeInformationProvider.value.uri.queryParameters['q'];
    if (q != null && q.isNotEmpty) {
      _text.text = q;
      Future.microtask(() => ref.read(auditLogsProvider.notifier).search(q));
    }
  }

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final st = ref.watch(auditLogsProvider);
    final n = ref.read(auditLogsProvider.notifier);
    final c = context.colors;
    final s = st.stats;
    final wide = MediaQuery.sizeOf(context).width >= 900;
    final dt = DateFormat('dd/MM/yyyy HH:mm');
    final kpis = [
      StatCard(label: 'Registros', value: s == null ? '—' : '${s.total}', icon: LucideIcons.shieldCheck),
      StatCard(label: 'Más antiguo', value: s?.oldest == null ? '—' : DateFormat('dd/MM/yyyy').format(s!.oldest!), icon: LucideIcons.clock, tone: StatTone.info),
      StatCard(
        label: 'Por limpiar (> 3 meses)',
        value: s == null ? '—' : '${s.pendingCleanup}',
        icon: LucideIcons.trash2,
        tone: StatTone.warning,
        caption: 'El cron las borra el 1.° de cada mes.',
      ),
    ];

    return SingleChildScrollView(
      padding: EdgeInsets.all(MediaQuery.sizeOf(context).width >= 768 ? 24 : 16),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: AppSizes.contentMax),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: AppSpace.s4,
            children: [
              wide
                  ? IntrinsicHeight(child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, spacing: 12, children: [for (final k in kpis) Expanded(child: k)]))
                  : Column(crossAxisAlignment: CrossAxisAlignment.stretch, spacing: 12, children: kpis),
              SectionCard(
                padding: const EdgeInsets.all(AppSpace.s4),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  spacing: 12,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        spacing: 6,
                        children: [
                          Text('Buscar', style: AppText.label.copyWith(color: c.foreground)),
                          ShadInput(
                            controller: _text,
                            placeholder: const Text('Acción, entidad, ID o correo'),
                            leading: Icon(LucideIcons.search, size: 16, color: c.mutedForeground),
                            onSubmitted: (_) => n.search(_text.text),
                          ),
                        ],
                      ),
                    ),
                    ShadButton(onPressed: () => n.search(_text.text), child: const Text('Buscar')),
                  ],
                ),
              ),
              if (st.error != null) FormError(st.error!),
              if (st.loaded && st.items.isEmpty && st.error == null)
                const SectionCard(
                  padding: EdgeInsets.zero,
                  child: EmptyStateView(icon: LucideIcons.shieldCheck, title: 'Sin registros', text: 'No hay movimientos con este filtro.'),
                )
              else
                AppTable(
                  busy: st.loading && st.loaded,
                  columns: const [
                    AppColumn('Fecha', flex: 2),
                    AppColumn('Acción', flex: 2),
                    AppColumn('Entidad', flex: 3),
                    AppColumn('Usuario', flex: 3),
                    AppColumn('Detalle', flex: 6),
                  ],
                  rows: !st.loaded
                      ? [for (var i = 0; i < 8; i++) const [Skeleton(width: 96, height: 12), Skeleton(width: 112, height: 12), Skeleton(width: 80, height: 12), Skeleton(width: 144, height: 12), Skeleton(width: 224, height: 12)]]
                      : [
                          for (final e in st.items)
                            [
                              Text(dt.format(e.createdAt)),
                              Text(_actionLabels[e.action] ?? e.action, style: const TextStyle(fontWeight: FontWeight.w500)),
                              Text.rich(
                                TextSpan(children: [
                                  TextSpan(text: '${e.entity} '),
                                  TextSpan(text: '#${e.entityId}', style: TextStyle(color: c.mutedForeground)),
                                ]),
                                overflow: TextOverflow.ellipsis,
                              ),
                              Text(e.userEmail.isEmpty ? '—' : e.userEmail, overflow: TextOverflow.ellipsis, style: TextStyle(color: c.mutedForeground)),
                              Tooltip(
                                message: _detail(e.detail),
                                child: Text(_detail(e.detail), maxLines: 1, overflow: TextOverflow.ellipsis, style: AppText.caption.copyWith(color: c.mutedForeground)),
                              ),
                            ],
                        ],
                  footer: st.loaded ? Paginator(page: st.page, pageSize: st.pageSize, total: st.total, onPage: n.goToPage, onPageSize: n.changePageSize) : null,
                ),
            ],
          ),
        ),
      ),
    );
  }
}
