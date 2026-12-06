# Corrección — Tarea 2 NoSQL 2026

## Datos del estudiante

- **Estudiante:** Fabricio Serafin
- **Repositorio:** https://github.com/CorAurum/NoSQL-ShopExpress
- **Proyecto:** ShopExpress — e-commerce de 3 microservicios (Spring Boot 3 / Java 21) con MongoDB + Redis, SAGA orquestada y Chain of Responsibility
- **Commits:** 2 (ambos por "Add files via upload" desde la web de GitHub, sin historial de desarrollo incremental)
- **Tamaño:** ~25 clases Java en 3 servicios, colección Postman completa, script de prueba de sobreventa

**NOTA: 11 / 12** *(nota condicionada a la defensa: el código es de altísimo nivel y habrá que verificar en la defensa oral el dominio de las decisiones más finas — ver preguntas)*

---

## Resumen de la entrega

| Servicio | Puerto | Persistencia |
|---|---|---|
| `usuarios-service` | 8081 | MongoDB `usuarios_db` + Redis (caché, db 0) |
| `catalogo-service` | 8082 | MongoDB `catalogo_db` + Redis (caché, db 1) |
| `pedidos-service` | 8083 | MongoDB `pedidos_db` + Redis (idempotencia, db 2) |

Levanta con `docker compose up --build` (multi-stage: no requiere Java local), healthchecks en Mongo y Redis (5s/20 reintentos), Redis con AOF para persistir claves de idempotencia, datos semilla y colección Postman asertada ejecutable con newman.

## Criterios evaluados

| Criterio | Evaluación |
|---|---|
| Modelado NoSQL | 10/10 — Embebido vs referencia decidido con motivo por relación; "referencia extendida" (pedido_id + resumen mínimo) es un patrón maduro; precio y nombre copiados como foto del momento de la compra |
| Anti-sobreventa (consistencia CP) | 10/10 — Reserva con `updateOne` **condicional atómico** (`stock_disponible: {$gte: n}` + `$inc`) sin lectura previa: exactamente cómo se usa la atomicidad de documento de MongoDB. Punto CP/AP separado por flujo y bien explicado |
| SAGA / compensaciones | 10/10 — Orquestada, con paso pivote (T4), LIFO, compensación registrada **antes** de ejecutar el paso (cubre el caso timeout "no sé si se aplicó"), manejo de la carrera `EN_PROCESO` ↔ `liberación pendiente` con `findAndModify` |
| Idempotencia | 10/10 — Triple nivel: `SET NX` en Redis + índice único en Mongo + operaciones idempotentes por `pedido_id`; si Redis cae, Mongo garantiza. El mejor manejo de idempotencia de las entregas |
| Chain of Responsibility | 10/10 — Manejadores sin estado, contexto por solicitud, orden explícito en un único lugar, separación clara validaciones (sin efectos) vs pasos SAGA (compensables) |
| Privacidad de datos | 10/10 — **Implementada** (no solo diseño): AES-256-GCM con IV aleatorio por registro, HMAC-SHA256 con clave, enmascarado en API y caché, exportación JSON/CSV con advertencia honesta de que es seudonimización, no anonimización |
| Despliegue | 9/10 — Compose sólido y reproducible; se comparte 1 instancia Mongo/Redis entre servicios (declarado como decisión de entorno, en producción serían clústeres propios) |
| Pruebas | 7/10 — Tests unitarios de mecánica SAGA + Postman asertado + script de concurrencia (5 vs 20): buena idea, pocos tests (2 archivos, ~107 líneas) y no hay tests de integración ni medición de rendimiento tipo JMeter |
| Trazabilidad / repositorio | 5/10 — Historial de git casi vacío: 2 commits via "Add files via upload" y "Update README.md". No hay historial de desarrollo incremental, ni commits temáticos, ni registro de uso de IA (los otros grupos lo documentaron) |
| Documentación | 10/10 — README exhaustivo: tablas de endpoints, diagramas mermaid (flujo SAGA con autonumber), bitácora `pasos_saga` real, limitaciones, tabla de escenarios de demo |

---

## Cosas buenas del proyecto

1. **La reserva de stock es el punto técnico más fuerte.** No hay "leer, restar, escribir": un solo `updateFirst` con filtro condicional y `$inc`. El README incluye la explicación exacta de por qué eso elimina la ventana de sobreventa ("el motor serializa las dos operaciones sobre el documento"). Y el script/scripts/prueba-sobreventa.sh verifica con 20 pedidos paralelos que se confirman exactamente 5.
2. **Robustez de la SAGA de nivel profesional:** compensaciones LIFO, registradas antes de ejecutarse (por si el paso tiene timeout dudoso), continuadas aunque una falle (con `ERROR_COMPENSACION` en la bitácora), paso pivote, estado `PENDIENTE_REINTENTO` best-effort para el historial, bitácora `pasos_saga` persistida en el propio pedido.
3. **El estado de la reserva se maneja como máquina de estados con carreras pensadas:** `reservar()` hace `findAndModify` de `EN_PROCESO → RESERVADA` y si while tanto el orquestador pidió liberar, se libera enseguida (`liberacionPendiente`). Es el caso límite que casi nadie piensa.
4. **Doble lectura del stock bien separada:** "el stock que se muestra no es el que decide" — la caché puede estar atrasada (AP) pero la decisión siempre es la operación atómica (CP), y existe `GET /api/inventario/stock/{id}` de lectura fuerte para verificar sin caché.
5. **Degradación elegante de Redis:** cada operación de caché/idempotencia atrapa la falla, loguea y sigue contra MongoDB. Ningún flujo se rompe porque Redis esté abajo.
6. **Privacidad realmente implementada, no prometida:** cifrado documental AES-256-GCM autenticado, seudónimo HMAC (con la observación correcta de que SHA-256 simple sería reversible), enmascarado en API y en la caché (el dato no se descifra para responder), y exportación que se autocritica ("rigurosamente es seudonimizada").
7. **Detalles profesionales:** BigDecimal para dinero (nunca double), agrupación determinística de items repetidos con TreeMap, _id de la reserva = pedido_id como candado natural, TTL explícitos, claves por variable de entorno.

## Oportunidades de mejora

1. **Historial de trabajo en el repositorio:** los 2 commits por "Add files via upload" no dejan rastro del proceso (quién hizo qué, en qué orden, uso de IA). A futuro: commits temáticos por funcionalidad desde la PC con git (como el resto del curso). Es el punto que más influyó en la nota y el más fácil de corregir en la próxima tarea.
2. **Más pruebas automáticas:** la mecánica SAGA tiene un test lindísimo con pasos falsos, pero las estructuras críticas (`InventarioService.reservar/liberar/confirmar`, `ControlIdempotencia`) no tienen tests unitarios. Con Testcontainers quedaría cubierta la SAGA completa contra Mongo real.
3. **Falta una prueba de rendimiento documentada** (tipo JMeter: latencias, throughput, % de 503 bajo contención con reintentos) como la correla en otras entregas; el script de sobreventa cubre concurrencia pero no rendimiento.
4. **Swagger/OpenAPI:** los endpoints están muy bien documentados en el README, pero no hay Swagger UI por servicio (springdoc costaría poco y suma a la demo).
5. **Secretos con valor default en el compose:** `PRIVACIDAD_CLAVE_AES` tiene una clave base64 commiteada como fallback (advertido en el README como "solo desarrollo"). Más riguroso: fallar el arranque si no viene la variable.
6. **Endpoints internos sin restricción de acceso:** `/api/inventario/reservas` y `/api/usuarios/{id}/compras` quedan expuestos al host; en un despliegue real irían solo en la red interna o con token de servicio.

---

## Dos preguntas para el estudiante

1. En `InventarioService.reservar()` primero insertás la `Reserva` (con `_id = pedido_id`) y **después** descontás stock ítem por ítem. Si el segundo `updateFirst` del descuento falla con error de conectividad de MongoDB (RuntimeException, no stock insuficiente), del pedido ya descontaste el primer ítem pero la colección `reservas` quedó en `EN_PROCESO`: ¿qué garantía real queda para ese pedido y por qué el diseño igual funciona cuando se reintenta? ¿Qué pasaría si el descuento del primer ítem se aplicó y el `revertir()` también falla?
2. Usás `SET NX` de Redis para el candado de idempotencia y el índice único de MongoDB como respaldo. En tu código, si Redis no responde, `adquirir()` devuelve `true` "confiando en Mongo". ¿Qué dos pedidos concurrentes con la misma `Idempotency-Key` pueden pasar **ambos** por esa rama y qué entidad (o propiedad) de MongoDB termina evitando el doble cobro? Explicá el rol exacto del índice único y del `PEDIDO_DUPLICADO` del `RegistradorDePedido` en ese camino.

*(Respuestas esperadas en el apéndice.)*

---

## Apéndice — Respuestas esperadas

> Guía de corrección para pautar la defensa oral. No se exige el texto literal: se evalúa que el estudiante demuestre dominio de las ideas.

### A.1 La reserva en dos fases `EN_PROCESO` → `RESERVADA`

**Qué garantía queda:** si el descuento de un ítem falla por error de conectividad, el estado `EN_PROCESO` persistido en la colección `reservas` marca que la operación quedó **indeterminada**: no se sabe cuántos ítems se aplicaron. El diseño funciona porque:

- El orquestador reintenta la operación (timeout → reintento), y el reintento choca con `reservaExistente()` → `RESERVA_EN_PROCESO` (409). O sea: un reintento *no re-descuenta* nada — la reserva `_id = pedido_id` actúa de candado y el estado bloquea el doble efecto. El pedido queda registrado en la bitácora con `ERROR_COMPENSACION` / cancelado, y el stock "atrapado" en ese estado es detectable y recuperable.
- Aceptable para el alcance de la tarea; la mejora esperable sería un proceso periódico que marque reservas `EN_PROCESO` viejas como `RECHAZADA` y revierta ese stock.
- Si `revertir()` también falla, el stock queda por un tiempo sobredescontado. La respuesta correcta es reconocerlo: la reversión interna de `reservar()` es best-effort y no transaccional; la garantía fuerte está en la SAGA y en el estado persistido de la reserva (que queda `RECHAZADA`), y la conciliación debe hacerse a partir de datos, no de memoria. Refinamiento posible: guardar la lista de ítems ya aplicados en el documento `Reserva`, porque hoy `revertir(aplicados)` usa una lista en memoria que se pierde si el proceso muere en ese instante.

### A.2 Respuesta con Redis caído — dos pedidos concurrentes con la misma clave

**Ambos pasan** por la rama "Redis no disponible" de `adquirir()` (devuelve `true` para ambos porque la excepción los empuja a confiar en Mongo) — no hay candado. La barrera que impide el doble efecto es:

1. **El índice único de MongoDB sobre `idempotency_key`** (en la colección `pedidos`): de los dos `insert` del `RegistradorDePedido` (T1), uno termina en `DuplicateKeyException` → `409 PEDIDO_DUPLICADO`. Solo un pedido entra a la SAGA, así que solo se reserva stock y se cobra una vez.
2. Además, aunque sin clave `idempotency_key` no existiera índice, la reserva del catálogo con `_id = pedido_id` impediría reservar dos veces el mismo pedido — pero el cobro depende de que exista un único pedido, y eso es lo que garantiza el índice.

El rol exacto: **Redis acelera y synchronizationiza lo normal**, Mongo **garantiza lo imposible**. `SET NX` desalinea la concurrencia en el caso feliz (el segundo recibe 409 `SOLICITUD_EN_PROCESO` sin insertar nada); el índice único es la última línea de defensa si Redis falla o pierde la clave. Y el `buscarPedidoPrevio → pedidos.findByIdempotencyKey(clave)` cubre la lectura desde Mongo cuando Redis no tiene el valor.
