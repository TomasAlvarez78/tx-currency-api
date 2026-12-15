---
description: "Reglas para código Java dentro de aplicaciones Mule"
applyTo: "src/main/java/**"
---
<!-- GENERADO por scripts/build-targets.mjs desde src/ — no editar a mano -->

# Java en aplicaciones Mule

- Java **17**. Se pueden usar records, `switch` mejorado, text blocks y `var` con criterio.
- Clases invocadas desde Mule: métodos sin estado compartido mutable; thread-safety obligatoria.
- Preferir DataWeave para transformaciones; Java sólo cuando hace falta (algoritmos, librerías específicas, criptografía).
- No usar APIs internas de Mule ni reflexión sobre clases del runtime.
- Dependencias Java sólo del baseline; nada que el auditor no haya validado.
- Logging con SLF4J; sin `System.out`.
- Toda clase pública con test unitario o MUnit que la cubra.

<!-- MERGE-POINT: corporate -->
