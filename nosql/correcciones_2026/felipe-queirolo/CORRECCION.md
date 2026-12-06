# Corrección — Tarea 2 NoSQL 2026

## Datos del estudiante

- **Estudiante:** Felipe Queirolo
- **Repositorio:** https://github.com/fmq203/FQ-NoSQL-2026 (carpeta `TAREA 2`)
- **Proyecto:** EventFlow — 3 microservicios FastAPI con **MongoDB + 2 instancias de Redis + PostgreSQL** (event_log CQRS), pago+inventario atómico en script Lua, circuit breaker, caché AP con stale-if-error, demo HTML, JMeter y presentación
- **Commits:** ~100 en el repo, todos con convención temática (feat/fix/docs/test + alcance por servicio), con registro de proceso en `brain/` y specs en `.specify/`
- **Tamaño:** 3 servicios Python completos, **69 archivos de test (~5.500 líneas)**, specs formales por feature, demo con control de contenedores, plan JMeter con escenario de doble venta, presentación PDF

**NOTA: 11.5 / 12**

---

## Resumen de la entrega

| Servicio | Puerto | Datos |
|---|---|---|
| `usuarios-service` | 8001 | MongoDB (colección `usuarios`) + caché Redis (`redis-cache`) |
| `eventos-service` | 8002 | MongoDB (`eventos`) + caché Redis |
| `reservas-service` | 8003 | Redis (pago+inventario, AOF) + MongoDB (`reservas`) + PostgreSQL (`event_log`) |

Stack de 7 contenedores con healthchecks completos, Makefile con `build/up/health/test/logs/down`, specs formales (`.specify/specs/001..003`), documentación de decisiones en `brain/` (selección de BD, estrategia de consistencia, patrones), demo HTML estática con pipeline animado e inyección de 6 escenarios de falla, y presentación de defensa en PDF.

## Criterios evaluados

| Criterio | Evaluación |
|---|---|
| Justificación NoSQL / asignación | 10/10 — Mongo documental para perfiles/eventos/reservas con operadores atómicos; Redis para el camino transaccional (scripts Lua) y aparte para caché AP; PostgreSQL solo como event_log analítico complementario (explicitamente "no cuenta como una de las dos NoSQL"); descartes de Cassandra/DynamoDB justificados por escala |
| Anti-sobreventa | 10/10 — Script Lua `pagar_y_decrementar`: verificación de stock + `DECRBY` + registro del pago en una ejecución indivisible (Redis ejecuta scripts de a uno), con siembra `SETNX` de la clave de inventario comentando exactamente la carrera que evita ("dos reservas compiten por la MISMA clave, nunca por dos semillas distintas") + defensa adicional `$elemMatch` en Eventos |
| Idempotencia | 10/10 — Doble nivel: hash `pago:{reserva_id}` con TTL de 90 días (reintento no vuelve a descontar, devuelve lo ya pagado) y `_id = reserva_id` en Mongo; la compensación Lua es idempotente (si no hay pago, no hace nada). Reintento devuelve 200, no 201 |
| SAGA / compensaciones | 10/10 — Orquestada con cadena (ValidadorDeDatos → ValidadorInventario → ValidadorEvento → ProcesadorPago → ConfirmadorReserva → Auditor), solo pasos 4-5 con efectos, compensación que lee `inventario_key` desde el hash del pago (no recalcula la clave — evita revertir el stock equivocado) |
| Consistencia AP/CP | 10/10 — Caché de lecturas con estados fresco/STALE/BYPASS, `stale-if-error` **verificado con MongoDB detenido** (200 HIT/STALE, health unhealthy, lectura estricta 503 con `Retry-After`), `no-cache` obligatorio en el camino transaccional, dos instancias Redis separadas para que una caída no cruce caminos. Y honestidad sobresaliente: mide que la caché **no** baja la latencia de un lookup por `_id` (p50 10ms vs 8ms) y declara que su valor es disponibilidad |
| CQRS / Event Sourcing | 10/10 — `event_log` append-only en PostgreSQL con vistas analíticas SQL + índice GIN + particionado mensual + endpoint de auditoría por reserva. Es la implementación CQRS más real de las entregas |
| Privacidad | 10/10 — Export anonimizada con decisión de diseño fina: descartó su primera versión (SHA-256 truncado de DNI = seudonimización débil reversible por diccionario) y pasó a eliminación + HMAC con clave; PII eliminada del `event_log` y `saga_log` por ser append-only; CSV con neutralización de formula injection; límites reconocidos (sin k-anonimato) |
| Pruebas | 10/10 — 69 archivos / ~5.500 líneas: unitarias, contract (incluye verificación de OpenAPI), integración, performance, docker build, y **quality gates** (type hints, docstrings, sin TODO/FIXME, sin print). JMeter con escenario de doble venta explícito |
| Dinero | 7/10 — `monto` y `total_pagado` tipados como **`float`** en toda la cadena (models Pydantic, `historial_compras`, argumento del script Lua). Es el defecto técnico más notorio de la entrega; otros grupos usaron Decimal/BigDecimal exactamente por esto |
| Despliegue / repositorio | 10/10 — Historial disciplinado con convención y alcance por servicio; único punto del repo compartido con la Tarea 1 (correcto y limpio) |

---

## Cosas buenas del proyecto

1. **El script Lua es el corazón técnico mejor resuelto del curso.** `pagar_y_decrementar` une la decisión de venta (stock suficiente), el efecto (DECRBY) y la evidencia (hash del pago) en una sola ejecución atómica; el `SETNX` de siembra está elegido para que dos reservas concurrentes compitan por la misma clave, y el comentario documenta la carrera que evita. La compensación recupera la `inventario_key` desde el hash del pago, no la recalcula: exactamente el detalle que evita revertir el stock equivocado.
2. **La caché AP tiene verificación de fallas real, no promesas:** con MongoDB detenido se demuestra HIT → STALE → health unhealthy → 503 en la lectura estricta (con `Retry-After`, no 500) → recuperación automática. Y la autocrítica sobre latencia (la caché no acelera un lookup por `_id`) es honestidad de nivel profesional: el valor es disponibilidad y descargar Mongo, no velocidad.
3. **CQRS implementado de verdad:** `event_log` append-only, vistas SQL analíticas separadas del modelo operativo, particionado mensual, endpoint `GET /api/reservar/{id}/audit`. Responde "qué pasó en cada intento" incluyendo SAGAs compensadas.
4. **Privacidad con razonamiento de grado:** el grupo que hash-ea DNI se queda en seudonimización débil; Felipe lo detectó en su propia primera versión, la descartó y documentó por qué, eligiendo eliminación + HMAC de UUID (no enumerable) + generalización temporal. Además eliminó PII de logs append-only *antes* de escribirlos (lo que entra no sale), y blindó el CSV contra formula injection.
5. **Separación de las dos Redis por rol** (transaccional con AOF vs caché sin persistencia con LRU y tope de memoria): una caída de la caché no toca compras, una caída del Redis de pagos no toca lecturas. Arquitectura de fallas pensada, no accidental.
6. **Proceso de ingeniería ejemplar:** specs formales por feature con checklists, `brain/` con decisiones y learnings, commits temáticos por servicio, quality gates que se auto-testean (type hints y docstrings obligatorios, sin TODO), JMeter centrado en el riesgo real (doble venta) y no en vanidad.
7. **Demo para la defensa de otro nivel:** página estática sin build que llama las APIs en vivo, pipeline animado, 6 escenarios de falla, control de subir/bajar contenedores desde la página (con guard de localhost), y botón de limpieza de datos.

## Oportunidades de mejora

1. **Dinero en `float`:** `monto: float`, `total_pagado: float` en modelos, historial y argumento Lua. IEEE-754 acumula error de redondeo y el Lua lo recibe como string decimal — conviene `Decimal` con quantize (o centavos como `int`) y el monto como string de escala fija. Es el único defecto "de libro" de la entrega.
2. **MongoDB de un solo nodo:** `secondaryPreferred` está configurado pero no tiene efecto (lo declara). Un replica set de 2 nodos convertiría la promesa AP en algo demostrable, igual que la caché ya lo fue.
3. **Propagación de cambios de aforo hacia la semilla de Redis:** la clave ya es inequívoca (`evento:{id}:categoria:{cat}:disponibles`), pero el `SETNX` solo siembra la primera vez con el aforo leído en ese momento. Conviene explicitar el mecanismo por el que un cambio de aforo posterior (reposición o reducción en Eventos Service) llega al contador transaccional — invalidación de la clave para re-sembrar o un endpoint administrativo —, porque hoy la ventana queda implícita en el diseño.
4. **Sin `Idempotency-Key` de cabecera estándar:** la idempotencia vive en `reserva_id` del cuerpo (funcionalmente equivalente); una cabecera estándar haría el contrato más recognible para un cliente real.
5. **PostgreSQL añade un cuarto motor:** la justificación existe (ACID para el log), pero en una próxima iteración valdría comparar el costo operativo de mantenerlo contra un event_log en la propia Mongo (colección append-only con índice compuesto) para un despliegue más liviano.
6. Detalles menores: tests de docker build dependen de tener Docker disponible en el entorno de test (acopla el `make test` a Docker Desktop); la demo escrita en HTML puro es un plus pero convendría versión con `?api=` configurable para correrla fuera de localhost.

---

## Dos preguntas para el estudiante

1. En `pagar_y_decrementar` la clave de inventario se siembra con `SETNX` la primera vez, con el aforo real que `ValidadorEvento` acaba de leer del Eventos Service. Contame exactamente qué carrera evita ese `SETNX` (¿qué pasaría sin él, con dos reservas concurrentes de un evento nuevo?), y qué pasa con la correctitud si mientras tanto el Eventos Service cambia el aforo de ese evento o se crea un segundo evento de la misma categoría que comparte la misma clave de inventario: ¿cómo garantiza el diseño que la semilla sembrada siga siendo el stock correcto, o dónde queda la ventana?
2. El `event_log` es append-only y por eso quitaste el `nombre` del usuario de los pasos de la SAGA antes de escribir el evento ("lo que entra no se puede borrar"). Explicá esa decisión frente al derecho de supresión: si mañana un usuario pide que se borre su historial y sus huellas en la auditoría, ¿qué se puede y qué no con un log append-only, y qué diseño alternativo (p. ej. seudónimo HMAC en el log + tabla de correspondencia borrable) resuelve ese conflicto? Conectalo con tu propia estrategia del export (anónimo por defecto vs seudonimizado con clave).

*(Respuestas esperadas en el apéndice.)*

---

## Apéndice — Respuestas esperadas

### A.1 La siembra `SETNX` de la clave de inventario

- **La carrera que evita:** sin `SETNX`, dos reservas concurrentes del primer pedido sobre un evento nuevo podrían cada una escribir su propia "semilla" del stock: la segunda sobrescribiría el valor ya decrementado por la primera (`GET` → decide → `SET`), y el stock total quedaría inflado (doble venta silenciosa). Con `SETNX` la semilla se escribe **una sola vez** y las demás reservas compiten sobre esa misma clave con `DECRBY` condicionado dentro del script — el argumento de la semilla es irrelevante para quien llega tarde.
- **Aforo cambiante:** el diseño correcto debe responder que la ventana existe **si la semilla ya está sembrada y el aforo cambia después**: el `SETNX` no la va a actualizar (por diseño: solo la primera llamada escribe). La respuesta completa reconoce que el stock del camino de compra es una **copia transaccional** sembrada al primer uso, y que los cambios de aforo posteriores exigen propagación explícita (un endpoint administrativo que actualice la clave de Redis, o invalidación de la clave para que la próxima reserva la vuelva a sembrar con el aforo vigente). Si el código no tiene esa propagación, el fallo aceptable de la respuesta es "está en la lista de cosas a resolver"; si la tiene (re-seed), debe señalar dónde.
- **Segundo evento de la misma categoría:** la clave ya compone `evento_id` + `categoria` (`evento:{id}:categoria:{cat}:disponibles`), así que cada evento/categoría tiene su propio contador — la respuesta esperable es justamente esa distinción (el dueño del aforo es el Eventos Service; el contador transaccional es la copia en Redis sembrada al primer uso). La pregunta mide si el estudiante puede explicar cuál de los dos gana y con qué mecanismo se reconcilian (la SAGA sincroniza Eventos después de cobrar y revierte la venta en Redis si la sincronización falla: el dato mostrado puede quedar eventual, la decisión de venta nunca).

### A.2 Derecho de supresión sobre un log append-only

- **Qué se puede y qué no:** el `event_log` es la evidencia inmutable de transacciones; reescribirlo o borrar registros lo destruye como auditoría (y es exactamente lo que un append-only prohíbe). La respuesta esperable distingue: los datos **personales** que entraron por error deben prevenirse en el origen (lo que hizo: quitar `nombre` y email antes de escribir), pero las **huellas transaccionales ya escritas** con `usuario_id` quedan.
- **El conflicto:** `usuario_id` es un UUID opaco, pero quien tenga acceso a la colección `usuarios` (o al servicio) puede resolverlo — así que el log conserva potencial de re-identificación indirecta. Borrar el documento del usuario deja "UUIDs huérfanos" en el log (menos riesgo, no cero: el historial de compras del log sigue ligado a ese UUID).
- **El diseño alternativo:** seudonimizar en el log — escribir en el `event_log` un seudónimo `HMAC(clave, usuario_id)` y guardar la correspondencia en una tabla aparte protegida; el **borrado** se implementa como crypto-shredding: se destruye la clave/entrada de correspondencia del usuario y todos los eventos del log quedan irrecuperablemente anonimizados sin romper el append-only (la auditoría conserva conteos y motivos, pierde la ligadura con la persona). Es coherente con su propia distinción export por defecto (anónimo) vs con clave (seudonimizado = dato personal con obligaciones): la obligación de borrado se cumple borrando la clave, no los eventos. Las métricas agregadas por `evento_id` sobreviven; la ligadura con la persona no.
