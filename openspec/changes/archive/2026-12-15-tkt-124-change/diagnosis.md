# Diagnóstico TKT-124: convertir ARS a USD

Base analizada: `develop` (672b4d5), igual a la rama activa salvo este change. Confianza: `[verificado]`, `[inferido]`, `[confirmar]`.

## Conclusión

- El cambio es viable con 5 archivos (4 previstos en la fase 2 y `log4j2.xml`, agregado tras el rechazo del gate 8), sin tocar `pom.xml`, `global.xml` ni `health.xml`.
- El carril `feature` es correcto: agrega un recurso y una property, y no cambia el contrato de `/api/health`.
- El build del perfil funciona offline y hay un runtime Mule 4.9.22 local para comprobar los 16 escenarios a mano.
- Un prototipo descartable del diseño dio los resultados esperados en ese runtime. No reemplaza la verificación del código real.
- Aceptado en el gate 3: con un tipo de cambio negativo, la API responde 200 con un importe negativo (pregunta P1).

## Cómo funciona hoy

- **Entrada**: un listener en `0.0.0.0:${http.port}` (`src/main/mule/global.xml:11-13`), puerto 8081 (`src/main/resources/properties/app-config.yaml:5`). `[verificado]`
- **Flujo**: sólo `get-health-flow`, que arma el JSON con DataWeave y `p(...)` (`src/main/mule/health.xml:9-12`). No llama a otros sistemas. `[verificado]`
- **Configuración**: un único `app-config.yaml` para todos los entornos (`src/main/mule/global.xml:9`). `[verificado]`
- **Errores**: no hay error handler global ni por flujo. El listener responde por defecto 500 con la descripción del error como cuerpo ([HTTP Listener](https://docs.mulesoft.com/http-connector/latest/http-listener-ref)). `[verificado]`

## Puntos de extensión e impacto

| Archivo | Acción | Contenido |
|---|---|---|
| `src/main/mule/convert.xml` | crear | `get-convert-flow`: listener, validación, respuesta y manejo del 400 |
| `src/main/resources/dwl/convert/conversion-response.dwl` | crear | cálculo y respuesta 200 |
| `src/main/resources/dwl/convert/invalid-amount-response.dwl` | crear | cuerpo del 400 |
| `src/main/resources/properties/app-config.yaml` | modificar | agregar `fx.usdRate: "1600"`; corregir `app.name` a `tx-currency-api` (cambio manual de la persona, confirmado para este ticket) |
| `src/main/resources/log4j2.xml` | crear (REV-001) | nivel INFO para `com.example.demo` y archivo de log propio |
| `README.md` | modificar en la fase 9 | documentar el endpoint (hoy dice que hay uno solo) y corregir el título `mule-demo-gobernanza` |

Dependencias nuevas: ninguna. Consumidores afectados: ninguno conocido.

`app.name` sólo se usa en `src/main/mule/health.xml:11`. En el runtime, la property de sistema `app.name` tiene precedencia y `/api/health` devuelve el nombre del artefacto desplegado (`.mule-agents/runs/tkt-124-change/scenarios/12-health.txt`). Por eso la corrección puede no verse en la respuesta.

## Precisión y redondeo

- DataWeave tiene un solo tipo `Number` y no pierde precisión en las operaciones ([tipos](https://docs.mulesoft.com/dataweave/latest/dataweave-types)). Por eso `"1500.50" as Number` se puede devolver sin redondear.
- `toString(número, "0.00", "US", "HALF_UP") as Number`, de `dw::util::Coercions`, redondea half-up de forma documentada ([toString](https://docs.mulesoft.com/dataweave/latest/dw-coercions-functions-tostring)).
- El locale se fija porque, si se omite, se usa el de la JVM. El prototipo se probó con una JVM en `es_AR`.
- `[verificado]` en el prototipo: 8 da 0.01, 1 da 0, 1500.50 da 0.94. `12345678901234567890.123456789` vuelve idéntico en `amountArs`; un cliente que use punto flotante puede perder dígitos al leerlo.

## Opciones

| Opción | A favor | En contra |
|---|---|---|
| **A (recomendada)**: `raise-error` `APP:INVALID_AMOUNT`, `on-error-propagate` en el flujo y `http:error-response` con status por variable | Sigue la skill `mule-error-handling`; el flujo queda marcado como fallido; no necesita handler global | Los errores no previstos dan 500 con cuerpo vacío en lugar de la descripción por defecto |
| B: armar el 400 en la rama `otherwise` del `choice`, sin error | Menos XML | El rechazo figura como ejecución exitosa y se aparta de la skill |
| C: módulo de validación | Validaciones declarativas | Exige una dependencia nueva, en contra de D4 |

El detalle de la opción A está en `design.md`.

## Build (fase 6)

Comando que corresponde: **`mvn -o package -DskipTests`** (`build.command` del perfil), ejecutado con `run-budgeted.mjs` y Java 17.

- `[verificado]` Smoke ejecutado sobre el código actual: BUILD SUCCESS offline en 4 s. Log: `.mule-agents/runs/tkt-124-change/smoke-log-01.txt`. Regeneró el jar en `target/`, que está ignorado por git.
- El plugin de MUnit se omite con `skipTests`, así que el umbral del 80% (`pom.xml:42`) no se evalúa.
- **No usar `mvn -o test`** (`build.testCommand`): según la documentación, MUnit hace fallar el build si no encuentra suites ([MUnit Maven Plugin](https://docs.mulesoft.com/munit/latest/munit-maven-plugin)). No lo ejecuté; que aplique a la versión 3.4.0 es `[inferido]`.
- La evidencia `mulesoft-build` debe decir que no hubo tests ni cobertura. Un build en verde sólo prueba que la aplicación empaqueta.
- En la fase 5, la regla TST-001 (sin suites MUnit, `major`) va a aparecer por decisión de la persona.

## Verificación de los 16 escenarios sin MUnit

**Hay runtime local**: Mule EE 4.9.22 en `~/AnypointCodeBuilder/runtime/mule-enterprise-standalone-4.9.22`, con licencia de evaluación hasta el 2027-01-04. `[verificado]`

No conviene usarlo directamente, porque tiene desplegada `weather-api`. Se usa una copia sin `apps` ni `logs`:

```bash
SRC=~/AnypointCodeBuilder/runtime/mule-enterprise-standalone-4.9.22
RT=$(mktemp -d)/mule; mkdir -p "$RT/apps" "$RT/logs"
for d in bin conf domains lib policies server-plugins services tools; do cp -R "$SRC/$d" "$RT/"; done
cp target/*-mule-application.jar "$RT/apps/"
export JAVA_HOME=<javaHome de toolchain-resolver> MULE_HOME="$RT" MULE_BASE="$RT"
"$RT/bin/mule" console -M-Dhttp.port=18081
# en otra terminal, cuando /api/health responda 200:
curl -i 'http://localhost:18081/api/convert?amount=8'
```

- En mi entorno hubo que agregar `wrapper.backend.type=SOCKET` al `conf/wrapper.conf` de la copia para que arrancara.
- El escenario con tipo de cambio 2000 se prueba reiniciando con `-M-Dfx.usdRate=2000`: la property de sistema tiene precedencia ([jerarquía](https://docs.mulesoft.com/mule-runtime/latest/configuring-properties)). `[verificado]`
- La comprobación es manual: no queda una prueba de regresión automática para cambios futuros.

### Qué se probó con el prototipo

Se desplegó en una copia temporal del runtime, fuera del repositorio. Los requests de los 16 escenarios dieron el status y los valores esperados. También:

| Caso | Resultado |
|---|---|
| `+100`, `.5`, `0.00` | 400 |
| `amount=8&amount=abc` | 200; se usa el primer valor |
| `fx.usdRate` = `0`, `abc` o ausente | la aplicación arranca; un monto válido da 500 con cuerpo vacío |
| `fx.usdRate` = `-1600` | **200 con `amountUsd` -100** |

Los loggers del diseño no formaron parte del prototipo. Por eso no se detectó que los INFO no se emitían: el runtime deja el nivel general en WARN y la aplicación no tenía `log4j2.xml` (REV-001). La solución está en `design.md`, decisión 6.

## Riesgos

| Riesgo | Mitigación |
|---|---|
| Tipo de cambio mal configurado: 500, o 200 con importe negativo | Aceptado en el gate 3 (P1) |
| Tipo de cambio desactualizado: es un valor fijo | Aceptado en la necesidad; cambiarlo exige reiniciar o redesplegar |
| Sin regresión automática | Ejecutar los 16 escenarios en la fase 6 y guardar la salida |
| Runtime local 4.9.22 y `app.runtime` 4.9.0 (`pom.xml:13`) | Repetir una prueba corta en UAT; la versión de UAT es `[confirmar]` |

## Preguntas resueltas

P1 a P8 se resolvieron en el gate 3 con los defaults propuestos; ver `proposal.md`.

- **Destino de despliegue.** Es un servidor propio, la máquina de la persona, y los logs en archivo se aceptaron en el gate 8 (`.mule-agents/governance/TKT-124.json`). Si pasa a CloudHub o contenedores, habría que sumar un appender de consola o el que esa plataforma recolecte.
