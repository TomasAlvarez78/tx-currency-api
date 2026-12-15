---
description: "Reglas para mule-artifact.json"
applyTo: "**/mule-artifact.json"
---
<!-- GENERADO por scripts/build-targets.mjs desde src/ — no editar a mano -->

# mule-artifact.json

- `minMuleVersion` y `javaSpecificationVersions` alineados al baseline (`4.9.0` y `["17"]` salvo que el baseline diga otra cosa).
- `secureProperties` debe listar las claves que se pasan como secure properties en runtime.
- Cambios en este archivo pasan por `mulesoft-dependency-auditor`.

<!-- MERGE-POINT: corporate -->
