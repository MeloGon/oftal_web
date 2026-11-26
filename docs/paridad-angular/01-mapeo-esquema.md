# Paridad con Angular — 01. Mapeo del esquema (Flutter → dev)

Rama: `feature/paridad-angular`. Base de datos: **dev (optinova-db, `dqofpmpyxumkzlsqcjri`)**.
Fuente del esquema nuevo: `optinova-web/docs/db-changes.md` (37 migraciones) y `information_schema` de dev (2026-11-24).

## 1. Tablas renombradas

| Flutter hoy | Dev | Ojo |
|---|---|---|
| `ventas cortas` (la venta) | `ventas` | se intercambiaron los nombres |
| `ventas` (las líneas) | `venta_items` | FK `venta_id` → `ventas.id`, `ON DELETE CASCADE` |

## 2. Columnas por modelo

### `PatientModel` → `pacientes`
| Flutter | Dev |
|---|---|
| `ID PACIENTE` | `id` (secuencia: **no mandarlo al insertar**) |
| `NOMBRE COMPLETO` | `nombre` |
| `TELEFONO CEL` | `telefono` (+ `telefono_secundario` nuevo) |
| `SUCURSAL` | `sucursal` (+ `sucursal_id`) |
| `OBSERVACIONES` | `observaciones` |
| `GENERO` | `genero` — solo `Masculino` / `Femenino` / `Otro` / null (CHECK) |
| `FECHA DE NACIMIENTO` (texto) | `fecha_nacimiento` (`date`) |
| `fecha_registro_actualizada` | `fecha_registro` (`date`) |
| — | `archivado_en`, `archivado_por` (filtrar `archivado_en is null`) |

### `ReviewModel` → `revisiones`
| Flutter | Dev |
|---|---|
| `ID REFRACCION` | `id` (secuencia) |
| `PACIENTE` | `paciente_nombre` (respaldo) + **`paciente_id`** (FK, obligatorio en revisiones nuevas) |
| `FECHA` (texto) | `fecha` (`date`, NOT NULL) |
| `MOTIVO DE CONSULTA` | `motivo_consulta` |
| `HISTORIA CLINICA` | `historia_clinica` |
| `OD ESF/CIL/EJE/AV`, `OI …` | `od_esf`, `od_cil`, `od_eje`, `od_av`, `oi_…` |
| `ADD` | `adicion` |
| `DIP` | `dip` |
| `OD CB LC`, `OD DIAM LC`, `OI …` | `od_cb_lc`, `od_diam_lc`, `oi_…` |
| `CV OD LEJOS`, `CV OI LEJOS` | `cv_od_lejos`, `cv_oi_lejos` |
| `AV SIN RX OD LEJOS` … `AV CON RX OI CERCA` | `av_sin_rx_od_lejos` … `av_con_rx_oi_cerca` |
| `TIPO DE GRADUACION` | `tipo_graduacion` |
| `DIAGNOSTICO OPTOMETRICO` | `diagnostico_optometrico` |
| `OBSERVACIONES`, `SUCURSAL` | `observaciones`, `sucursal` |

Buscar revisiones por `paciente_id`, no con `ilike` sobre el nombre.

### `SalesModel` → `ventas`
| Flutter | Dev |
|---|---|
| `ID REMISION` | `id` (secuencia) |
| `FOLIO REMISION` | `folio` (secuencia) |
| `PACIENTE` | `paciente_nombre` + **`paciente_id`** |
| `AUTOR NOMBRE` | `autor_nombre` |
| `TOTAL`, `DESCUENTO`, `TOTAL CON DESCUENTO` | `total`, `descuento`, `total_con_descuento` |
| `A CUENTA`, `RESTA` | `a_cuenta`, `resta` |
| `SUCURSAL` | `sucursal` |
| `FECHA` (texto) | `fecha_legado` (solo respaldo) — usar `fecha_actualizada` / `fecha_venta_iso` |
| — | `creado_por` (lo pone un trigger), `descuento_autorizado_por` |

### `SalesDetailsModel` → `venta_items`
| Flutter | Dev |
|---|---|
| `ID` | `id` (secuencia) |
| `ID REMISION` | `venta_id` |
| `FOLIO DE VENTA` | `folio_venta` |
| `FECHA DE VENTA` | `fecha_venta_legado` |
| `PACIENTE` | `paciente_nombre` |
| `ID OFTALMICO`, `DESCRIPCION`, `DISEÑO`, `LINEA`, `MATERIAL`, `TECNOLOGIA`, `SERIE`, `TEXTO`, `CANTIDAD`, `PRECIO` | `id_oftalmico`, `descripcion`, `diseno`, `linea`, `material`, `tecnologia`, `serie`, `texto`, `cantidad`, `precio` |
| `ID MONTURA`, `MONTURA`, `MONTURA MARCA/MODELO/COLOR/CANTIDAD/PRECIO/TEXTO` | `id_montura`, `montura`, `montura_marca`, … `montura_texto` |

### `MountModel` → `armazones`
| Flutter | Dev |
|---|---|
| `ID ARMAZON` | `id` (secuencia; bigint de hasta 17 dígitos: en web leer como texto, `id::text`) |
| `MARCA`, `MODELO`, `COLOR`, `DESCRIPCION`, `PRECIO` | `marca`, `modelo`, `color`, `descripcion`, `precio` |
| `CODIGO DE BARRAS` | `codigo_barras` |
| `EXISTENCIAS` | `existencias` (CHECK `>= 0`) |
| `CREADO EL` | `creado_el` |
| — | `sucursal`, `sucursal_id`, `archivado_en` |

### `ResinModel` → `resinas`
Ya estaba en minúsculas. Único cambio: `diseño` → `diseno`; `CREADO EL` → `creado_el`; nuevo `archivado_en`.

### `SellerModel` → `vendedores`
`NOMBRE` → `nombre`.

### Sin cambios de columnas
`pagos`, `egresos`, `categorias_egresos`, `audit_logs`, `app_config`, `perfiles` (solo ganan `organizacion_id` / `sucursal_id`, que llena un trigger; `perfiles` gana `puede_cambiar_fecha`).
Ojo: `app_config` ahora tiene PK `(organizacion_id, key)`; el `update ... eq('key')` sigue funcionando porque la RLS filtra por organización.

## 3. Operaciones que ya no funcionan como en Flutter (no son renombres)

| Operación Flutter | Por qué falla en dev | Reemplazo |
|---|---|---|
| Insertar `ventas cortas` y luego `ventas` en dos llamadas, y luego `decrementStock` | trigger diferido: una venta sin líneas no se confirma; el stock lo descuenta el servidor (se descontaría dos veces) | RPC **`create_sale`** (venta + líneas + stock + pago inicial, en una transacción) |
| Abono: insertar `pagos` + update `RESTA` | carrera y sin validar saldo | RPC **`register_payment`** |
| `pacientes.delete()` | se quitó el permiso DELETE | Edge Function **`patients-lifecycle`** (archivar/borrar/restaurar) |
| `armazones.delete()` / `resinas.delete()` | trigger impide borrar un producto ya vendido | RPC **`remove_mount`** / **`remove_resin`** |
| Mandar `ID PACIENTE`, `ID REFRACCION`, folio, `ID REMISION` inventados | ahora son secuencias | omitirlos al insertar y leer el que devuelve el insert |
| Vendedor con descuento | trigger `trg_ventas_descuento` puede exigir autorización | Edge Function **`authorize-discount`** + `descuento_autorizado_por` |
| Reporte de pagos e ingresos armado en el cliente | supervisor veía otras sucursales | RPC **`payments_report`** |
| Ventas por vendedor (todo el mes al cliente) | consumo y alcance | RPC **`sales_by_seller_summary`** / **`sales_by_seller_detail`** |
| Dashboard calculado en el cliente | — | RPC **`dashboard_summary`**, **`dashboard_activity`** |
| Permiso "cambiar fecha" global | ahora por vendedor | `list_team_vendors`, `set_vendor_change_date_permission` |
| Sucursales escritas a mano | multi-empresa | tabla `sucursales`, RPC `crear_sucursal` / `editar_sucursal` |

`megadmin-users` (usuarios) sigue con el mismo nombre; hay que comprobar que el body que manda Flutter coincide con la v4.

## 4. Archivos de Flutter a tocar (paso 1)

- `lib/shared/models/`: `patient`, `review`, `sales`, `sales_details`, `mount`, `resin`, `seller` (+ `build_runner`).
- `lib/core/data/datasources/remote/`: `patient`, `review`, `sale`, `payment`, `mount`, `resin`, `seller`, `app_config`.
- `lib/features/sell/viewmodels/sell_provider.dart` (pasar a `create_sale`, quitar `decrementStock`).
