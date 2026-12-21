# Paridad con Angular — 02. Diseño y pantallas

Rama: `feature/paridad-angular`. Base de datos: **dev (optinova-db)**. Referencia: `optinova-web` (Angular).

## Cómo correr

```bash
./scripts/run-dev.sh          # = fvm flutter run -d web-server --web-port=8080 --no-web-resources-cdn --dart-define-from-file=env/dev.json
```

- `env/dev.json` no está en git: copiar `env/dev.example.json` y poner la publishable key de dev.
- `--no-web-resources-cdn`: Brave y otros bloqueadores cortan CanvasKit si se baja del CDN.
- Siempre `fvm` (la versión está fijada en `.fvmrc`).

## Sistema de diseño

| Angular | Flutter |
|---|---|
| tokens `--color-*` (claro/oscuro) | `lib/core/theme/ds_colors.dart` → `context.colors` |
| tipografía, espacios, radios, sombras | `lib/core/theme/app_tokens.dart` (`AppText`, `AppSpace`, `AppRadius`, `AppShadows`, `AppSizes`) |
| `core/theme/primary-scale.ts` | `lib/core/theme/primary_scale.dart` (misma escala OKLCH a partir de un color) |
| `ThemeService` | `lib/core/theme/theme_controller.dart` (modo, densidad y primario; guardado por navegador) |
| `shared/ui/*` (C-01…) | `lib/shared/ui/` (barrel `ui.dart`) sobre `shadcn_ui` |
| `dashboard-nav.ts` + `roleGuard` | `lib/shared/layouts/dashboard/dashboard_nav.dart` + redirect por rol en `app_router.dart` |

Regla: nada de `Colors.white` ni hex sueltos en pantallas; todo sale de `context.colors` para que el modo oscuro funcione.

## Pantallas

Todas comparadas con capturas de Angular (claro y oscuro):

- Login, Dashboard, Buscar paciente (+ archivados), Ficha del paciente.
- Nueva venta (3 pasos), Historial de ventas, Egresos.
- Apariencia (nueva), Resinas, Armazones, Ingresos y egresos, Ventas por vendedor (+ detalle).
- Funcionalidades, Sucursales (nueva), Auditoría, Usuarios.
- Diálogos: agregar/editar paciente (uno solo), agregar/editar medida (campos compartidos en `measure_fields.dart`), venta, abono, cambio de fecha, egreso, categorías, inventario, usuario, restablecer contraseña, sucursal y alta de empresa.

## Sucursales desde la base

`BranchEnum` (lista fija) ya no se usa en pantallas. Las sucursales salen de `sucursales`
vía `branchesProvider` (`lib/shared/providers/branches/`):

- `branchNamesProvider`: todas, para filtros y reportes.
- `openBranchNamesProvider`: solo abiertas, para formularios (al editar se agrega la actual aunque esté cerrada).

Antes de iniciar sesión RLS no deja leer `sucursales`, así que la línea del login sale vacía, igual que en Angular.

## Cambios de comportamiento frente al Flutter anterior

- Historial de ventas: sin "Finalizar". "Eliminar venta" volvió (2026-11-25) pero por el Edge Function `delete-sale` (transacción en el servidor, devuelve stock, auditoría; vendedor con supervisor), igual que Angular. Nuevo filtro por vendedor (`sale_sellers`).
- Ventas por vendedor: sin PDF.
- "Agregar paciente" ya no es una ruta: es un diálogo desde Buscar paciente. `/dashboard/settings` redirige al dashboard.
- Rutas protegidas por rol, con los mismos permisos del menú.
- "Agregar medida" ahora guarda **todos** los campos (antes perdía LC, AV sin/con RX, CV, tipo de graduación y diagnóstico) y "Editar medida" incluye CV lejos.
- Al editar un paciente no se validan los teléfonos (hay datos viejos como "00"), igual que Angular.
- Firebase Analytics y el script de passkeys están comentados en `web/index.html`.

## Ajustes tras la prueba del dueño en Brave (2026-11-25)

Cada uno se hizo en Flutter y en Angular (salvo lo que Angular ya tenía bien):

- Celular: `AppTable` se desliza de lado bajo su ancho mínimo (`minWidth`, como `onv-table-card`), `Segmented` se encoge a dos líneas y el pie de Nueva venta apila el botón principal.
- Menús (usuario y "⋯") abrían hacia arriba y quedaban cortados: `menuAnchorEnd` en `row_menu.dart` (abre abajo, si no cabe arriba, ancho del contenido).
- `AppBadge`/`onv-badge` con `label` ("Sucursal OFTALVISION"). Buscar paciente muestra sucursal y registro como badges bajo el nombre.
- Historial de ventas: filas al estilo del Flutter anterior (`views/widgets/sale_history_tile.dart`) con los badges nuevos; "Eliminar venta…" (Edge Function `delete-sale`) y filtro por vendedor (`sale_sellers`).

## Cómo seguir (otra computadora)

1. Clonar `optinova-web` (rama `development`) y `oftal_web` (rama `feature/paridad-angular`) **una al lado de la otra**.
2. Flutter: `fvm install`, copiar `env/dev.example.json` → `env/dev.json` con la publishable key de dev, `./scripts/run-dev.sh` (puerto 8080). En Windows (sin bash): `fvm flutter run -d web-server --web-port=8080 --no-web-resources-cdn --dart-define-from-file=env/dev.json`, o el launch "oftal dev (optinova-db)" de VS Code.
3. Angular: ver "Trabajar desde otra computadora" en `optinova-web/AGENTS.md`.
4. Abrir el agente en `optinova-web` con acceso también a `../oftal_web`. Pendientes: "Pendientes entre agentes" de `optinova-web/docs/status.md`.
