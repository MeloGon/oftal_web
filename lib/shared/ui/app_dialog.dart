// C-14 Dialog
import 'package:flutter/material.dart';
import 'package:oftal_web/core/theme/theme.dart';
import 'package:shadcn_ui/shadcn_ui.dart';

/// Abre un diálogo con el velo de Angular. Ni el velo ni un clic afuera lo cierran
/// (un clic de más no debe perder lo escrito); se cierra con sus botones o con Esc.
Future<T?> showAppDialog<T>(BuildContext context, WidgetBuilder builder) {
  return showDialog<T>(
    context: context,
    barrierDismissible: false,
    barrierColor: context.colors.overlay,
    builder: (ctx) => Dialog(
      backgroundColor: Colors.transparent,
      elevation: 0,
      insetPadding: const EdgeInsets.all(16),
      child: builder(ctx),
    ),
  );
}

/// Marco de diálogo: encabezado con borde, cuerpo con scroll y pie gris con acciones.
class AppDialogFrame extends StatelessWidget {
  const AppDialogFrame({
    super.key,
    required this.title,
    this.description,
    this.descriptionWidget,
    required this.body,
    required this.actions,
    this.width = 560,
  });

  final String title;
  final String? description;
  /// En vez de [description], cuando lleva formato (negritas, folio en mono).
  final Widget? descriptionWidget;
  final Widget body;
  final List<Widget> actions;
  final double width;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Container(
      width: width,
      constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(context).height - 64),
      decoration: BoxDecoration(
        color: c.card,
        borderRadius: AppRadius.xl,
        boxShadow: AppShadows.lg,
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
            decoration: BoxDecoration(border: Border(bottom: BorderSide(color: c.border))),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: AppText.heading.copyWith(color: c.foreground)),
                if (description != null)
                  Text(description!, style: AppText.bodySm.copyWith(color: c.mutedForeground)),
                ?descriptionWidget,
              ],
            ),
          ),
          Flexible(
            child: SingleChildScrollView(padding: const EdgeInsets.all(24), child: body),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
            decoration: BoxDecoration(
              color: c.background,
              border: Border(top: BorderSide(color: c.border)),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.end,
              spacing: 8,
              children: actions,
            ),
          ),
        ],
      ),
    );
  }
}

/// Aviso de error dentro de un formulario (`bg-danger-subtle` con ícono).
class FormError extends StatelessWidget {
  const FormError(this.message, {super.key});
  final String message;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(color: c.dangerSubtle, borderRadius: AppRadius.md),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 8,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 2),
            child: Icon(LucideIcons.circleAlert, size: 16, color: c.dangerSubtleForeground),
          ),
          Expanded(
            child: Text(message, style: AppText.body.copyWith(color: c.dangerSubtleForeground)),
          ),
        ],
      ),
    );
  }
}

/// Confirmación (C-14 confirm): ícono de aviso, título, texto y dos botones.
Future<bool> confirmDialog(
  BuildContext context, {
  required String title,
  required String text,
  required String confirmLabel,
  bool danger = true,
}) async {
  final result = await showAppDialog<bool>(context, (ctx) {
    final c = ctx.colors;
    return Container(
      width: 420,
      decoration: BoxDecoration(color: c.card, borderRadius: AppRadius.xl, boxShadow: AppShadows.lg),
      clipBehavior: Clip.antiAlias,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.all(24),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 16,
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: danger ? c.dangerSubtle : c.warningSubtle,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    danger ? LucideIcons.trash2 : LucideIcons.triangleAlert,
                    size: 20,
                    color: danger ? c.dangerSubtleForeground : c.warningSubtleForeground,
                  ),
                ),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    spacing: 4,
                    children: [
                      Text(title, style: AppText.heading.copyWith(color: c.foreground)),
                      Text(text, style: AppText.body.copyWith(color: c.mutedForeground)),
                    ],
                  ),
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
            decoration: BoxDecoration(color: c.background, border: Border(top: BorderSide(color: c.border))),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.end,
              spacing: 8,
              children: [
                ShadButton.ghost(onPressed: () => Navigator.of(ctx).pop(false), child: const Text('Cancelar')),
                danger
                    ? ShadButton.destructive(onPressed: () => Navigator.of(ctx).pop(true), child: Text(confirmLabel))
                    : ShadButton(onPressed: () => Navigator.of(ctx).pop(true), child: Text(confirmLabel)),
              ],
            ),
          ),
        ],
      ),
    );
  });
  return result ?? false;
}
