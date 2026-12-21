import 'package:intl/intl.dart';

final _money = NumberFormat('#,##0.00', 'en_US');

extension StringToCurrencyExtension on double {
  /// "S/. 63,139.00", igual que el pipe `money` de Angular.
  String toCurrency() => 'S/. ${_money.format(this)}';
}
