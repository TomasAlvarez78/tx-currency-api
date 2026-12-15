---
description: "Reglas para redactar specs y changes de OpenSpec en integraciones Mule"
applyTo: "openspec/**"
---
<!-- GENERADO por scripts/build-targets.mjs desde src/ — no editar a mano -->

# OpenSpec

- Requisitos en lenguaje de negocio + contrato técnico (endpoint, sistema, transformación), sin detalles de implementación XML.
- Cada requisito tiene escenarios **WHEN / THEN** verificables: deben poder traducirse 1:1 a tests MUnit.
- Incluir escenarios de error (sistema caído, datos inválidos, no encontrado, timeout).
- Lo que no se sabe va como **pregunta abierta** en el proposal; no se inventa.
- En specs generadas desde código existente (`bootstrap`), marcar el nivel de confianza: verificado en código / inferido / requiere confirmación.
- Validar con `openspec validate <item> --strict` antes de pedir aprobación.

<!-- MERGE-POINT: corporate -->
