# currency-conversion Specification

## Purpose

Permite obtener el equivalente en dólares (USD) de un monto en pesos (ARS), con un tipo de cambio configurado en la aplicación.

## Requirements

### Requirement: Convertir un monto de ARS a USD
El sistema SHALL exponer `GET /api/convert` y, ante un `amount` válido, responder 200 con un JSON que contenga los números `amountArs` (monto recibido, sin redondear), `rate` (pesos por dólar) y `amountUsd` (`amountArs / rate`), y el string `timestamp`.

#### Scenario: Monto entero
- **GIVEN** un tipo de cambio configurado de 1600
- **WHEN** se invoca `GET /api/convert?amount=160000`
- **THEN** responde 200 con `Content-Type` `application/json`
- **AND** el cuerpo tiene `amountArs` 160000, `rate` 1600, `amountUsd` 100 y `timestamp`

#### Scenario: Monto con punto decimal
- **GIVEN** un tipo de cambio configurado de 1600
- **WHEN** se invoca `GET /api/convert?amount=1500.50`
- **THEN** responde 200 con `amountArs` 1500.5 y `amountUsd` 0.94

### Requirement: Redondear el monto en USD
El sistema SHALL redondear `amountUsd` a 2 decimales con criterio half-up.

#### Scenario: Empate en el tercer decimal
- **GIVEN** un tipo de cambio configurado de 1600
- **WHEN** se invoca `GET /api/convert?amount=8`, cuyo resultado exacto es 0.005
- **THEN** responde 200 con `amountUsd` 0.01

#### Scenario: Monto menor a medio centavo de dólar
- **GIVEN** un tipo de cambio configurado de 1600
- **WHEN** se invoca `GET /api/convert?amount=1`, cuyo resultado exacto es 0.000625
- **THEN** responde 200 con `amountUsd` igual a 0

### Requirement: Informar la hora en UTC
El sistema SHALL informar `timestamp`, tanto en la respuesta 200 como en la 400, en ISO-8601 UTC con precisión de segundos y sufijo `Z`.

#### Scenario: Formato en una conversión correcta
- **WHEN** se invoca `GET /api/convert?amount=160000`
- **THEN** `timestamp` cumple `^\d{4}-\d{2}-\d{2}T\d{2}:\d{2}:\d{2}Z$` y corresponde a la hora UTC de la respuesta

#### Scenario: Formato en un error
- **WHEN** se invoca `GET /api/convert` sin `amount`
- **THEN** `error.timestamp` cumple `^\d{4}-\d{2}-\d{2}T\d{2}:\d{2}:\d{2}Z$`

### Requirement: Usar un tipo de cambio configurable
El sistema SHALL tomar el tipo de cambio de la property `fx.usdRate` de la aplicación, sin consultar sistemas externos. Su valor inicial MUST ser 1600.

#### Scenario: Valor inicial
- **GIVEN** la configuración entregada con la aplicación
- **WHEN** se invoca `GET /api/convert?amount=160000`
- **THEN** la respuesta tiene `rate` 1600

#### Scenario: Tipo de cambio modificado
- **GIVEN** la aplicación iniciada con `fx.usdRate` en "2000"
- **WHEN** se invoca `GET /api/convert?amount=160000`
- **THEN** responde 200 con `rate` 2000 y `amountUsd` 80

### Requirement: Rechazar montos inválidos
El sistema SHALL responder 400, sin convertir, cuando `amount` falte, no sea numérico o sea menor o igual a cero. Se considera numérico sólo un valor formado por dígitos y, opcionalmente, un punto seguido de más dígitos; un signo negativo también produce 400.

#### Scenario: Falta el parámetro
- **WHEN** se invoca `GET /api/convert`
- **THEN** responde 400 con `error.code` `INVALID_AMOUNT`

#### Scenario: Parámetro vacío
- **WHEN** se invoca `GET /api/convert?amount=`
- **THEN** responde 400 con `error.code` `INVALID_AMOUNT`

#### Scenario: Valor no numérico
- **WHEN** se invoca `GET /api/convert?amount=abc`
- **THEN** responde 400 con `error.code` `INVALID_AMOUNT`

#### Scenario: Monto cero
- **WHEN** se invoca `GET /api/convert?amount=0`
- **THEN** responde 400 con `error.code` `INVALID_AMOUNT`

#### Scenario: Monto negativo
- **WHEN** se invoca `GET /api/convert?amount=-100`
- **THEN** responde 400 con `error.code` `INVALID_AMOUNT`

#### Scenario: Separador de miles y coma decimal
- **WHEN** se invoca `GET /api/convert?amount=1.500,50`
- **THEN** responde 400 con `error.code` `INVALID_AMOUNT`

#### Scenario: Notación científica
- **WHEN** se invoca `GET /api/convert?amount=1e3`
- **THEN** responde 400 con `error.code` `INVALID_AMOUNT`

### Requirement: Devolver una estructura de error estándar
El sistema SHALL devolver en cada respuesta 400 un JSON con un objeto `error` que contenga `code`, `message`, `correlationId` y `timestamp`, sin exponer detalles internos.

#### Scenario: Cuerpo del error
- **WHEN** se invoca `GET /api/convert?amount=abc`
- **THEN** responde 400 con `Content-Type` `application/json`
- **AND** `error` contiene `code` `INVALID_AMOUNT` y valores no vacíos en `message`, `correlationId` y `timestamp`
- **AND** el cuerpo no contiene stack traces ni nombres de componentes internos
