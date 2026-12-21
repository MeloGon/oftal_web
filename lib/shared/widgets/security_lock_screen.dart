import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:oftal_web/core/theme/theme.dart';
import 'package:oftal_web/shared/providers/providers.dart';
import 'package:oftal_web/shared/services/authorization_service.dart';
import 'package:oftal_web/shared/ui/ui.dart';
import 'package:oftal_web/shared/utils/supabase_error_message.dart';
import 'package:shadcn_ui/shadcn_ui.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Pantalla / tarjeta de desbloqueo con la contraseña de la cuenta actual.
/// - Muestra el correo solo como texto (sin campo de email ni autofill) para evitar
///   autocompletado en equipos compartidos de mostrador.
/// - Verifica la clave con `AuthorizationService.verifyPassword` (cliente efímero).
class SecurityLockScreen extends ConsumerStatefulWidget {
  const SecurityLockScreen({
    super.key,
    this.title = 'Zona protegida',
    this.description = 'Ingresa tu contraseña de inicio de sesión para continuar.',
    this.submitLabel = 'Desbloquear',
    this.compact = false,
  });

  final String title;
  final String description;
  final String submitLabel;
  final bool compact;

  @override
  ConsumerState<SecurityLockScreen> createState() => _SecurityLockScreenState();
}

class _SecurityLockScreenState extends ConsumerState<SecurityLockScreen> {
  final _password = TextEditingController();
  bool _submitting = false;
  String? _error;

  @override
  void dispose() {
    _password.dispose();
    super.dispose();
  }

  String _resolveSessionEmail(String? profileEmail) {
    final fromProfile = profileEmail?.trim() ?? '';
    if (fromProfile.isNotEmpty) return fromProfile;
    return Supabase.instance.client.auth.currentUser?.email?.trim() ?? '';
  }

  Future<void> _submit() async {
    final pwd = _password.text;
    if (pwd.isEmpty) {
      setState(() => _error = 'Ingresa tu contraseña.');
      return;
    }

    final email = _resolveSessionEmail(ref.read(authProvider).profile?.email);
    if (email.isEmpty) {
      setState(() => _error = 'No se encontró el correo de tu sesión actual.');
      return;
    }

    setState(() {
      _submitting = true;
      _error = null;
    });

    try {
      final ok = await AuthorizationService.verifyPassword(
        email: email,
        password: pwd,
      );
      if (!mounted) return;
      if (!ok) {
        setState(() {
          _submitting = false;
          _error = 'Contraseña incorrecta. Intenta nuevamente.';
        });
        return;
      }
      _password.clear();
      ref.read(securityLockProvider.notifier).unlock();
    } catch (e) {
      if (mounted) {
        setState(() {
          _submitting = false;
          _error = mapSupabaseErrorMessage(e);
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final profileEmail = ref.watch(authProvider.select((s) => s.profile?.email));
    final email = _resolveSessionEmail(profileEmail);

    final card = Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: c.card,
        border: Border.all(color: c.border),
        borderRadius: AppRadius.xl,
        boxShadow: AppShadows.sm,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 16,
        children: [
          Column(
            spacing: 10,
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: c.primarySubtle,
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  LucideIcons.lock,
                  size: 20,
                  color: c.primarySubtleForeground,
                ),
              ),
              Column(
                spacing: 4,
                children: [
                  Text(
                    widget.title,
                    textAlign: TextAlign.center,
                    style: AppText.heading.copyWith(color: c.foreground),
                  ),
                  Text(
                    widget.description,
                    textAlign: TextAlign.center,
                    style: AppText.bodySm.copyWith(color: c.mutedForeground),
                  ),
                ],
              ),
              if (email.isNotEmpty)
                AppBadge(email, tone: BadgeTone.neutral),
            ],
          ),
          if (_error != null) FormError(_error!),
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 6,
            children: [
              Text('Tu contraseña', style: AppText.label.copyWith(color: c.foreground)),
              ShadInput(
                controller: _password,
                obscureText: true,
                autofocus: !widget.compact,
                enabled: !_submitting,
                autofillHints: const <String>[],
                placeholder: const Text('••••••••'),
                onSubmitted: (_) => _submit(),
              ),
            ],
          ),
          ShadButton(
            enabled: !_submitting,
            onPressed: _submitting ? null : _submit,
            child: Text(_submitting ? 'Verificando…' : widget.submitLabel),
          ),
        ],
      ),
    );

    if (widget.compact) return card;

    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 40),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 440),
          child: card,
        ),
      ),
    );
  }
}
