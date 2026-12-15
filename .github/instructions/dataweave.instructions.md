---
description: "Reglas para scripts DataWeave 2.x"
applyTo: "**/*.dwl"
---
<!-- GENERADO por scripts/build-targets.mjs desde src/ — no editar a mano -->

# DataWeave 2.x

- Encabezado explícito: `%dw 2.0` y `output` con el MIME type correcto.
- Transformaciones no triviales en archivos `.dwl` separados (`src/main/resources/dwl/`), referenciados desde el XML con `resource="dwl/<nombre>.dwl"`.
- Funciones reutilizables en **módulos** (`import * from modules::...`), no copiadas entre scripts.
- Null-safety: usar `default`, `?` y `isEmpty`; no asumir campos presentes.
- Fechas: formato y zona horaria explícitos (`as String {format: ...}`); no depender de la zona del servidor.
- Tipos: declarar tipos en funciones públicas de módulos.
- Performance: evitar `flatten`/`groupBy` anidados sobre colecciones grandes sin necesidad; preferir `reduce` con criterio.
- No incluir secretos ni lógica de negocio que dependa del entorno; recibirla por variables/properties.
- Cada `.dwl` relevante debe tener al menos un test (MUnit o DataWeave testing).

<!-- MERGE-POINT: corporate -->
