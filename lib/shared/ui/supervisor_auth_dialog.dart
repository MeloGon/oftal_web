// C-23 Supervisor auth dialog
import 'package:flutter/material.dart';
import 'package:oftal_web/core/theme/theme.dart';
import 'package:oftal_web/shared/ui/app_dialog.dart';
import 'package:shadcn_ui/shadcn_ui.dart';

/// Pide correo y contraseña de un supervisor y llama a [authorize]; si devuelve un
/// mensaje de error, lo muestra y deja reintentar. Devuelve true si se autorizó.
Future<bool> showSupervisorAuthDialog(
  BuildContext context, {
  required String description,
  required String confirmLabel,
  required Future<String?> Function(String email, String password) authorize,
}) async {
  final ok = await showAppDialog<bool>(
    context,
    (_) => _SupervisorAuth(description: description, confirmLabel: confirmLabel, authorize: authorize),
  );
  return ok ?? false;
}

class _SupervisorAuth extends StatefulWidget {
  const _SupervisorAuth({required this.description, required this.confirmLabel, required this.authorize});
  final String description;
  final String confirmLabel;
  final Future<String?> Function(String email, String password) authorize;

  @override
  State<_SupervisorAuth> createState() => _SupervisorAuthState();
}

class _SupervisorAuthState extends State<_SupervisorAuth> {
  final _form = GlobalKey<ShadFormState>();
  final _email = TextEditingController();
  final _password = TextEditingController();
  bool _saving = false;
  String? _error;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!(_form.currentState?.validate() ?? false)) return;
    setState(() {
      _saving = true;
      _error = null;
    });
    final error = await widget.authorize(_email.text.trim(), _password.text);
    if (!mounted) return;
    if (error == null) {
      Navigator.of(context).pop(true);
    } else {
      setState(() {
        _saving = false;
        _error = error;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return AppDialogFrame(
      width: 480,
      title: 'Autorización de un supervisor',
      description:
          '${widget.description} Pide a un supervisor que ponga su correo y contraseña para continuar; tu sesión no se cierra.',
      body: ShadForm(
        key: _form,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: AppSpace.s4,
          children: [
            ShadInputFormField(
              label: const Text('Correo del supervisor *'),
              controller: _email,
              keyboardType: TextInputType.emailAddress,
              validator: (v) => v.trim().isEmpty
                  ? 'Escribe el correo.'
                  : !v.contains('@')
                  ? 'Correo inválido.'
                  : null,
            ),
            ShadInputFormField(
              label: const Text('Contraseña *'),
              controller: _password,
              obscureText: true,
              onSubmitted: (_) => _submit(),
              validator: (v) => v.isEmpty ? 'Escribe la contraseña.' : null,
            ),
            if (_error != null) FormError(_error!),
          ],
        ),
      ),
      actions: [
        ShadButton.ghost(onPressed: () => Navigator.of(context).pop(false), child: const Text('Cancelar')),
        ShadButton(
          enabled: !(_saving),
          onPressed: _saving ? null : _submit,
          child: Text(_saving ? 'Verificando…' : widget.confirmLabel),
        ),
      ],
    );
  }
}
