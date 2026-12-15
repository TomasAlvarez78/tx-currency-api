# Design

La opción A fue aprobada en el gate 3. Las decisiones 3 y 6 se ajustaron después del rechazo del gate 8 (REV-001, REV-004 y REV-005). Motivación en `proposal.md`; estado actual, opciones y pruebas en `diagnosis.md`.

## Context

La aplicación no usa APIkit ni tiene error handler global, y `pom.xml` no se toca (D4). La validación y el 400 se resuelven dentro del flujo nuevo, con los conectores que ya están.

## Goals / Non-Goals

**Goals:** cumplir la spec `currency-conversion` con un flujo autocontenido y sin dependencias nuevas.

**Non-Goals:** error handler global (ERR-001), cambios en `global.xml` o `health.xml`, control del valor de `fx.usdRate` (P1), handler para errores no previstos.

## Decisions

### 1. Flujo propio en `src/main/mule/convert.xml`

`get-convert-flow` usa `httpListenerConfig`, con path `/api/convert` y `allowedMethods="GET"`, igual que `health.xml`. Secuencia: logger de inicio, `choice` de validación, transformación, logger de fin.

Los componentes relevantes llevan un `doc:name` descriptivo, en inglés, y el archivo declara `xmlns:doc` (REV-004). `health.xml` no se toca, aunque tenga la misma omisión.

### 2. Validar el texto antes de convertirlo

```
((attributes.queryParams.amount default "") matches /\d+(\.\d+)?/)
  and ((attributes.queryParams.amount as Number) > 0)
```

La expresión regular va primero para que `as Number` nunca reciba un texto inválido. Sin ella, `1e3` podría aceptarse como número.

### 3. El 400 como error de negocio del flujo

- `otherwise` ejecuta `raise-error` con tipo `APP:INVALID_AMOUNT`.
- Un `on-error-propagate` de ese tipo, dentro del flujo, arma el cuerpo con `invalid-amount-response.dwl` y fija `vars.httpStatus` en 400.
- El listener define `http:error-response` con `statusCode="#[vars.httpStatus default 500]"` y cuerpo `#[payload]`.

El cuerpo debe declararse: por defecto el listener devolvería la descripción del error, no el JSON. Como efecto, un error no previsto da 500 con cuerpo vacío y no expone detalles internos.

Atributos del `on-error-propagate`:

- `logException="false"` se conserva. Por defecto Mule registra el error con nivel ERROR antes de manejarlo ([documentación](https://docs.mulesoft.com/mule-runtime/latest/on-error-scope-concept)). Un monto inválido es un error del cliente, y el WARN de la decisión 6 ya lo registra. Los errores no previstos no pasan por este handler y se siguen registrando.
- `enableNotifications` no se declara (REV-005). Queda en su valor por defecto, `true`, para que un monitoreo basado en notificaciones vea los rechazos.

### 4. Calcular en `conversion-response.dwl`

- `amountArs`: `attributes.queryParams.amount as Number`, sin redondear.
- `rate`: `Mule::p("fx.usdRate") as Number`.
- `amountUsd`: `toString(amountArs / rate, "0.00", "US", "HALF_UP") as Number`, importando `toString` de `dw::util::Coercions`.

Se descartó `round(x * 100) / 100`: la documentación de [`round`](https://docs.mulesoft.com/dataweave/latest/dw-core-functions-round) no define cómo resuelve los empates.

### 5. Timestamp en UTC

`(now() >> "UTC") as String {format: "uuuu-MM-dd'T'HH:mm:ss'Z'"}`. Los paréntesis son necesarios, porque `as` tiene mayor precedencia que `>>`.

### 6. Logs

Logger INFO al inicio y al fin, y WARN en el rechazo, con `correlationId` y una `category` propia (P8). No se registra el payload ni el valor recibido en `amount`. Una conversión correcta deja dos INFO (inicio y fin); un rechazo deja el INFO de inicio y el WARN.

**Configuración (REV-001).** Sin `log4j2.xml` propio, la aplicación usa el del runtime, que deja el nivel general en WARN y descarta esos INFO. Se agrega `src/main/resources/log4j2.xml`:

| Elemento | Valor | Origen |
|---|---|---|
| Appender | `RollingFile` en `${sys:mule.home}/logs/tx-currency-api.log` | Plantilla de aplicación de Anypoint Code Builder |
| Rotación | 10 MB por archivo, hasta 10 (`tx-currency-api-%i.log`) | Misma plantilla |
| Patrón | `%-5p %d [%t] [processor: %X{processorPath}; event: %X{correlationId}] %c: %m%n` | Misma plantilla y runtime |
| `com.example.demo` | INFO | Pedido en REV-001 |
| `org.mule.runtime.core.internal.processor.LoggerMessageProcessor` | INFO | Plantilla y runtime; cubre loggers sin `category` |
| `AsyncRoot` | WARN, hacia el `RollingFile` | Igual que hoy en el runtime 4.9.22 |

La plantilla usa INFO como nivel general. Se deja WARN para no sumar ruido de arranque y porque es lo que recomienda la skill `mule-logging-observability` para producción. Todos los loggers son asíncronos: no bloquean el flujo, pero ante un corte abrupto pueden perderse las últimas líneas. El destino de despliegue es un servidor propio, la máquina de la persona, que aceptó los logs en archivo en el gate 8. En CloudHub o contenedores habría que sumar un appender que esa plataforma recolecte, como el de consola.

**Efecto de tener un `log4j2.xml` propio.**

- Reemplaza a la configuración del runtime para esta aplicación; no se combinan. Los cambios de nivel en `conf/log4j2.xml` del servidor dejan de afectarla.
- Los logs pasan de `logs/mule-app-<artefacto>.log` a `logs/tx-currency-api.log`. Quien lea o recolecte el archivo anterior debe cambiar la ruta.
- Afecta a toda la aplicación, también a `/api/health`, que hoy no tiene loggers.
- Los logs de la aplicación no salen por consola ni por `mule_ee.log`. Antes tampoco salían.

Comprobado en una copia temporal del runtime 4.9.22, con el flujo actual y esta configuración. La documentación general está en [Configuring Logging](https://docs.mulesoft.com/mule-runtime/4.9/logging-in-mule).

Se descartaron editar el `log4j2.xml` del runtime, porque no viaja con la aplicación, y quitar la `category` de los loggers, porque contradice P8.

## Risks / Trade-offs

- [Tipo de cambio inválido sin control] → aceptado en el gate 3 (P1).
- [Cambia el archivo de log de la aplicación] → avisar a quien opere el servidor antes de desplegar.
- [Logs sólo en archivo] → aceptado para el servidor propio. Si el destino cambia a CloudHub o contenedores, revisar los appenders antes de desplegar (decisión 6).
- [Sin tests automáticos] → verificación manual de los 16 escenarios, con la salida guardada como evidencia.

## Migration Plan

Se despliega la aplicación con la property y el `log4j2.xml` nuevos. Para volver atrás, se redespliega la versión anterior: no hay datos ni estado que migrar.
