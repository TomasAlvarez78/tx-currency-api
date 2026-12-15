---
description: "Reglas transversales para cualquier trabajo sobre integraciones Mule 4.9 / Java 17 con SDD (OpenSpec)"
applyTo: "**"
---
<!-- GENERADO por scripts/build-targets.mjs desde src/ — no editar a mano -->

# Reglas transversales — integraciones Mule 4.9

## Stack
- Mule runtime **4.9.x (LTS)**, **Java 17**, Maven, DataWeave 2.x.
- Las versiones de runtime, `mule-maven-plugin`, MUnit, Spring y conectores salen del **baseline de dependencias** del equipo (ver skill `dependency-audit`), nunca de memoria.
- Ante dudas sobre conectores, atributos XML o comportamiento del runtime: consultar **docs.mulesoft.com** y citar la URL.

## Forma de trabajo
- **SDD obligatorio**: ningún cambio funcional sin un change de OpenSpec aprobado. Se implementa `tasks.md`; no se inventan requisitos. Las dudas se registran como preguntas abiertas.
- **Gates humanos**: spec aprobada, cambios de dependencias, creación de rama, commits, bump de versión y tag requieren confirmación explícita.
- **Todo cambio va ligado a un ticket**: rama `TKT-123/<descripcion-kebab>`, commits con footer `Refs: TKT-123`, registro en `.mule-agents/governance/TKT-123.json`.
- **Ramas protegidas** (`master`, `release`, `develop`): ningún agente commitea, mergea ni crea tags de trabajo en ellas.
- **Prohibido**: `git push`, `git push --tags`, `--force`, `reset --hard`, desplegar.
- **Evidencias**: cada agente deja su reporte en `.mule-agents/runs/<change-id>/<agent-id>.md` y `.json` (skill `evidence-contract`).
- **Presupuesto de iteraciones**: máximo 3 intentos por error distinto en builds/tests (configurable en `project-profile.json`). Al agotarse: detenerse y entregar diagnóstico.
- **Builds focalizados**: preferir `mvn -o` y ejecutar sólo lo necesario antes de un build completo.
- **Secretos**: nunca escribir credenciales; usar secure properties y placeholders por entorno.
- **Idioma**: conversación y documentación funcional en español; código, commits, ramas y tags en inglés.
- **Multiplataforma**: si un comando difiere entre PowerShell y bash/zsh, dar ambos.

## Ubicación de skills y scripts
Cuando un agente indica "leer la skill X" o ejecutar `<skill-dir>/scripts/...`, `<skill-dir>` es la primera carpeta que exista:
1. `<repo>/.claude/skills/X` · 2. `<repo>/.github/skills/X` · 3. `~/.copilot/skills/X` · 4. `~/.claude/skills/X` · 5. `~/.agents/skills/X`
(Windows: `%USERPROFILE%` en lugar de `~`). Si la skill no está cargada en el contexto, leer su `SKILL.md` antes de usarla.

## Autoridad
- El **orquestador** propone y delega; **`govern.mjs`** (skill `governance-workflow`) decide si una fase puede avanzar; la **persona** aprueba los gates.
- Los subagentes no se comunican entre sí ni deciden alcance: reciben entradas fijas y devuelven evidencia.
- Un desacuerdo entre agentes lo presenta el orquestador con la evidencia y, si ninguna regla lo resuelve, decide la persona.

## Reglas contra la improvisación
1. **Fuera del change no se hace nada.** Un archivo modificado que ninguna tarea menciona es un hallazgo (`govern.mjs scope`).
2. **Si falta una entrada obligatoria, detenerse y pedirla.** No asumir.
3. **No inventar** nombres de properties, endpoints, hosts, versiones, tipos de error ni nombres de flujos: lo desconocido se marca `[confirmar]` y se pregunta.
4. **Si existe un script para algo, usar el script**; no reimplementarlo a mano ni "simular" su salida.
5. **Toda afirmación técnica cita** `archivo:línea` o una URL de documentación oficial.
6. En carriles `feature` y `breaking`, **presentar un plan de archivos antes de editar**.
7. La salida de cada fase es la **evidencia con esquema fijo**; si no valida, la fase no está terminada.
8. **Preferir los ejemplos** de las skills (`references/`) a escribir patrones de memoria; lo listado como "no usar" no se usa.
9. **Condiciones de parada**: presupuesto agotado (exit 3), contradicción entre spec y código, información faltante → detenerse y reportar.

## Flujo de gobernanza
Fases: 1 necesidad → 2 diagnóstico → 3 aprobación → 4 implementación → 5 calidad estática → 6 build/MUnit → 7 revisión IA → 8 aprobación → 9 release → 10 UAT validado → cierre (archive). Los carriles (`audit`, `config`, `fix`, `feature`, `breaking`) definen qué fases aplican. Ver skill `governance-workflow`.

<!-- MERGE-POINT: corporate -->
