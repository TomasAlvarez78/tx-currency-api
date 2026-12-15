---
description: "Reglas para el pom.xml de aplicaciones Mule"
applyTo: "**/pom.xml"
---
<!-- GENERADO por scripts/build-targets.mjs desde src/ — no editar a mano -->

# pom.xml (aplicación Mule)

- `<packaging>mule-application</packaging>`.
- Versiones como `<properties>` (`app.runtime`, `mule.maven.plugin.version`, `munit.version`, versiones de Spring…) con los valores del **baseline** del equipo. No hay versiones literales sueltas en dependencias o plugins.
- Conectores con `<classifier>mule-plugin</classifier>`.
- No agregar dependencias fuera del baseline sin pasar por `mulesoft-dependency-auditor`.
- Plugin MUnit con cobertura configurada según el perfil del proyecto (`project-profile.json`).
- `<version>`: `X.Y.Z-SNAPSHOT` sólo antes de la primera salida; desde `1.0.0` siempre `X.Y.Z`. La versión sólo la cambia `mulesoft-release-manager`, en sincronía con `app-config.yaml`.
- Sin credenciales de repositorios en el pom: van en `settings.xml`.

<!-- MERGE-POINT: corporate -->
