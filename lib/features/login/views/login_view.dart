import 'package:email_validator/email_validator.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:oftal_web/core/constants/app_strings.dart';
import 'package:oftal_web/core/enums/enums.dart';
import 'package:oftal_web/features/login/viewmodels/login_provider.dart';
import 'package:oftal_web/shared/models/snackbar_config_model.dart';
import 'package:oftal_web/core/theme/theme.dart';
import 'package:oftal_web/shared/widgets/widgets.dart';
import 'package:shadcn_ui/shadcn_ui.dart';

class LoginView extends ConsumerStatefulWidget {
  const LoginView({super.key});

  @override
  ConsumerState<LoginView> createState() => _LoginViewState();
}

class _LoginViewState extends ConsumerState<LoginView> {
  final _formKey = GlobalKey<ShadFormState>();

  @override
  Widget build(BuildContext context) {
    final loginState = ref.watch(loginProvider);
    final loginNotifier = ref.watch(loginProvider.notifier);

    ref.listen(loginProvider, (previous, next) {
      if (next.errorMessage.isNotEmpty &&
          previous?.errorMessage != next.errorMessage) {
        _showSnackbar(context, next.snackbarConfig, next.errorMessage);
        Future.microtask(
          () => ref.read(loginProvider.notifier).clearErrorMessage(),
        );
      }
    });

    final c = context.colors;
    final wide = MediaQuery.sizeOf(context).width >= 1024;
    final compact = context.compact;
    void submit() => loginNotifier.onFormSubmit(
      isValid: _formKey.currentState?.validate() ?? false,
    );

    return Center(
      child: SingleChildScrollView(
        padding: EdgeInsets.all(wide ? AppSpace.s12 : AppSpace.s6),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 380),
          child: ShadForm(
            key: _formKey,
            autovalidateMode: ShadAutovalidateMode.onUserInteraction,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: AppSpace.s5,
              children: [
                // ─── Encabezado ──────────────────────────────
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const BrandMark(size: 48),
                    const SizedBox(height: AppSpace.s5),
                    Text(
                      'Inicia sesión',
                      style: AppText.title.copyWith(color: c.foreground),
                    ),
                    const SizedBox(height: AppSpace.s1),
                    Text(
                      'Usa el correo que te dio tu administrador.',
                      style: AppText.body.copyWith(color: c.mutedForeground),
                    ),
                  ],
                ),

                // ─── Campos ──────────────────────────────────
                ShadInputFormField(
                  label: const Text('Correo electrónico'),
                  placeholder: const Text('nombre@optinova.pe'),
                  leading: Icon(
                    LucideIcons.mail,
                    size: AppSizes.icon,
                    color: c.mutedForeground,
                  ),
                  controller: loginNotifier.emailController,
                  keyboardType: TextInputType.emailAddress,
                  onSubmitted: (_) => submit(),
                  validator: (value) {
                    if (!EmailValidator.validate(value)) {
                      return AppStrings.emailInvalid;
                    }
                    return null;
                  },
                ),
                ShadInputFormField(
                  obscureText: loginState.isPasswordVisible,
                  padding: EdgeInsets.fromLTRB(
                    12,
                    compact ? 1 : 3,
                    5,
                    compact ? 1 : 3,
                  ),
                  leading: Icon(
                    LucideIcons.lock,
                    size: AppSizes.icon,
                    color: c.mutedForeground,
                  ),
                  trailing: ShadButton.ghost(
                    width: 22,
                    height: 22,
                    padding: EdgeInsets.zero,
                    onPressed: loginNotifier.togglePasswordVisibility,
                    child: Icon(
                      loginState.isPasswordVisible
                          ? LucideIcons.eye
                          : LucideIcons.eyeOff,
                      size: AppSizes.icon,
                      color: c.mutedForeground,
                    ),
                  ),
                  label: const Text('Contraseña'),
                  controller: loginNotifier.passwordController,
                  onSubmitted: (_) => submit(),
                  validator: (value) {
                    if (value.isEmpty) return AppStrings.passwordRequired;
                    if (value.length < 6) {
                      return AppStrings.passwordMinLength;
                    }
                    return null;
                  },
                ),

                // ─── Ingresar ────────────────────────────────
                ShadButton(
                  height: AppSizes.controlLg,
                  enabled: !(loginState.isLoading),
                  onPressed: loginState.isLoading ? null : submit,
                  leading: loginState.isLoading
                      ? AppSpinner(size: 16, color: c.primaryForeground)
                      : null,
                  trailing: loginState.isLoading
                      ? null
                      : const Icon(LucideIcons.arrowRight, size: AppSizes.icon),
                  child: Text(loginState.isLoading ? 'Ingresando…' : 'Ingresar'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

void _showSnackbar(
  BuildContext context,
  SnackbarConfigModel? snackbarConfig,
  String errorMessage,
) {
  CustomSnackbar().show(
    context,
    snackbarConfig ??
        SnackbarConfigModel(title: 'Error', type: SnackbarEnum.error),
    errorMessage,
  );
}
