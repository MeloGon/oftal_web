import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:oftal_web/core/theme/theme.dart';
import 'package:oftal_web/shared/extensions/extensions.dart';

String formatDashboardMoney(double n) => n.toCurrency();

String formatDashboardSalesCount(int n) => '$n ${n == 1 ? 'venta' : 'ventas'}';

String formatDashboardMonthName(String today) =>
    today.isEmpty ? '' : DateFormat('MMMM', 'es').format(DateTime.parse(today));

class DashboardLink extends StatelessWidget {
  const DashboardLink(this.text, {super.key, required this.onTap});
  final String text;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      child: GestureDetector(
        onTap: onTap,
        child: Text(
          text,
          style: AppText.bodySm.copyWith(fontWeight: FontWeight.w500, color: c.primary),
        ),
      ),
    );
  }
}
