/// `%` y `_` son comodines de `ilike`: se escriben literales con una sola `\`.
/// Para filtros armados con `.or('col.ilike.%texto%,...')` (mismo caso que
/// `core/supabase/escape-like.ts` de Angular).
String escapeLikeInOr(String text) =>
    text.replaceAllMapped(RegExp(r'[\\%_]'), (m) => '\\${m[0]}');

/// Igual, para `.ilike(columna, patrón)` directo: ahí la barra va doble porque PostgREST
/// quita una al leer el filtro (mismo caso que `supabase-patient.repository.ts`).
String escapeLike(String text) =>
    text.replaceAllMapped(RegExp(r'[\\%_]'), (m) => '\\\\${m[0]}');
