import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:oftal_web/core/data/datasources/remote/branches_remote_datasource.dart';
import 'package:oftal_web/core/data/providers/infrastructure_providers.dart';
import 'package:oftal_web/core/theme/theme.dart';
import 'package:oftal_web/shared/layouts/dashboard/dashboard_nav.dart';
import 'package:oftal_web/shared/providers/providers.dart';
import 'package:oftal_web/shared/ui/ui.dart';
import 'package:oftal_web/shared/utils/supabase_error_message.dart';
import 'package:shadcn_ui/shadcn_ui.dart';

String _msg(Object e) => mapSupabaseErrorMessage(e);

/// Panel reutilizable de sucursales para una empresa concreta (usado en el Hub de Empresas).
class OrganizationBranchesPanel extends ConsumerWidget {
  const OrganizationBranchesPanel({
    super.key,
    required this.organizationId,
    this.organizationName,
  });

  final String organizationId;
  final String? organizationName;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(branchesProvider);
    final all = async.value ?? const <Branch>[];
    final branches = all.where((b) => b.companyId == organizationId).toList();
    final openCount = branches.where((b) => b.active).length;
    final closedCount = branches.length - openCount;

    Future<void> toggle(Branch b) async {
      if (b.active) {
        final ok = await confirmDialog(
          context,
          title: '¿Cerrar esta sucursal?',
          text:
              '"${b.name}" dejará de ofrecerse al crear ventas, pacientes y revisiones nuevas. Su historial se conserva y puedes reabrirla.',
          confirmLabel: 'Cerrar sucursal',
        );
        if (!ok) return;
      }
      try {
        await ref.read(branchesRemoteDataSourceProvider).update(b.id, active: !b.active);
        await ref.read(branchesProvider.notifier).reload();
        if (context.mounted) {
          showToast(
            context,
            tone: ToastTone.success,
            title: b.active ? 'Sucursal cerrada' : 'Sucursal reabierta',
          );
        }
      } catch (e) {
        if (context.mounted) {
          showToast(context, tone: ToastTone.danger, title: 'No se pudo completar', text: _msg(e));
        }
      }
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpace.s4,
      children: [
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 12,
          runSpacing: 12,
          children: [
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                AppBadge('$openCount ${openCount == 1 ? 'abierta' : 'abiertas'}', tone: BadgeTone.success),
                if (closedCount > 0)
                  AppBadge('$closedCount ${closedCount == 1 ? 'cerrada' : 'cerradas'}', tone: BadgeTone.neutral),
              ],
            ),
            ShadButton(
              onPressed: () => _showBranchForm(context, companyId: organizationId),
              leading: const Icon(LucideIcons.plus, size: 16),
              child: const Text('Nueva sucursal'),
            ),
          ],
        ),
        if (async.hasError) FormError(_msg(async.error!)),
        if (!async.hasValue && async.isLoading)
          AppTable(
            minWidth: 320,
            columns: const [AppColumn('Sucursal', flex: 4), AppColumn('Estado', flex: 2), AppColumn('', width: 56)],
            rows: [
              for (var i = 0; i < 3; i++)
                const [Skeleton(width: 128, height: 12), Skeleton(width: 64, height: 20), SizedBox.shrink()],
            ],
          )
        else if (branches.isEmpty && !async.hasError)
          SectionCard(
            padding: EdgeInsets.zero,
            child: EmptyStateView(
              icon: LucideIcons.store,
              title: 'Sin sucursales',
              text: (organizationName?.isNotEmpty ?? false)
                  ? 'Todavía no hay sucursales registradas en $organizationName.'
                  : 'Todavía no hay sucursales registradas.',
            ),
          )
        else
          AppTable(
            busy: async.isLoading && async.hasValue,
            minWidth: 320,
            columns: const [
              AppColumn('Sucursal', flex: 4),
              AppColumn('Estado', flex: 2),
              AppColumn('', width: 56, alignEnd: true),
            ],
            rows: [
              for (final b in branches)
                [
                  Opacity(opacity: b.active ? 1 : 0.6, child: Text(b.name, style: const TextStyle(fontWeight: FontWeight.w500))),
                  Opacity(
                    opacity: b.active ? 1 : 0.6,
                    child: AppBadge(b.active ? 'Abierta' : 'Cerrada', tone: b.active ? BadgeTone.success : BadgeTone.neutral),
                  ),
                  RowMenu(
                    items: [
                      RowMenuItem('Renombrar', () => _showBranchForm(context, branch: b)),
                      RowMenuItem(b.active ? 'Cerrar' : 'Reabrir', () => toggle(b)),
                    ],
                  ),
                ],
            ],
          ),
      ],
    );
  }
}

/// Sucursales (= `branches.page` de Angular). Un admin ve las de su empresa; un megadmin
/// las de todas (agrupadas por empresa) y además puede crear empresas.
class BranchesView extends ConsumerWidget {
  const BranchesView({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(branchesProvider);
    final isMegadmin = hasRole(ref.watch(authProvider.select((s) => s.profile?.role)), 'megadmin');
    final c = context.colors;

    final groups = <String, List<Branch>>{};
    for (final b in async.value ?? const <Branch>[]) {
      groups.putIfAbsent(b.companyId, () => []).add(b);
    }

    Future<void> toggle(Branch b) async {
      if (b.active) {
        final ok = await confirmDialog(
          context,
          title: '¿Cerrar esta sucursal?',
          text: '"${b.name}" dejará de ofrecerse al crear ventas, pacientes y revisiones nuevas. Su historial se conserva y puedes reabrirla.',
          confirmLabel: 'Cerrar sucursal',
        );
        if (!ok) return;
      }
      try {
        await ref.read(branchesRemoteDataSourceProvider).update(b.id, active: !b.active);
        await ref.read(branchesProvider.notifier).reload();
        if (context.mounted) showToast(context, tone: ToastTone.success, title: b.active ? 'Sucursal cerrada' : 'Sucursal reabierta');
      } catch (e) {
        if (context.mounted) showToast(context, tone: ToastTone.danger, title: 'No se pudo completar', text: _msg(e));
      }
    }

    Widget table(List<Branch> branches) => AppTable(
      busy: async.isLoading && async.hasValue,
      minWidth: 320,
      columns: const [AppColumn('Sucursal', flex: 4), AppColumn('Estado', flex: 2), AppColumn('', width: 56, alignEnd: true)],
      rows: [
        for (final b in branches)
          [
            Opacity(opacity: b.active ? 1 : 0.6, child: Text(b.name, style: const TextStyle(fontWeight: FontWeight.w500))),
            Opacity(opacity: b.active ? 1 : 0.6, child: AppBadge(b.active ? 'Abierta' : 'Cerrada', tone: b.active ? BadgeTone.success : BadgeTone.neutral)),
            RowMenu(
              items: [
                RowMenuItem('Renombrar', () => _showBranchForm(context, branch: b)),
                RowMenuItem(b.active ? 'Cerrar' : 'Reabrir', () => toggle(b)),
              ],
            ),
          ],
      ],
    );

    return SingleChildScrollView(
      padding: EdgeInsets.all(MediaQuery.sizeOf(context).width >= 768 ? 24 : 16),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: AppSizes.contentMax),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: AppSpace.s4,
            children: [
              if (isMegadmin)
                Align(
                  alignment: Alignment.centerRight,
                  child: ShadButton.outline(
                    onPressed: () => showCompanyWizardDialog(context),
                    leading: const Icon(LucideIcons.building2, size: 16),
                    child: const Text('Nueva empresa'),
                  ),
                ),
              if (async.hasError) FormError(_msg(async.error!)),
              if (!async.hasValue && async.isLoading)
                AppTable(
                  minWidth: 320,
                  columns: const [AppColumn('Sucursal', flex: 4), AppColumn('Estado', flex: 2), AppColumn('', width: 56)],
                  rows: [for (var i = 0; i < 3; i++) const [Skeleton(width: 128, height: 12), Skeleton(width: 64, height: 20), SizedBox.shrink()]],
                )
              else if (groups.isEmpty && !async.hasError)
                const SectionCard(padding: EdgeInsets.zero, child: EmptyStateView(icon: LucideIcons.store, title: 'Sin sucursales', text: 'Todavía no hay sucursales registradas.'))
              else
                for (final g in groups.entries)
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    spacing: AppSpace.s2,
                    children: [
                      Row(
                        children: [
                          Expanded(child: Text(g.value.first.companyName, style: AppText.heading.copyWith(color: c.foreground))),
                          ShadButton(
                            onPressed: () => _showBranchForm(context, companyId: g.key),
                            leading: const Icon(LucideIcons.plus, size: 16),
                            child: const Text('Nueva sucursal'),
                          ),
                        ],
                      ),
                      table(g.value),
                    ],
                  ),
            ],
          ),
        ),
      ),
    );
  }
}

Future<void> _showBranchForm(BuildContext context, {Branch? branch, String? companyId}) async {
  final title = await showAppDialog<String>(context, (_) => _BranchForm(branch: branch, companyId: companyId));
  if (title != null && context.mounted) showToast(context, tone: ToastTone.success, title: title);
}

class _BranchForm extends ConsumerStatefulWidget {
  const _BranchForm({this.branch, this.companyId});
  final Branch? branch;
  final String? companyId;

  @override
  ConsumerState<_BranchForm> createState() => _BranchFormState();
}

class _BranchFormState extends ConsumerState<_BranchForm> {
  final _form = GlobalKey<ShadFormState>();
  late final _name = TextEditingController(text: widget.branch?.name ?? '');
  bool _saving = false;
  String? _error;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!(_form.currentState?.validate() ?? false)) return;
    final name = _name.text.trim().toUpperCase();
    final b = widget.branch;
    if (b != null && name == b.name) return Navigator.of(context).pop();
    setState(() {
      _saving = true;
      _error = null;
    });
    final ds = ref.read(branchesRemoteDataSourceProvider);
    try {
      b == null ? await ds.create(name, companyId: widget.companyId) : await ds.update(b.id, name: name);
      await ref.read(branchesProvider.notifier).reload();
      if (!mounted) return;
      Navigator.of(context).pop(b == null ? 'Sucursal creada' : 'Sucursal renombrada');
    } catch (e) {
      if (mounted) {
        setState(() {
          _saving = false;
          _error = _msg(e);
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final editing = widget.branch != null;
    return AppDialogFrame(
      width: 440,
      title: editing ? 'Renombrar sucursal' : 'Nueva sucursal',
      description: editing ? 'El nombre nuevo también se aplica a su historial.' : null,
      body: ShadForm(
        key: _form,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 16,
          children: [
            ShadInputFormField(
              label: const Text('Nombre *'),
              controller: _name,
              autofocus: true,
              inputFormatters: [LengthLimitingTextInputFormatter(60)],
              description: Text('Se guarda en mayúsculas.', style: AppText.caption.copyWith(fontWeight: FontWeight.w400, color: c.mutedForeground)),
              validator: (v) => v.trim().isEmpty ? 'Ingresa el nombre.' : null,
              onSubmitted: (_) => _submit(),
            ),
            if (_error != null) FormError(_error!),
          ],
        ),
      ),
      actions: [
        ShadButton.ghost(onPressed: () => Navigator.of(context).pop(), child: const Text('Cancelar')),
        ShadButton(enabled: !_saving, onPressed: _saving ? null : _submit, child: Text(_saving ? 'Guardando…' : editing ? 'Renombrar' : 'Crear sucursal')),
      ],
    );
  }
}

/// Abre el wizard de 3 pasos para crear una nueva empresa (reutilizado en Sucursales y Hub de Empresas).
Future<bool> showCompanyWizardDialog(BuildContext context) async {
  final ok = await showAppDialog<bool>(context, (_) => const _CompanyWizard());
  if (ok == true && context.mounted) {
    showToast(
      context,
      tone: ToastTone.success,
      title: 'Empresa creada',
      text: 'Ya puede entrar su administrador.',
    );
    return true;
  }
  return false;
}

/// Alta de empresa en 3 pasos: empresa, primera sucursal y administrador. Todo se manda
/// junto al final, así no queda una empresa a medias si se cierra el diálogo.
class _CompanyWizard extends ConsumerStatefulWidget {
  const _CompanyWizard();

  @override
  ConsumerState<_CompanyWizard> createState() => _CompanyWizardState();
}

class _CompanyWizardState extends ConsumerState<_CompanyWizard> {
  static const _titles = ['La empresa', 'Su primera sucursal', 'Su administrador'];
  final _forms = [GlobalKey<ShadFormState>(), GlobalKey<ShadFormState>(), GlobalKey<ShadFormState>()];
  final _name = TextEditingController();
  final _branch = TextEditingController();
  final _adminName = TextEditingController();
  final _adminEmail = TextEditingController();
  final _adminPassword = TextEditingController();
  int _step = 0;
  bool _saving = false;
  String? _error;

  @override
  void dispose() {
    for (final c in [_name, _branch, _adminName, _adminEmail, _adminPassword]) {
      c.dispose();
    }
    super.dispose();
  }

  bool get _isLast => _step == _titles.length - 1;

  Future<void> _next() async {
    if (!(_forms[_step].currentState?.validate() ?? false)) return;
    if (!_isLast) return setState(() => _step++);
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await ref.read(branchesRemoteDataSourceProvider).createCompany(
        name: _name.text.trim(),
        branch: _branch.text.trim().toUpperCase(),
        adminName: _adminName.text.trim(),
        adminEmail: _adminEmail.text.trim(),
        adminPassword: _adminPassword.text,
      );
      await ref.read(branchesProvider.notifier).reload();
      ref.invalidate(organizationsListProvider);
      if (mounted) Navigator.of(context).pop(true);
    } catch (e) {
      if (mounted) {
        setState(() {
          _saving = false;
          _error = _msg(e);
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    Text hint(String t) => Text(t, style: AppText.caption.copyWith(fontWeight: FontWeight.w400, color: c.mutedForeground));
    final steps = [
      [
        ShadInputFormField(
          label: const Text('Nombre de la empresa *'),
          controller: _name,
          autofocus: true,
          inputFormatters: [LengthLimitingTextInputFormatter(100)],
          validator: (v) => v.trim().isEmpty ? 'Ingresa el nombre de la empresa.' : null,
        ),
      ],
      [
        ShadInputFormField(
          label: const Text('Nombre de la primera sucursal *'),
          controller: _branch,
          autofocus: true,
          inputFormatters: [LengthLimitingTextInputFormatter(60)],
          description: hint('Toda empresa nace con una sucursal. Después podrás crear más. Se guarda en mayúsculas.'),
          validator: (v) => v.trim().isEmpty ? 'Ingresa el nombre de la sucursal.' : null,
        ),
      ],
      [
        ShadInputFormField(label: const Text('Nombre *'), controller: _adminName, autofocus: true, validator: (v) => v.trim().isEmpty ? 'Ingresa el nombre.' : null),
        ShadInputFormField(
          label: const Text('Correo *'),
          controller: _adminEmail,
          keyboardType: TextInputType.emailAddress,
          validator: (v) => v.trim().isEmpty ? 'Ingresa el correo.' : !v.contains('@') ? 'Correo inválido.' : null,
        ),
        ShadInputFormField(
          label: const Text('Contraseña *'),
          controller: _adminPassword,
          obscureText: true,
          description: hint('Es el administrador de la empresa: podrá crear y cerrar sus sucursales.'),
          validator: (v) => v.isEmpty ? 'Ingresa una contraseña.' : v.length < 6 ? 'Debe tener al menos 6 caracteres.' : null,
        ),
      ],
    ];
    return AppDialogFrame(
      width: 480,
      title: 'Nueva empresa',
      description: 'Paso ${_step + 1} de ${_titles.length} · ${_titles[_step]}',
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 16,
        children: [
          ShadForm(
            key: _forms[_step],
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, spacing: 16, children: steps[_step]),
          ),
          if (_error != null) FormError(_error!),
        ],
      ),
      actions: [
        _step == 0
            ? ShadButton.ghost(onPressed: () => Navigator.of(context).pop(), child: const Text('Cancelar'))
            : ShadButton.ghost(onPressed: _saving ? null : () => setState(() => _step--), child: const Text('Anterior')),
        ShadButton(enabled: !_saving, onPressed: _saving ? null : _next, child: Text(_saving ? 'Creando…' : _isLast ? 'Crear empresa' : 'Siguiente')),
      ],
    );
  }
}
