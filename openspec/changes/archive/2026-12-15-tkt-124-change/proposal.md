# Proposal: convertir ARS a USD (TKT-124)

- Ticket: TKT-124
- Carril propuesto: `feature`. Agrega un endpoint nuevo y no modifica el contrato existente (`GET /api/health`).

## Why

Se necesita un endpoint que reciba un monto en pesos (ARS) y devuelva su equivalente en dólares (USD). Hoy la aplicación sólo expone `GET /api/health` (`src/main/mule/health.xml:10`).

## What Changes

- Nuevo `GET /api/convert?amount=<pesos>`. Responde 200 JSON con `amountArs`, `rate`, `amountUsd` (2 decimales) y `timestamp` UTC.
- Tipo de cambio en la property nueva `fx.usdRate: "1600"` de `app-config.yaml`, sin APIs externas. Se interpreta como pesos por dólar: `amountUsd = amountArs / rate`.
- Respuesta 400 con estructura de error estándar si `amount` falta, no es numérico o es <= 0.
- Corrección de `app.name` en `app-config.yaml`: de `mule-demo-gobernanza`, heredado de la plantilla, a `tx-currency-api`. La hizo a mano Tomas Alvarez, que confirmó conservarla en este ticket.

### Decisiones ya tomadas por la persona

- Flujo HTTP simple, sin APIkit.
- Sin tests MUnit (`munit.required: false` en `.mule-agents/project-profile.json`).
- `fx.usdRate: "1600"`, como string entre comillas, igual que `http.port`.
- OpenSpec sigue en 2.2.0.

### Defaults aprobados en el gate 3

Aprobados por Tomas Alvarez el 2026-12-15 (registro: `.mule-agents/governance/TKT-124.json`).

| # | Default |
|---|---|
| D1 | Cuerpo del 400: `{ "error": { "code": "INVALID_AMOUNT", "message": "...", "correlationId": "...", "timestamp": "..." } }` |
| D2 | `amount` admite sólo punto decimal (`1500.50`). `1.500,50` y `1e3` dan 400 |
| D3 | Redondeo half-up. Un monto muy chico puede dar `amountUsd` 0.00 con 200 |
| D4 | No se toca `pom.xml`: el umbral de cobertura del 80% queda igual y el build del perfil usa `-DskipTests` |

## Fuera de alcance

- Conversión USD a ARS, otras monedas, cotización en línea o histórica.
- APIkit, spec RAML/OAS y tests MUnit.
- Cambios en `GET /api/health` y en `pom.xml`.
- Hallazgos preexistentes que el README deja a propósito: ERR-001, CFG-001 y el conector HTTP 1.10.4. ERR-001 influye en este change sólo por la decisión P1.
- Control del valor de `fx.usdRate` (P1) y handler para errores no previstos.

## Capabilities

### New Capabilities

- `currency-conversion`: conversión de un monto en ARS a USD con un tipo de cambio configurado, incluida la validación del monto.

### Modified Capabilities

Ninguna. No hay specs previas en `openspec/specs/`.

## Impact

- **API**: un recurso nuevo. La estructura de `/api/health` no cambia, pero el valor de su campo `app` pasa a ser `tx-currency-api` donde la property de sistema `app.name` no esté definida (ver Configuración).
- **Código**: un flujo nuevo en `src/main/mule/`, que usa el `httpListenerConfig` existente (`src/main/mule/global.xml:11`). La lista de archivos está en `diagnosis.md`.
- **Logs**: archivo nuevo `src/main/resources/log4j2.xml`, para que se emitan los INFO del flujo (corrección REV-001, pedida al rechazar el gate 8). La aplicación deja de usar la configuración de logs por defecto del runtime; ver `design.md`, decisión 6.
- **Configuración**: en `src/main/resources/properties/app-config.yaml`, clave nueva `fx.usdRate` y valor corregido de `app.name`. `GET /api/health` lee `app.name`, pero en el runtime esa property de sistema tiene precedencia sobre el archivo, así que el cambio puede no verse en la respuesta.
- **Documentación**: el README dice que hay un solo endpoint y su título todavía es `mule-demo-gobernanza`; ambos se corrigen en la fase 9.
- **Sistemas externos y dependencias**: ninguno nuevo previsto.
- **Verificación**: sin MUnit, los escenarios de la spec se comprueban con requests manuales contra la aplicación levantada.

## Preguntas resueltas en el gate 3

Tomas Alvarez aprobó estos defaults el 2026-12-15, en el mismo registro. También confirmó que 1600 ARS equivalen a 1 USD, que no hay tests MUnit y que sirve cualquier runtime 4.9.x.

| # | Tema | Decisión |
|---|---|---|
| P1 | `fx.usdRate` ausente, no numérico o <= 0 | No se controla. Un valor negativo da 200 con importe negativo; los demás casos dan 500 con cuerpo vacío |
| P2 | Tipo de los importes y `rate` | Número JSON. No conserva ceros finales: 100.00 puede verse como `100` |
| P3 | Formato de `timestamp` | ISO-8601 UTC con segundos: `2026-12-15T08:14:03Z` |
| P4 | `amountArs` con más de 2 decimales | Se devuelve el valor recibido; sólo se redondea `amountUsd` |
| P5 | Código de error de los 400 | Uno solo, `INVALID_AMOUNT` |
| P6 | Idioma de `message` | Inglés |
| P7 | `amount` repetido | Se usa el primer valor, sin requisito específico |
| P8 | Categoría de log | `com.example.demo.tx-currency-api.convert` |
