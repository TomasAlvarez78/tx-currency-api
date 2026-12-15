---
description: "Reglas para archivos de properties y configuración por entorno"
applyTo: "src/main/resources/properties/**"
---
<!-- GENERADO por scripts/build-targets.mjs desde src/ — no editar a mano -->

# Properties y configuración

- Un archivo de properties por entorno (p. ej. `dev`, `uat`, `pro`) más uno común; el entorno se selecciona con una property de arranque, no editando archivos.
- **Nunca** valores sensibles en claro: usar secure properties (valores cifrados `![...]`) y la clave por variable de entorno / runtime.
- Las claves se nombran por sistema y propósito: `<sistema>.<propiedad>` (p. ej. `crm.http.host`).
- Toda property usada en XML/DW debe existir en todos los entornos (o tener default documentado).
- `app-config.yaml` contiene información del proyecto y **la versión duplicada del `pom.xml`**: esa clave sólo la modifica el agente `mulesoft-release-manager`, siempre en sincronía con el pom.

<!-- MERGE-POINT: corporate -->
