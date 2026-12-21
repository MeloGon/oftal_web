import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:oftal_web/shared/providers/providers.dart';
import 'package:oftal_web/shared/widgets/security_lock_screen.dart';

/// Envuelve una pantalla protegida por contraseña sin montar [child] mientras siga bloqueada.
class ModuleLockGate extends ConsumerWidget {
  const ModuleLockGate({
    super.key,
    required this.moduleKey,
    required this.child,
    this.title = 'Configuración protegida',
    this.description =
        'Ingresa tu contraseña de inicio de sesión para acceder a esta sección.',
  }) : _isSettingsHub = false;

  const ModuleLockGate.settingsHub({
    super.key,
    required this.child,
  }) : moduleKey = '',
       _isSettingsHub = true,
       title = 'Configuración protegida',
       description =
           'Ingresa tu contraseña de inicio de sesión para entrar a Inventario, Reportes y Administración.';

  final String moduleKey;
  final bool _isSettingsHub;
  final Widget child;
  final String title;
  final String description;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profile = ref.watch(authProvider.select((s) => s.profile));
    final unlocked = ref.watch(securityLockProvider.select((s) => s.unlocked));
    final isProtected = _isSettingsHub
        ? isSettingsHubProtectedForProfile(profile)
        : isModuleProtectedForProfile(profile, moduleKey);

    if (isProtected && !unlocked) {
      return SecurityLockScreen(
        title: title,
        description: description,
      );
    }
    return child;
  }
}
