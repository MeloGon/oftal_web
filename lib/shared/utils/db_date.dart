import 'package:intl/intl.dart';

// La app muestra y captura fechas como dd-MM-yyyy; la DB guarda `date` (yyyy-MM-dd).
final _uiDate = DateFormat('dd-MM-yyyy');
final _dbDate = DateFormat('yyyy-MM-dd');

/// `date` de la DB → texto de la UI. Null o vacío → ''.
String dbDateFromJson(Object? value) {
  if (value == null || value == '') return '';
  return _uiDate.format(_dbDate.parse(value as String));
}

/// Texto de la UI → `date` de la DB. Vacío → null.
String? dbDateToJson(String value) {
  if (value.isEmpty) return null;
  return _dbDate.format(_uiDate.parse(value));
}

/// `date` de la DB → "dd-MMM-yy" en inglés ("24-Nov-26"), el formato de texto que
/// guardaba Flutter en las columnas viejas y que siguen leyendo las vistas y el PDF.
String? dbDateToLegacy(Object? value) {
  if (value == null || value == '') return null;
  return DateFormat('dd-MMM-yy', 'en_US').format(_dbDate.parse(value as String));
}
