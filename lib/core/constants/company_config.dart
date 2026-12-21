/// Configuración de la empresa (= `ConfigService` de Angular). Mientras haya una sola
/// empresa vive aquí; con multi-empresa se leerá de la DB.
class CompanyConfig {
  /// Zona horaria con la que el servidor decide qué es "hoy".
  static const timeZone = 'America/Lima';
}
