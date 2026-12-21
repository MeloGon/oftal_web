import 'package:flutter/widgets.dart';
import 'package:oftal_web/shared/models/shared_models.dart';
import 'package:oftal_web/shared/ui/ui.dart';
import 'package:shadcn_ui/shadcn_ui.dart';

/// "Pagado" sin saldo, "Pendiente" sin ningún abono, "Con saldo" si ya se abonó algo.
({String label, BadgeTone tone, IconData icon}) saleStatus(SalesModel s) {
  if ((s.rest ?? 0) <= 0) return (label: 'Pagado', tone: BadgeTone.success, icon: LucideIcons.circleCheck);
  if ((s.account ?? 0) <= 0) return (label: 'Pendiente', tone: BadgeTone.info, icon: LucideIcons.circleDashed);
  return (label: 'Con saldo', tone: BadgeTone.warning, icon: LucideIcons.handCoins);
}

AppBadge saleStatusBadge(SalesModel s) {
  final st = saleStatus(s);
  return AppBadge(st.label, tone: st.tone, icon: st.icon);
}

/// `yyyy-MM-dd` → `dd/MM/yyyy`.
String ddmmyyyy(String? iso) => (iso ?? '').isEmpty ? '—' : iso!.split('-').reversed.join('/');
