---
description: "Reglas para especificaciones de API (RAML / OAS) usadas con APIkit"
applyTo: "src/main/resources/api/**"
---
<!-- GENERADO por scripts/build-targets.mjs desde src/ — no editar a mano -->

# Especificaciones de API (RAML / OAS)

- La spec de API es el **contrato**: cualquier cambio de recursos, métodos, parámetros o tipos debe reflejarse en el change de OpenSpec.
- Versión de la API explícita (`version` / `info.version`) y coherente con la base path.
- Tipos y ejemplos reutilizables en archivos separados (fragments / `components`), no inline repetidos.
- Cada método documenta respuestas de éxito **y** de error (400, 401/403, 404, 500 como mínimo cuando aplique) con una estructura de error común.
- Ejemplos válidos contra sus tipos.
- Al modificar la spec, re-sincronizar los flujos de APIkit sin borrar implementación existente (skill `apikit-patterns`).

<!-- MERGE-POINT: corporate -->
