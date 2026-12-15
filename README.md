# tx-currency-api

> Versión **1.0.0** · Última actualización: 2026-12-15 · Generado por `mulesoft-functional-doc` (revisar marcas de confianza)
> Leyenda: ✅ Verificado · 🔎 Inferido · ❓ Por confirmar

> Cómo leer las marcas: ✅ significa que hay un requisito aprobado en el change `tkt-124-change` (`openspec/changes/tkt-124-change/specs/currency-conversion/spec.md`) y una evidencia vigente del run (`.mule-agents/runs/tkt-124-change/`). Las specs todavía no se archivaron en `openspec/specs/`; eso ocurre después del gate 10.

## Propósito ✅
Convierte un monto en pesos argentinos (ARS) a su equivalente en dólares (USD), usando un tipo de cambio fijo configurado en la aplicación (1600 pesos por dólar). No consulta cotizaciones en línea. Además expone `GET /api/health`, que responde si la aplicación está en funcionamiento.

## Sistemas involucrados ✅
| Sistema | Rol (origen/destino) | Protocolo / conector | Notas |
|---|---|---|---|
| Quien consume la API (aplicaciones o personas con un navegador o `curl`) | Origen de las consultas | HTTP GET, respuesta JSON | Sin autenticación en esta versión (`src/main/mule/convert.xml` y `src/main/mule/global.xml` no definen seguridad) |
| Ningún sistema externo | — | — | El tipo de cambio sale de la property `fx.usdRate`; no hay llamadas a otras APIs (spec, "sin consultar sistemas externos") |

## Interfaz expuesta
| Método | Recurso | Descripción | Respuestas |
|---|---|---|---|
| GET | `/api/convert` ✅ | Convierte `amount` (pesos) a dólares con el tipo de cambio configurado | 200 con la conversión · 400 si `amount` no es válido |
| GET | `/api/health` 🔎 | Estado de la aplicación, nombre y versión | 200 con `status`, `app` y `version` |

### GET /api/convert ✅

**Parámetros**

| Parámetro | Obligatorio | Descripción |
|---|---|---|
| `amount` | Sí | Monto en pesos. Sólo dígitos, con punto como separador decimal opcional (`160000`, `1500.50`). Tiene que ser mayor que cero. |

**Reglas de `amount`**

- Falta el parámetro, está vacío, no es numérico (`abc`), es cero (`0`) o es negativo (`-100`): responde 400. ✅
- Separador de miles o coma decimal (`1.500,50`) y notación científica (`1e3`): responde 400. ✅
- `+100` y `.5` también responden 400. 🔎 (prototipo, `openspec/changes/tkt-124-change/diagnosis.md`)
- Si el parámetro se repite, se usa el primer valor. 🔎 (prototipo, `diagnosis.md`)

**Respuesta 200 (conversión correcta)** ✅

| Campo | Tipo | Contenido |
|---|---|---|
| `amountArs` | número | Monto recibido, sin redondear |
| `rate` | número | Pesos por dólar (`fx.usdRate`) |
| `amountUsd` | número | `amountArs / rate`, redondeado a 2 decimales (criterio half-up) |
| `timestamp` | texto | Hora UTC en ISO-8601 con segundos y sufijo `Z` |

Los números se devuelven sin ceros finales: `100.00` aparece como `100`. ✅ (`scenarios-gate8/01-integer.txt`)

Redondeo half-up ✅: un resultado de `0.005` da `0.01` (`scenarios-gate8/03-tie.txt`), y uno de `0.000625` da `0` (`scenarios-gate8/04-sub-half-cent.txt`). Un monto chico puede dar `amountUsd` 0 con respuesta 200. Un resultado muy chico puede aparecer en notación exponencial (por ejemplo `1E-7`), que sigue siendo JSON válido. 🔎 (`.mule-agents/runs/tkt-124-change/aux/evidence-reviewer/` y revisión de evidencias)

Ejemplo de 200, con `amount=1500.50` (salida registrada en `scenarios-gate8/02-decimal.txt`):

```
GET /api/convert?amount=1500.50

HTTP/1.1 200 OK
Content-Type: application/json; charset=UTF-8

{
  "amountArs": 1500.5,
  "rate": 1600,
  "amountUsd": 0.94,
  "timestamp": "2026-12-15T09:17:18Z"
}
```

**Respuesta 400 (monto inválido)** ✅

Ejemplo con `amount=abc` (salida registrada en `scenarios-gate8/07-abc.txt`). El `correlationId` es único por llamada: el mismo valor aparece en la línea de log correspondiente, lo que permite a soporte ubicar el caso.

```
GET /api/convert?amount=abc

HTTP/1.1 400 Bad Request
Content-Type: application/json; charset=UTF-8

{
  "error": {
    "code": "INVALID_AMOUNT",
    "message": "The amount query parameter is required and must be a number greater than zero, using a dot as decimal separator.",
    "correlationId": "5367e100-f868-11f1-8c95-ce9ea3234c40",
    "timestamp": "2026-12-15T09:17:18Z"
  }
}
```

El código es siempre `INVALID_AMOUNT`. El cuerpo no muestra detalles internos. El mensaje está en inglés. ✅ (spec, decisión P6)

### GET /api/health 🔎

Ejemplo registrado en `scenarios-gate8/12-health.txt`:

```
GET /api/health

HTTP/1.1 200 OK
Content-Type: application/json; charset=UTF-8

{
  "status": "UP",
  "app": "tx-currency-api-1.0.0-SNAPSHOT-mule-application",
  "version": "1.0.0-SNAPSHOT"
}
```

- `app` muestra el nombre del artefacto desplegado y no el valor de `app.name`: en el runtime, la property de sistema tiene precedencia sobre el archivo `app-config.yaml`. ✅ (`scenarios-gate8/12-health.txt`; `src/main/mule/health.xml:11`). Esto ya ocurría antes de TKT-124. Con la versión 1.0.0, el valor esperado es `tx-currency-api-1.0.0-mule-application`.
- El ejemplo de arriba es de la corrida del gate 8, anterior al bump de versión: por eso `version` dice `1.0.0-SNAPSHOT`. El jar 1.0.0 generado contiene `app.version` `1.0.0`. La comprobación en runtime queda para el gate 10. 🔎

## Flujos principales

**Convertir un monto** ✅ (`src/main/mule/convert.xml`, `get-convert-flow`)
1. Recibe `GET /api/convert` y registra en el log que la consulta llegó.
2. Valida `amount`: debe contener sólo dígitos, con punto decimal opcional, y ser mayor que cero.
3. Si es válido, calcula `amountUsd` con el tipo de cambio configurado y responde 200.
4. Si no es válido, registra un aviso (WARN) con el `correlationId` y responde 400 `INVALID_AMOUNT`. No hay conversión, y el flujo se corta en el rechazo: no se registra el fin de la consulta.
5. Sólo en la conversión correcta, registra el fin de la consulta.

**Consultar el estado** 🔎 (`src/main/mule/health.xml`, `get-health-flow`)
1. Recibe `GET /api/health` y responde con `status` `UP`, `app` y `version`. No llama a otros sistemas.

## Transformaciones clave

| Cálculo | Regla | Fuente |
|---|---|---|
| `amountUsd` | `amountArs / rate`, redondeado a 2 decimales con criterio half-up | ✅ `dwl/convert/conversion-response.dwl`; escenarios 02, 03, 04 |
| `rate` | Valor de `fx.usdRate` (1600 en la configuración entregada) | ✅ escenarios 01 y 13 (con `fx.usdRate` = 2000 da `amountUsd` 80) |
| `timestamp` | Hora UTC en ISO-8601 con segundos y `Z` | ✅ escenarios 01 y 05 |
| Validación de `amount` | Sólo dígitos con punto opcional, y mayor que cero | ✅ `convert.xml` (condición del `choice`); escenarios 05 a 11 |

## Manejo de errores

| Situación | Comportamiento | Respuesta / efecto |
|---|---|---|
| `amount` faltante, vacío, no numérico, cero, negativo, con separador de miles o en notación científica | Rechazo controlado; queda un WARN en el log | 400 con `error.code` `INVALID_AMOUNT` ✅ |
| `fx.usdRate` negativo | No se valida (decisión aceptada) | 200 con `amountUsd` negativo, por ejemplo -100 para 160000 🔎 |
| `fx.usdRate` igual a 0, con texto o ausente | No se valida (decisión aceptada) | 500 con cuerpo vacío (`aux/evidence-reviewer/http-rate0.txt`) 🔎 |
| Error no previsto en otra parte de la conversión | Se registra en el log del runtime | 500 con cuerpo vacío; no se exponen detalles internos 🔎 |

Los montos inválidos son un caso de negocio y no un error técnico. Por eso no se registran como ERROR.

## Configuración por entorno

| Property | Propósito | Sensible |
|---|---|---|
| `fx.usdRate` | Tipo de cambio: pesos por dólar. Valor entregado: `"1600"`. Se puede cambiar en `app-config.yaml` o con una property de sistema al arrancar (`-M-Dfx.usdRate=2000`); cambiarla requiere reiniciar. ✅ (escenario 13) | No |
| `http.port` | Puerto HTTP en el que escucha la aplicación. Valor entregado: `"8081"`. 🔎 (`src/main/mule/global.xml:11-13`) | No |
| `app.name` | Nombre de la aplicación. Valor entregado: `"tx-currency-api"`. En el runtime, `/api/health` muestra el nombre del artefacto, no este valor. ✅ | No |
| `app.version` | Versión informada. Valor entregado: `"1.0.0"`. La corrida del gate 8 devolvió `1.0.0-SNAPSHOT` porque se hizo antes del bump; el jar 1.0.0 contiene `app.version` `1.0.0`. La comprobación en runtime queda para el gate 10. 🔎 | No |

El archivo de configuración es `src/main/resources/properties/app-config.yaml`. Es el mismo para todos los entornos. 🔎 (`src/main/mule/global.xml:9`)

**Logs** 🔎 (`src/main/resources/log4j2.xml`)
- Archivo: `<mule.home>/logs/tx-currency-api.log`. Se rota a los 10 MB y se conservan hasta 10 archivos, con nombre `tx-currency-api-<n>.log`.
- Cada línea trae la hora, el nivel, el `correlationId` y el mensaje. Por ejemplo: `INFO ... event: 53617860-... com.example.demo.tx-currency-api.convert: GET /api/convert received, correlationId=53617860-...`
- Una conversión correcta deja dos líneas INFO (inicio y fin). Un rechazo deja INFO de inicio y WARN de rechazo. El valor de `amount` no se registra.
- Este archivo reemplaza al log que generaba el runtime antes (`logs/mule-app-<artefacto>.log`). Quien lea o recolecte logs tiene que usar la ruta nueva.
- Los logs no salen por consola. 🔎

## Dependencias relevantes 🔎
- Mule runtime 4.9.x (`mule-artifact.json`: versión mínima 4.9.0; `pom.xml`: `app.runtime` 4.9.0). La verificación se hizo con Mule EE 4.9.22 standalone (`scenarios-gate8/`, `diagnosis.md`).
- Java 17 (`mule-artifact.json`).
- Conector HTTP `mule-http-connector` 1.10.4 (`pom.xml`). No cambió en este ticket.
- MUnit 3.4.0 declarado en `pom.xml`, sin suites de prueba (ver Limitaciones).

## Cómo levantarla

**Requisitos:** Java 17, runtime Mule 4.9.x standalone y Maven. El build funciona sin conexión (`mvn -o`).

**1. Compilar** (el jar queda en `target/`)

```bash
mvn -o package -DskipTests
```

```powershell
mvn -o package -DskipTests
```

**2. Copiar el jar al runtime** (servidor propio, en la máquina local). El nombre del jar depende de la versión del pom: `tx-currency-api-1.0.0-mule-application.jar` con la versión actual.

```bash
cp target/tx-currency-api-1.0.0-mule-application.jar "$MULE_HOME/apps/"
```

```powershell
Copy-Item target\tx-currency-api-1.0.0-mule-application.jar -Destination "$env:MULE_HOME\apps\"
```

**3. Arrancar el runtime** (la forma exacta en Windows queda por confirmar)

```bash
"$MULE_HOME/bin/mule" console
```

```powershell
& "$env:MULE_HOME\bin\mule.bat" console
```

Para probar otro tipo de cambio sin tocar el archivo:

```bash
"$MULE_HOME/bin/mule" console -M-Dfx.usdRate=2000
```

```powershell
& "$env:MULE_HOME\bin\mule.bat" console -M-Dfx.usdRate=2000
```

**4. Probar**

Los ejemplos usan el puerto configurado (8081). Las salidas de `scenarios-gate8/` no registran el puerto de la prueba. Los valores de `timestamp` y `correlationId` cambian en cada llamada.

```bash
curl -i "http://localhost:8081/api/health"
curl -i "http://localhost:8081/api/convert?amount=160000"
curl -i "http://localhost:8081/api/convert?amount=1500.50"
curl -i "http://localhost:8081/api/convert?amount=abc"
```

```powershell
curl.exe -i "http://localhost:8081/api/health"
curl.exe -i "http://localhost:8081/api/convert?amount=160000"
curl.exe -i "http://localhost:8081/api/convert?amount=1500.50"
curl.exe -i "http://localhost:8081/api/convert?amount=abc"
```

Resultados esperados, según `scenarios-gate8/`:

| Llamada | Estado | Campo clave |
|---|---|---|
| `amount=160000` | 200 | `amountUsd` 100 |
| `amount=1500.50` | 200 | `amountUsd` 0.94 |
| `amount=abc` | 400 | `error.code` `INVALID_AMOUNT` |
| `/api/health` | 200 | `status` `UP` |

## Limitaciones aceptadas

- **Sin pruebas automáticas.** No hay suites MUnit. La verificación de los 16 escenarios de la spec fue manual, con la salida guardada en `scenarios-gate8/`. El build se ejecuta con `-DskipTests`. ✅ (decisión registrada en `proposal.md`; `mulesoft-build.md`)
- **`fx.usdRate` no se valida.** Con un valor negativo, la conversión responde 200 con importe negativo. Con 0, texto o ausente, responde 500 con cuerpo vacío. Esta limitación se aceptó en el gate 3 y en el gate 8. 🔎
- **Sin manejo global de errores.** Un error no previsto responde 500 con cuerpo vacío, y no con la estructura de `INVALID_AMOUNT`. Este punto es preexistente en la integración y se trata en un change aparte (ERR-001). 🔎
- **Host del listener literal.** `global.xml` fija `0.0.0.0`, no una property (CFG-001, preexistente, change aparte). 🔎
- **Logs sólo en archivo.** Si el destino de despliegue recolecta la salida de consola, esas líneas no aparecen. 🔎

<!-- manual -->
<!-- Secciones agregadas a mano: el agente no las modifica -->
<!-- /manual -->

## Historial de cambios
| Versión | Change (OpenSpec) | Resumen |
|---|---|---|
| — | `chore: initial tx-currency-api integration` (4b3e63f) | Integración inicial con `GET /api/health` |
| 1.0.0 | `tkt-124-change` (TKT-124) | Agrega `GET /api/convert` con `fx.usdRate` (1600), validación de `amount` y log propio en `tx-currency-api.log`. Corrige `app.name` a `tx-currency-api` y el título de este README. |

## Preguntas abiertas
- ❓ Comprobar en el runtime que `/api/health` devuelve `version` `1.0.0` con el jar 1.0.0. El jar ya tiene `app.version` `1.0.0`; la comprobación queda para el gate 10.
- ❓ Las imágenes de la sección de gobernanza no existen en el repositorio: `docs/` está vacía. Hay que agregarlas o quitar las referencias.
- ❓ ¿La sección "Ticket de práctica" (DEMO-1) se conserva en este README o se quita? Es material del demo de gobernanza y no corresponde a un ticket de esta integración.
- ❓ ¿Se abre un change para validar `fx.usdRate` (negativo, cero o texto)? Hoy queda como limitación aceptada.
- ❓ Versión del runtime de UAT y de producción [confirmar].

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

> ❓ Las imágenes anteriores no están en `docs/img/` en este repositorio. Las referencias se conservan a la espera de que se agreguen.
> Las mismas imágenes están en PNG en `docs/img/` para pegarlas en Confluence, Teams o una presentación.

## Puesta en marcha de la gobernanza (una vez)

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
