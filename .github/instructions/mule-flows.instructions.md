---
description: "Reglas para archivos de configuración Mule (flujos XML)"
applyTo: "src/main/mule/**/*.xml"
---
<!-- GENERADO por scripts/build-targets.mjs desde src/ — no editar a mano -->

# Flujos Mule (XML)

## Estructura
- Un archivo por responsabilidad: `global.xml` (configuraciones globales y error handler), archivos de API/router, archivos de implementación por recurso o dominio.
- Configuraciones de conectores (`*-config`) **sólo** en `global.xml`, con valores en properties (`${...}`), nunca literales.
- Separar capas: entrada (APIkit / listener) → orquestación → acceso a sistemas. La lógica reutilizable va en `sub-flow` o flujos privados invocados con `flow-ref`.

## Naming
- Flujos y subflujos en `kebab-case` con verbo + recurso: `get-customer-flow`, `transform-order-sub-flow`. Excepción: los flujos generados por APIkit (`get:\customers:api-config`) mantienen su nombre.
- Atributo `doc:name` descriptivo en cada componente relevante (los nombres por defecto como "Logger" o "Transform Message" no aportan).

## Errores
- Un **global error handler** (`<configuration defaultErrorHandler-ref="...">`) para toda la app.
- `on-error-propagate` cuando el error debe llegar al llamador; `on-error-continue` sólo cuando se maneja y se responde explícitamente.
- Mapear errores técnicos a respuestas consistentes (estructura de error común). No devolver stack traces.
- Tipos de error específicos antes que `ANY`.

## Logging
- Logger al inicio y fin de cada flujo de entrada, con `correlationId`.
- Nunca loguear payloads completos con datos personales o credenciales en `INFO`. Payloads sólo en `DEBUG`.
- Usar `category` para poder filtrar por integración.

## Prohibido
- URLs, puertos, usuarios, passwords o tokens literales.
- DataWeave inline de más de ~5 líneas: mover a `src/main/resources/dwl/*.dwl`.
- Componentes comentados o código muerto.

<!-- MERGE-POINT: corporate -->
