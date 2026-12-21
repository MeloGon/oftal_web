import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:oftal_web/core/data/datasources/remote/users_remote_datasource.dart';
import 'package:oftal_web/core/theme/theme.dart';
import 'package:oftal_web/features/settings/viewmodels/users_management_provider.dart';
import 'package:oftal_web/router/router_name.dart';
import 'package:oftal_web/shared/layouts/dashboard/dashboard_nav.dart';
import 'package:oftal_web/shared/providers/providers.dart';
import 'package:oftal_web/shared/ui/ui.dart';
import 'package:shadcn_ui/shadcn_ui.dart';

const _roleTones = {
  'vendedor': BadgeTone.neutral,
  'supervisor': BadgeTone.info,
  'admin': BadgeTone.primary,
  'megadmin': BadgeTone.success,
};

String _two(int n) => n.toString().padLeft(2, '0');
String _dateTime(DateTime d) => '${_two(d.day)}/${_two(d.month)}/${d.year} ${_two(d.hour)}:${_two(d.minute)}';

/// Usuarios (= `users.page` de Angular). Solo megadmin.
class UsersManagementView extends ConsumerWidget {
  const UsersManagementView({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final st = ref.watch(usersManagementProvider);
    final n = ref.read(usersManagementProvider.notifier);
    final c = context.colors;
    final selfId = ref.watch(authProvider.select((s) => s.profile?.id));

    Future<void> toggleActive(ManagedUser u) async {
      if (u.active) {
        final ok = await confirmDialog(
          context,
          title: '¿Desactivar a ${u.name}?',
          text: 'No podrá iniciar sesión hasta que lo vuelvas a activar. Sus ventas y registros se conservan.',
          confirmLabel: 'Desactivar usuario',
        );
        if (!ok) return;
      }
      final error = await n.setActive(u.id, !u.active);
      if (!context.mounted) return;
      error == null
          ? showToast(context, tone: ToastTone.success, title: u.active ? 'Usuario desactivado' : 'Usuario activado', text: u.name)
          : showToast(context, tone: ToastTone.danger, title: 'No se pudo cambiar', text: error);
    }

    return SingleChildScrollView(
      padding: EdgeInsets.all(MediaQuery.sizeOf(context).width >= 768 ? 24 : 16),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: AppSizes.contentMax),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: AppSpace.s4,
            children: [
              Align(
                alignment: Alignment.centerRight,
                child: ShadButton(
                  onPressed: () => _showUserForm(context),
                  leading: const Icon(LucideIcons.plus, size: 16),
                  child: const Text('Nuevo usuario'),
                ),
              ),
              if (st.error != null) FormError(st.error!),
              if (st.loaded && st.users.isEmpty && st.error == null)
                const SectionCard(padding: EdgeInsets.zero, child: EmptyStateView(icon: LucideIcons.users, title: 'Sin usuarios', text: 'No hay usuarios registrados.'))
              else
                AppTable(
                  busy: st.loading && st.loaded,
                  columns: const [
                    AppColumn('Usuario', flex: 3),
                    AppColumn('Correo', flex: 4),
                    AppColumn('Sucursal', flex: 2),
                    AppColumn('Rol', flex: 2),
                    AppColumn('Último acceso', flex: 3),
                    AppColumn('Estado', flex: 2),
                    AppColumn('', width: 56, alignEnd: true),
                  ],
                  rows: !st.loaded
                      ? [
                          for (var i = 0; i < 4; i++)
                            const [
                              Row(spacing: 10, children: [Skeleton(width: 32, height: 32), Skeleton(width: 128, height: 12)]),
                              Skeleton(width: 160, height: 12),
                              Skeleton(width: 96, height: 12),
                              Skeleton(width: 80, height: 20),
                              Skeleton(width: 112, height: 12),
                              Skeleton(width: 80, height: 20),
                              SizedBox.shrink(),
                            ],
                        ]
                      : [
                          for (final u in st.users)
                            [
                              for (final cell in [
                                Row(
                                  spacing: 10,
                                  children: [
                                    AppAvatar(u.name),
                                    Flexible(child: Text(u.name.isEmpty ? 'Sin nombre' : u.name, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w500))),
                                    if (u.id == selfId) Text('(tú)', style: AppText.caption.copyWith(color: c.mutedForeground)),
                                  ],
                                ),
                                Text(u.email.isEmpty ? '—' : u.email, overflow: TextOverflow.ellipsis, style: TextStyle(color: c.mutedForeground)),
                                Text(u.branch.isEmpty ? 'Sin sucursal' : u.branch),
                                AppBadge(roleLabels[u.role] ?? u.role, tone: _roleTones[u.role] ?? BadgeTone.neutral),
                                Text(u.lastSignInAt == null ? 'Nunca' : _dateTime(u.lastSignInAt!), style: TextStyle(color: c.mutedForeground)),
                                AppBadge(u.active ? 'Activo' : 'Desactivado', tone: u.active ? BadgeTone.success : BadgeTone.neutral),
                              ])
                                Opacity(opacity: u.active ? 1 : 0.6, child: cell),
                              RowMenu(
                                items: [
                                  RowMenuItem('Editar', () => _showUserForm(context, user: u, isSelf: u.id == selfId)),
                                  RowMenuItem('Restablecer contraseña', () => _showResetPassword(context, u)),
                                  if (u.id != selfId) RowMenuItem(u.active ? 'Desactivar' : 'Activar', () => toggleActive(u)),
                                  RowMenuItem('Ver auditoría', () => context.go('${RouterName.auditLogs}?q=${Uri.encodeQueryComponent(u.email)}')),
                                ],
                              ),
                            ],
                        ],
                ),
            ],
          ),
        ),
      ),
    );
  }
}

Future<void> _showUserForm(BuildContext context, {ManagedUser? user, bool isSelf = false}) async {
  final ok = await showAppDialog<bool>(context, (_) => _UserForm(user: user, isSelf: isSelf));
  if (ok == true && context.mounted) {
    showToast(context, tone: ToastTone.success, title: user == null ? 'Usuario creado' : 'Usuario actualizado');
  }
}

class _UserForm extends ConsumerStatefulWidget {
  const _UserForm({this.user, required this.isSelf});
  final ManagedUser? user;
  final bool isSelf;

  @override
  ConsumerState<_UserForm> createState() => _UserFormState();
}

class _UserFormState extends ConsumerState<_UserForm> {
  final _form = GlobalKey<ShadFormState>();
  late final u = widget.user;
  late final _name = TextEditingController(text: u?.name ?? '');
  final _email = TextEditingController();
  final _password = TextEditingController();
  late String _branch = u?.branch ?? '';
  late String _role = u?.role ?? 'vendedor';
  bool _saving = false;
  String? _error;

  @override
  void dispose() {
    for (final c in [_name, _email, _password]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _submit() async {
    if (!(_form.currentState?.validate() ?? false)) return;
    setState(() {
      _saving = true;
      _error = null;
    });
    final n = ref.read(usersManagementProvider.notifier);
    final error = u == null
        ? await n.create(name: _name.text.trim(), email: _email.text.trim(), password: _password.text, branch: _branch, role: _role)
        : await n.update(u!.id, name: _name.text.trim(), branch: _branch, role: _role);
    if (!mounted) return;
    error == null
        ? Navigator.of(context).pop(true)
        : setState(() {
            _saving = false;
            _error = error;
          });
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    Widget labeled(String label, Widget field, {String? hint}) => Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 6,
      children: [
        Text(label, style: AppText.label.copyWith(color: c.foreground)),
        field,
        if (hint != null) Text(hint, style: AppText.caption.copyWith(fontWeight: FontWeight.w400, color: c.mutedForeground)),
      ],
    );
    return AppDialogFrame(
      width: 520,
      title: u == null ? 'Nuevo usuario' : 'Editar usuario',
      body: ShadForm(
        key: _form,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 16,
          children: [
            ShadInputFormField(label: const Text('Nombre *'), controller: _name, validator: (v) => v.trim().isEmpty ? 'Ingresa el nombre.' : null),
            if (u == null) ...[
              ShadInputFormField(
                label: const Text('Correo *'),
                controller: _email,
                keyboardType: TextInputType.emailAddress,
                validator: (v) => v.trim().isEmpty ? 'Ingresa el correo.' : !v.contains('@') ? 'Correo inválido.' : null,
              ),
              ShadInputFormField(
                label: const Text('Contraseña *'),
                controller: _password,
                obscureText: true,
                validator: (v) => v.isEmpty ? 'Ingresa una contraseña.' : v.length < 6 ? 'Debe tener al menos 6 caracteres.' : null,
              ),
            ],
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 16,
              children: [
                Expanded(
                  child: labeled(
                    'Sucursal',
                    ShadSelect<String>(
                      initialValue: _branch,
                      selectedOptionBuilder: (context, v) => Text(v.isEmpty ? 'Sin sucursal' : v),
                      onChanged: (v) => setState(() => _branch = v ?? ''),
                      options: [
                        const ShadOption(value: '', child: Text('Sin sucursal')),
                        for (final b in ref.watch(openBranchNamesProvider)) ShadOption(value: b, child: Text(b)),
                      ],
                    ),
                  ),
                ),
                Expanded(
                  child: labeled(
                    'Rol',
                    ShadSelect<String>(
                      enabled: !widget.isSelf,
                      initialValue: _role,
                      selectedOptionBuilder: (context, v) => Text(roleLabels[v] ?? v),
                      onChanged: (v) => setState(() => _role = v ?? _role),
                      options: [for (final r in roles) ShadOption(value: r, child: Text(roleLabels[r] ?? r))],
                    ),
                    hint: widget.isSelf ? 'No puedes cambiar tu propio rol.' : null,
                  ),
                ),
              ],
            ),
            if (_error != null) FormError(_error!),
          ],
        ),
      ),
      actions: [
        ShadButton.ghost(onPressed: () => Navigator.of(context).pop(false), child: const Text('Cancelar')),
        ShadButton(enabled: !_saving, onPressed: _saving ? null : _submit, child: Text(_saving ? 'Guardando…' : u == null ? 'Crear usuario' : 'Guardar cambios')),
      ],
    );
  }
}

Future<void> _showResetPassword(BuildContext context, ManagedUser user) async {
  final ok = await showAppDialog<bool>(context, (_) => _ResetPassword(user: user));
  if (ok == true && context.mounted) showToast(context, tone: ToastTone.success, title: 'Contraseña restablecida', text: user.name);
}

class _ResetPassword extends ConsumerStatefulWidget {
  const _ResetPassword({required this.user});
  final ManagedUser user;

  @override
  ConsumerState<_ResetPassword> createState() => _ResetPasswordState();
}

class _ResetPasswordState extends ConsumerState<_ResetPassword> {
  final _form = GlobalKey<ShadFormState>();
  final _password = TextEditingController();
  final _confirm = TextEditingController();
  bool _saving = false;
  String? _error;

  @override
  void dispose() {
    _password.dispose();
    _confirm.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!(_form.currentState?.validate() ?? false)) return;
    setState(() {
      _saving = true;
      _error = null;
    });
    final error = await ref.read(usersManagementProvider.notifier).resetPassword(widget.user.id, _password.text);
    if (!mounted) return;
    error == null
        ? Navigator.of(context).pop(true)
        : setState(() {
            _saving = false;
            _error = error;
          });
  }

  @override
  Widget build(BuildContext context) {
    return AppDialogFrame(
      width: 440,
      title: 'Restablecer contraseña',
      description: widget.user.email,
      body: ShadForm(
        key: _form,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 16,
          children: [
            ShadInputFormField(
              label: const Text('Contraseña nueva *'),
              controller: _password,
              obscureText: true,
              validator: (v) => v.isEmpty ? 'Ingresa una contraseña.' : v.length < 6 ? 'Debe tener al menos 6 caracteres.' : null,
            ),
            ShadInputFormField(
              label: const Text('Confirmar contraseña *'),
              controller: _confirm,
              obscureText: true,
              validator: (v) => v.isEmpty ? 'Confirma la contraseña.' : v != _password.text ? 'Las contraseñas no coinciden.' : null,
            ),
            if (_error != null) FormError(_error!),
          ],
        ),
      ),
      actions: [
        ShadButton.ghost(onPressed: () => Navigator.of(context).pop(false), child: const Text('Cancelar')),
        ShadButton(enabled: !_saving, onPressed: _saving ? null : _submit, child: Text(_saving ? 'Guardando…' : 'Restablecer')),
      ],
    );
  }
}
