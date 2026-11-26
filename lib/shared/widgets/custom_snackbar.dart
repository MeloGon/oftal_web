import 'package:oftal_web/shared/ui/toast.dart';
import 'package:flutter/material.dart';
import 'package:oftal_web/core/enums/enums.dart';
import 'package:oftal_web/shared/models/snackbar_config_model.dart';

class CustomSnackbar {
  void show(
    BuildContext context,
    SnackbarConfigModel snackbarConfig,
    String errorMessage,
  ) {
    if (errorMessage == 'Invalid login credentials') {
      errorMessage = 'Credenciales inválidas';
    }
    // Mismo aviso que Angular (C-16 Toast) para toda la app.
    showToast(
      context,
      tone: switch (snackbarConfig.type) {
        SnackbarEnum.error => ToastTone.danger,
        SnackbarEnum.success => ToastTone.success,
        SnackbarEnum.warning => ToastTone.warning,
        SnackbarEnum.info => ToastTone.info,
      },
      title: snackbarConfig.title,
      text: errorMessage.replaceFirst(RegExp(r'^Exception: '), ''),
    );
  }
}
