# Tasks

No hay tareas de MUnit por decisión de la persona (`munit.required: false`).

## 1. Configuración

- [x] 1.1 Agregar `fx.usdRate: "1600"` en `src/main/resources/properties/app-config.yaml`, sin modificar las demás claves. Verificar con `git diff` que sólo se agrega el bloque `fx`. Nota de cierre: después se corrigió también `app.name` en el mismo archivo; ver 4.7.

## 2. Endpoint de conversión

- [x] 2.1 Crear `src/main/resources/dwl/convert/conversion-response.dwl` con `amountArs`, `rate`, `amountUsd` y `timestamp` (design, decisiones 4 y 5). Verificar con los escenarios 200 en 3.2.
- [x] 2.2 Crear `src/main/resources/dwl/convert/invalid-amount-response.dwl` con `error.code`, `message`, `correlationId` y `timestamp`. Verificar con los escenarios 400 en 3.2.
- [x] 2.3 Crear `src/main/mule/convert.xml` con `get-convert-flow`: listener, validación, error `APP:INVALID_AMOUNT`, respuesta 400 y loggers (design, decisiones 1, 2, 3 y 6). Verificar que `global.xml` y `health.xml` no tienen cambios.

## 3. Verificación integrada

- [x] 3.1 Ejecutar `mvn -o package -DskipTests` con `run-budgeted.mjs`. Verificar BUILD SUCCESS y que el jar incluye `convert.xml` y los dos `.dwl`.
- [x] 3.2 Desplegar el jar en una copia del runtime 4.9.22, según `diagnosis.md`, y ejecutar los 16 escenarios de la spec, incluido el de tipo de cambio 2000. Guardar requests y respuestas en `.mule-agents/runs/tkt-124-change/`.
- [x] 3.3 En el mismo runtime, comprobar que `GET /api/health` sigue respondiendo 200 con `status`, `app` y `version`.

## 4. Correcciones del gate 8

- [x] 4.1 Crear `src/main/resources/log4j2.xml` con la configuración de design, decisión 6 (REV-001). Verificar en 4.6 que aparecen los INFO.
- [x] 4.2 En `src/main/mule/convert.xml`, declarar `xmlns:doc` y agregar `doc:name` descriptivo a los componentes relevantes (REV-004).
- [x] 4.3 En `src/main/mule/convert.xml`, quitar `enableNotifications="false"` y conservar `logException="false"` (REV-005). Verificar con una búsqueda que sólo queda el segundo.
- [x] 4.4 Ejecutar `mvn -o package -DskipTests` con `run-budgeted.mjs`. Verificar BUILD SUCCESS, que el jar incluye `log4j2.xml`, y con `git diff develop` que `pom.xml`, `global.xml` y `health.xml` no tienen cambios.
- [x] 4.5 Desplegar el jar nuevo en una copia del runtime 4.9.x, según `diagnosis.md`, y repetir los 16 escenarios de la spec y `GET /api/health`. Guardar requests y respuestas en `.mule-agents/runs/tkt-124-change/`.
- [x] 4.6 En `logs/tx-currency-api.log` de esa copia, comprobar que una conversión correcta deja los INFO de inicio y fin, que un 400 deja el INFO de inicio y el WARN de rechazo, y que cada línea lleva el `correlationId` de su request. Guardar el extracto en la misma carpeta.
- [x] 4.7 Conservar `app.name: "tx-currency-api"` en `src/main/resources/properties/app-config.yaml`, ya corregido a mano por la persona. Verificar con `git diff develop` que los únicos cambios del archivo son ese valor y el bloque `fx`. No se espera un cambio visible en `GET /api/health`.

## Workflow follow-up

- Fase 9: documentar `GET /api/convert` y `fx.usdRate` en `README.md`, y corregir su título `mule-demo-gobernanza` (`mulesoft-functional-doc`).
- Después del gate 10: archivar el change.
