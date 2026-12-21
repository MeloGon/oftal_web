import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:oftal_web/shared/providers/providers.dart';
import 'package:oftal_web/core/theme/theme.dart';
import 'package:oftal_web/shared/widgets/brand_mark.dart';

/// Layout de autenticación (= `auth-layout` de Angular): panel de marca con el motivo
/// de lente a la izquierda y el formulario a la derecha (560 px). En pantallas
/// angostas solo se ve el formulario.
class AuthLayout extends StatelessWidget {
  final Widget child;
  const AuthLayout({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final wide = MediaQuery.sizeOf(context).width >= 1024;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final form = ColoredBox(
      color: c.card,
      child: SafeArea(child: child),
    );

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: isDark ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark,
      child: Scaffold(
        backgroundColor: c.background,
        body: wide
            ? Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Expanded(child: _BrandPanel()),
                  Container(
                    width: 560,
                    decoration: BoxDecoration(
                      border: Border(left: BorderSide(color: c.border)),
                    ),
                    child: form,
                  ),
                ],
              )
            : form,
      ),
    );
  }
}

class _BrandPanel extends StatelessWidget {
  const _BrandPanel();

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return ClipRect(
      child: ColoredBox(
        color: c.primarySubtle,
        child: LayoutBuilder(
          builder: (context, box) => Stack(
            children: [
              // Motivo de lente: 720 px, centrado en vertical y salido 160 px a la derecha.
              Positioned(
                right: -160,
                top: box.maxHeight / 2 - 360,
                width: 720,
                height: 720,
                child: CustomPaint(painter: _LensPainter()),
              ),
              Padding(
                padding: const EdgeInsets.all(AppSpace.s12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      children: [
                        BrandMark(background: c.card),
                        const SizedBox(width: AppSpace.s3),
                        Text(
                          'Optinova',
                          style: AppText.title.copyWith(
                            fontWeight: FontWeight.w700,
                            letterSpacing: -0.55,
                            color: c.foreground,
                          ),
                        ),
                      ],
                    ),
                    ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 440),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Pacientes, graduaciones y ventas de tus ópticas, en un solo lugar.',
                            style: AppText.display.copyWith(
                              color: c.primarySubtleForeground,
                            ),
                          ),
                          const SizedBox(height: AppSpace.s3),
                          Consumer(
                            builder: (context, ref, _) => Text(
                              ref.watch(openBranchNamesProvider).join(' · '),
                              style: AppText.body.copyWith(
                                color: c.primarySubtleForeground,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Círculos concéntricos del panel (viewBox 600×600 de Angular).
class _LensPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final scale = size.width / 600;
    final center = size.center(Offset.zero);
    final stroke = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1
      ..color = AppPalette.primary200;
    canvas.drawCircle(center, 290 * scale, stroke);
    canvas.drawCircle(center, 230 * scale, stroke);
    canvas.drawCircle(center, 170 * scale, Paint()..color = AppPalette.primary100);
    canvas.drawCircle(center, 110 * scale, Paint()..color = AppPalette.primary600);
    canvas.drawCircle(center, 50 * scale, Paint()..color = AppPalette.primary800);
  }

  @override
  bool shouldRepaint(_LensPainter old) => false;
}
