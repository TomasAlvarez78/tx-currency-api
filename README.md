# tx-currency-api

API en Mule 4.9 que convierte un monto en pesos argentinos (ARS) a dólares (USD), con un tipo de cambio fijo definido en la configuración. No consulta cotizaciones en línea ni otros sistemas.

Versión actual: **1.0.0**

## Endpoints

| Método | Ruta | Qué hace |
|---|---|---|
| GET | `/api/convert?amount=<pesos>` | Convierte pesos a dólares |
| GET | `/api/health` | Informa si la aplicación está funcionando |

No requieren autenticación.

### GET /api/convert

```bash
curl -i "http://localhost:8081/api/convert?amount=160000"
```

Respuesta 200:

```json
{
  "amountArs": 160000,
  "rate": 1600,
  "amountUsd": 100,
  "timestamp": "2026-12-15T09:40:27Z"
}
```

| Campo | Contenido |
|---|---|
| `amountArs` | Monto recibido, sin redondear |
| `rate` | Pesos por dólar |
| `amountUsd` | `amountArs / rate`, redondeado a 2 decimales (half-up) |
| `timestamp` | Hora UTC en formato ISO-8601 |

Los números no llevan ceros finales: `100.00` se ve como `100`. Un monto muy chico puede dar `amountUsd` 0.

**Formato de `amount`:** sólo dígitos, con punto decimal opcional (`160000`, `1500.50`), y mayor que cero. Si falta o no cumple el formato (`abc`, `0`, `-100`, `1.500,50`, `1e3`), responde 400:

```json
{
  "error": {
    "code": "INVALID_AMOUNT",
    "message": "The amount query parameter is required and must be a number greater than zero, using a dot as decimal separator.",
    "correlationId": "8f9ebc90-f86b-11f1-b490-ce9ea3234c40",
    "timestamp": "2026-12-15T09:40:27Z"
  }
}
```

El `correlationId` permite encontrar la consulta en el log.

### GET /api/health

```json
{
  "status": "UP",
  "app": "tx-currency-api-1.0.0-mule-application",
  "version": "1.0.0"
}
```

`app` muestra el nombre del artefacto desplegado: el runtime define su propia property `app.name`, que tiene precedencia sobre la del archivo de configuración.

## Configuración

En `src/main/resources/properties/app-config.yaml`:

| Property | Valor | Uso |
|---|---|---|
| `fx.usdRate` | `"1600"` | Tipo de cambio: pesos por dólar |
| `http.port` | `"8081"` | Puerto HTTP |
| `app.name` | `"tx-currency-api"` | Nombre de la aplicación |
| `app.version` | `"1.0.0"` | Versión; debe coincidir con la de `pom.xml` |

Los valores van entre comillas. Para cambiar el tipo de cambio sin editar el archivo, arrancar Mule con `-M-Dfx.usdRate=<valor>`.

## Cómo levantarla

Requisitos: Java 17, Maven y Mule runtime 4.9.x.

**Con Anypoint Code Builder:** abrir la carpeta en VS Code y ejecutar "Run Mule Application".

**Con un runtime standalone:**

```bash
mvn package -DskipTests
cp target/tx-currency-api-1.0.0-mule-application.jar "$MULE_HOME/apps/"
"$MULE_HOME/bin/mule" console
```

En PowerShell:

```powershell
mvn package -DskipTests
Copy-Item target\tx-currency-api-1.0.0-mule-application.jar "$env:MULE_HOME\apps\"
& "$env:MULE_HOME\bin\mule.bat" console
```

## Logs

Se escriben en `$MULE_HOME/logs/tx-currency-api.log`, con rotación a los 10 MB y hasta 10 archivos. Cada conversión registra su inicio y su fin, y cada rechazo, una advertencia. El monto recibido no se registra.

## Limitaciones conocidas

- **Tipo de cambio sin validar:** con `fx.usdRate` negativo responde 200 con un monto negativo. Con `0`, texto o sin definir, responde 500 con cuerpo vacío.
- **Sin tests automáticos:** no hay suites MUnit; los escenarios de la spec se verifican a mano.
- **Logs sólo en archivo:** en CloudHub o contenedores habría que agregar la salida por consola.

## Estructura

| Ruta | Contenido |
|---|---|
| `src/main/mule/convert.xml` | Flujo de conversión |
| `src/main/mule/health.xml` | Flujo de estado |
| `src/main/mule/global.xml` | Configuración global y listener HTTP |
| `src/main/resources/dwl/convert/` | Respuestas 200 y 400 en DataWeave |
| `openspec/specs/currency-conversion/spec.md` | Requisitos y escenarios |

Los cambios se trabajan con OpenSpec, en una rama por ticket que sale de `develop`.
