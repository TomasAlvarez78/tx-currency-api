# mule-demo-gobernanza

Integración Mule 4.9 mínima para **practicar el flujo de gobernanza** con los agentes de `mulesoft-agents`.
Tiene un solo endpoint: `GET /api/health` → `{ "status": "UP", "app": "...", "version": "..." }`.

## Cómo trabajamos (en 5 imágenes)

**1. El recorrido de un cambio**

![Flujo de gobernanza](docs/img/gobernanza-flujo.svg)

**2. Qué pasos corre según el tipo de cambio**

![Carriles](docs/img/gobernanza-carriles.svg)

**3. Quién hace qué**

![Roles](docs/img/gobernanza-roles.svg)

**4. Cómo el orquestador conduce el cambio**

![Orquestador](docs/img/gobernanza-orquestador.svg)

**5. Qué le pide a cada agente**

![Agentes](docs/img/gobernanza-agentes.svg)

> Las mismas imágenes están en PNG en `docs/img/` para pegarlas en Confluence, Teams o una presentación.

## Puesta en marcha (una vez)

```bash
# 1. Agentes y skills en tu usuario (una sola vez por máquina)
node <mulesoft-agents>/scripts/install.mjs --target both --mode user --yes

# 2. En esta integración: instrucciones, perfil y .gitignore
git init -b develop && git add -A && git commit -m "chore: initial demo integration"
node <mulesoft-agents>/scripts/install.mjs --target both --mode init --project . --yes
openspec init --tools github-copilot,claude --scope project --no-copilot-cloud
```

## Ticket de práctica

> **DEMO-1** · Agregar `timestamp` (ISO-8601, UTC) a la respuesta de `/api/health`.

Abrí Copilot CLI (o Claude Code) en esta carpeta y pedí:

```
/agent mulesoft-orchestrator
Ticket DEMO-1: agregar timestamp ISO-8601 en UTC a la respuesta de /api/health
```

Lo esperable: el orquestador propone carril **feature** (agrega sin romper), crea la rama
`DEMO-1/health-timestamp` y te va a frenar en los pasos 3, 8 y 10 para que apruebes.
En cualquier momento: `node ~/.copilot/skills/governance-workflow/scripts/govern.mjs status`.

> La versión del conector HTTP (`1.10.4`) es a propósito no la última: el `dependency-auditor`
> debería marcarla como **DESACTUALIZADO** en el paso 4.
> El `static-quality-reviewer` también va a encontrar 2 hallazgos **major** que dejamos para practicar:
> falta un error handler por defecto (ERR-001) y el host del listener está literal (CFG-001).
