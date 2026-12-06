# Corrección — Tarea 2 NoSQL 2026

## Datos del estudiante

- **Estudiante:** Matías Noya
- **Repositorio:** https://github.com/matiasnoya/shexpress
- **Proyecto:** ShopExpress — 3 microservicios Spring Boot 4.1 / Java 21, **MongoDB 8 como replica set de 3 nodos reales** (con prioridades de elección), Redis 7 para caché e idempotencia, SAGA orquestada con **convergencia garantizada** (reintentador de compensaciones), Chain of Responsibility
- **Commits:** 12 (06–11/11), un solo autor, granulares y descriptivos (andamiaje → día 2 → día 3 → pruebas → docs → presentación)
- **Tamaño:** 3 servicios completos, Postman con 36 requests y 87 aserciones, 3 scripts de prueba (SAGA, concurrencia, fallas de red), registro de decisiones, presentación HTML animada

**NOTA: 12 / 12**

---

## Resumen de la entrega

| Servicio | Puerto | Base | Redis |
|---|---|---|---|
| `usuarios-service` | 8081 | MongoDB `usuarios_db` | db0: caché `usuario:{id}` |
| `catalogo-service` | 8082 | MongoDB `catalogo_db` | db1: caché `producto:{id}` |
| `pedidos-service` | 8083 | MongoDB `pedidos_db` | db2: idempotencia `idem:{key}` |

La infraestructura de despliegue más completa de las entregas: **replica set de 3 nodos reales** (`mongo1` prioridad 2, `mongo2/3` prioridad 1, inicializado de forma idempotente por el healthcheck que queda `healthy` recién cuando hay primario), los tres servicios conectados a `mongo1,mongo2,mongo3/?replicaSet=rs0`, Dockerfiles multi-stage, `/actuator/health` con liveness/readiness probes listas para Kubernetes.

## Criterios evaluados

| Criterio | Evaluación |
|---|---|
| Justificación NoSQL / CAP | 10/10 — La implementación de CAP más limpia del curso: **dos `MongoTemplate` en la misma aplicación** ([`MongoConfig`](usuarios-service/src/main/java/com/shopexpress/usuarios/config/MongoConfig.java)): uno CP (escrituras `majority`, lectura en `primary`) y otro AP (`secondaryPreferred` para lecturas), más el `MongoTransactionManager` con concerns `majority` — cada operación elige su cara. Y la nota de que un `GET` puede estar atrasado porque "la decisión de venta nunca usa ese dato" |
| Anti-sobreventa | 10/10 — `findOneAndUpdate` condicional dentro de **transacción multi-documento** para el pedido completo, con reintento ante `WriteConflict` (`TransientTransactionError`) con backoff aleatorio. Verificado con datos: 20 reservas concurrentes con stock 1 → 1 éxito; 60 con stock 5 → 5 éxitos; stock final 0 |
| Idempotencia | 10/10 — Triple nivel: `SET idem:{key} NX EX 86400` en Redis (barrera rápida), índice único en Mongo (barrera definitiva si Redis cae), y reserva con `_id = pedido_id` (un pedido no reserva dos veces). Repetido devuelve 200 + `Idempotent-Replay: true` |
| SAGA / compensaciones | 10/10 — La mejor gestión de "resultado desconocido" del curso: **la compensación se registra antes de invocar el paso**; solo se descarta ante rechazo seguro (`409` sin stock, `404`, fallo de **conexión** — la petición nunca llegó), y con timeout de lectura se compensa por las dudas. Estados de saga con semántica precisa: `EN_CURSO → COMPLETADA / ABORTADA (sin efectos) / COMPENSADA / COMPENSACION_FALLIDA` |
| Convergencia / recuperación | 10/10 — `ReintentadorCompensaciones`: job cada 30 s que reintenta las compensaciones pendientes (persistidas en `compensaciones_pendientes`) hasta que el pedido queda `COMPENSADA`. Es la única entrega que garantiza **convergencia automática** en vez de dejar el caso al esfuerzo manual. Y lo prueba: `prueba-fallas-red.sh` congela el catálogo y verifica el reintento |
| Chain of Responsibility | 10/10 — 7 manejadores con la pila de compensaciones en el `ContextoPedido` (`apilarCompensacion`), método plantilla en la base, cadena armada en un único lugar; "la cadena define qué y en qué orden; el orquestador gestiona estado, log y compensaciones" |
| Modelado de datos | 10/10 — Embebido/referencia/snapshot por fila con motivo; historial como referencia con `pedido_id + total + fecha` (crece con el tiempo y el detalle vive en otro servicio); diagrama de clases del modelo incluido en el README; convención `snake_case` en API y Mongo |
| Dinero | 10/10 — `Decimal128` en montos, con el porqué escrito |
| Caché | 9/10 — Cache-aside con TTL por servicio y **fail-soft** si Redis no responde; `secondaryPreferred` en los cache-miss reparte la carga en los secundarios. Sin medición de latencia documentada |
| Privacidad | 9/10 — Export con HMAC-SHA256 con sal (`EXPORT_SALT`), enmascarado, iniciales, generalización y agregación; mejora propuesta correcta (CSFLE / gestor de secretos). Sal con valor default en el compose |
| Pruebas | 9/10 — Scripts de bash que prueban **los escenarios de falla más duros** (catálogo detenido y **congelado** con su calentamiento previo de conexión, reintento de compensaciones), Postman con 87 aserciones, concurrencia verificada. Solo 3 archivos de test JUnit (contextos) — la cobertura vive en scripts, no en CI |
| Trazabilidad / proceso | 10/10 — `docs/decisiones.md` (registro de decisiones previas a implementar), commits temáticos por día-fase, README con índice y estado del arte de cada decisión, presentación HTML propia con animaciones para la defensa, y sección de limitaciones de alto nivel (single orchestrator con la solución ya propuesta: `findAndModify` como lock optimista) |

---

## Cosas buenas del proyecto

1. **El replica set de 3 nodos reales con prioridades.** Único grupo con un clúster Mongo de verdad en Docker: `mongo1` prioridad 2 (primario por diseño), healthcheck que inicializa el replica set idempotentemente y no queda `healthy` hasta que hay primario, y los servicios conectados a la lista completa de nodos. Eso convierte las promesas de otros grupos (`majority`, transacciones, `secondaryPreferred`) en algo **real**: los secundarios existen y las lecturas AP se reparten entre ellos.
2. **La semántica de "resultado desconocido" es la más rigurosa del curso.** Registrar la compensación **antes** de invocar el paso es la decisión correcta ante un timeout (no se sabe si el otro servicio la aplicó), y la clasificación de qué se puede descartar con seguridad (409/404/fallo de conexión = la petición nunca llegó) frente a lo que no (timeout de lectura) es exactamente el razonamiento que en producción separa los sistemas que convergen de los que acumulan stock retenido.
3. **Convergencia automática garantizada.** Con `COMPENSACION_FALLIDA`, las compensaciones pendientes quedan persistidas en el pedido y un job las reintenta cada 30 s hasta `COMPENSADA` — todas idempotentes, así que reintentar es seguro. No depende de intervención humana ni se pierde en un log; y el script `prueba-fallas-red.sh` lo demuestra congelando el catálogo.
4. **Los dos `MongoTemplate` (CP/AP) como expresión directa de la letra.** Cada servicio tiene la configuración de consistencia por operación en el tipo, no en comentarios: escrituras `majority` desde el primario, lecturas con `secondaryPreferred` que reparten carga en los secundarios y siguen si cae el primario, transacciones con concerns `majority`.
5. **El pago simulado con los tres caminos de falla** (`TARJETA_RECHAZADA`, `TARJETA_TIMEOUT`, límite de crédito > 10.000) más `X-Simular-Fallo: HISTORIAL` para mostrar la compensación en cascada del último paso.
6. **Errores RFC 9457 (ProblemDetail), probes de liveness/readiness listos para k8s, decisiones registradas antes de implementar** (`docs/decisiones.md`) — detalles de ingeniería de producto, no solo de tarea.
7. **Trazabilidad de la SAGA en el propio documento** (`pedido.saga.pasos` con orden, tipo ACCION/COMPENSACION, resultado y detalle) persistida con `majority` — consultable vía `GET /api/pedidos/{id}`.

## Oportunidades de mejora

1. **Tests JUnit casi ausentes (3 archivos de contexto):** toda la mecánica fina (Reintentador, semántica de timeout, backoff de transacciones) está probada por scripts y Postman, que no corren en CI. Con Testcontainers (el replica set de 3 ya está montado en compose) los tests unitarios del orquestador serían el cierre natural.
2. **Redis sin contraseña y sin TTL/candado en el reintentador:** el job asume una sola instancia del orquestador (declarado, con la solución propuesta: `findAndModify` como lock optimista antes de reintentar). Con dos instancias hoy, dos jobs reintentarían el mismo pedido (idempotencia lo salva, pero duplica trabajo y logs).
3. **Reintento con la misma clave y body distinto** devuelve el pedido original sin validar el contenido (declarado en limitaciones) — el hash del body (como el `RequestHash` de otros grupos) cerraría ese caso.
4. **Sin medición de caché/rendimiento** (con el replica set de 3 nodos, medir `secondaryPreferred` vs primario habría sido la demo perfecta del lado AP).
5. Detalles: `EXPORT_SALT` con default en compose; la comunicación sigue síncrona (declarado, con la evolución Outbox/broker propuesta).

---

## Dos preguntas macro para el estudiante

1. **El costo real del lado AP que elegiste.** Tu diseño reparte las lecturas en `secondaryPreferred` sobre un replica set de 3 nodos, y el negocio acepta "algunos segundos de atraso". Pensá el escenario de operación completo: qué pasa con los datos que muestra la UI **justo después** de que el usuario escribió algo (se crea un usuario y el `GET` inmediato va a un secundario), cómo se comporta el sistema durante una **elección de primario** (el `mongo1` cae: qué sigue respondiendo, qué no, cuánto tarda la elección y qué experimento haría para medirlo con tu compose), y cuándo ese atraso deja de ser aceptable y convendría reasignar una operación al lado CP. Conectalo con tu propia regla ("la decisión de venta nunca usa ese dato"): ¿hay lecturas que hoy son AP y en un sistema real deberían ser CP?
2. **El reintentador como contrato de convergencia.** Tu SAGA garantiza convergencia: si una compensación falla, el job la reintenta hasta `COMPENSADA`. Analíticamente: qué invariante hace que el reintento sea **seguro** (idempotencia de las compensaciones — argumentá por qué liberar una reserva inexistente, reembolsar un pago ya reembolsado y quitar una compra del historial que no está son no-ops seguros), qué pasa si el job muere a mitad de una pasada (¿queda todo reintenteable al vuelo de nuevo?), y qué cambiaría si una compensación **no** pudiera ser idempotente (p. ej. un reembolso real que cobra comisión por corrida) — ¿cómo rediseñarías la cola de pendientes para ese caso (transacción de salida, marker de "reembolso en curso", dedupe por transacción)? Es la pregunta que separa una cola de reintentos de un sistema de compensaciones que converge.

*(Respuestas esperadas en el apéndice.)*

---

## Apéndice — Respuestas esperadas

### A.1 El costo del lado AP y la elección de primario

- **Leer-justo-después-de-escribir:** con `secondaryPreferred`, un `GET` inmediato tras un `POST` puede ir a un secundario que aún no replicó la escritura → el usuario crea su perfil y no lo ve (o ve la versión vieja). Es el clásico *read-your-own-writes* roto. Las mitigaciones esperables: (a) que las rutas de post-escritura lean del primario (la UI puede pedir el dato al recurso que acaba de crear); (b) la caché: como cada escritura invalida la clave Redis, la primera lectura tras escribir es MISS y cae a Mongo — pero con `secondaryPreferred` sigue pudiendo tocar un secundario atrasado, así que la invalidación de caché no resuelve sola el problema; (c) session/causal consistency de Mongo (read concern `snapshot` + sesión causal) para el flujo del mismo usuario. La respuesta madura reconoce que es la limitación de su diseño y enumera al menos una de estas mitigaciones.
- **Elección de primario:** si `mongo1` (prioridad 2) cae, los secundarios celebran una elección (~10 s por defecto con el `electionTimeoutMillis`). Durante la ventana: las escrituras (CP, primario) fallan → los pedidos quedan `RECHAZADO`/`COMPENSACION_FALLIDA` y el reintentador los recupera al volver; las **lecturas AP siguen respondiendo** de los secundarios (distinguible por el `X-Cache` y por `secondaryPreferred`), que es exactamente la propiedad AP que el diseño promete. Después de la elección, `mongo2` o `mongo3` asumen primario (prioridad 1) hasta que `mongo1` vuelva. El experimento esperable: `docker compose stop mongo1` + loop de health/lecturas/escrituras con timestamps, medir la ventana de error de escritura y confirmar que las lecturas no se cortan; y luego `start` y ver la devolución del primario. Es un experimento barato con su propio compose y es la demo que dejaría claro el valor real del 3-nodos.
- **Cuándo reasignar al lado CP:** cuando la lectura alimenta una **decisión o una expectativa del usuario** ("ver lo que acabo de crear", "ver el stock antes de intentar comprar de nuevo tras un 409"). Su regla ya lo dice: mostrar es AP, decidir es CP — la extension esperable es que la UI post-escritura y los flujos de reintento del cliente lean CP.

### A.2 La cola de compensaciones como sistema que converge

- **El invariante que hace seguro el reintento:** **idempotencia por clave natural del efecto**. Liberar la reserva `_id = pedido_id` de un pedido que ya no tiene reserva → no-op (y si nunca se creó, tampoco). Reembolsar un pago ya `REEMBOLSADO` → no-op (la transición de estado en el propio pedido es la guardia). Quitar del historial una compra que no está → `$pull`/DELETE que no matchea. El patrón general: **la clave de idempotencia de la compensación es la misma que la del paso** (`pedido_id`, `transaccion_id`), así que el reintento no puede crear un efecto nuevo — solo completar el que faltaba o confirmar que ya ocurrió.
- **Si el job muere a mitad de una pasada:** queda reintenteable al vuelo siguiente: las compensaciones pendientes están **persistidas en el documento del pedido** (`compensaciones_pendientes`), no en memoria del job. Cada pasada relee los `COMPENSACION_FALLIDA`, ejecuta lo pendiente y despeja lo logrado — un crash del job solo retrasa la convergencia un ciclo. Esa es la diferencia entre una cola en memoria y una cola en el estado de la entidad: la suya es la segunda.
- **Si una compensación no fuera idempotente** (reembolso real con comisión por corrida): el reintento ciego cobraría comisiones duplicadas. Las alternativas esperables: (a) **marker de "reembolso en curso"** persistido antes de invocar (el mismo truco que ya usan para el resultado desconocido: si el marker existe, no se vuelve a invocar; se consulta a la pasarela el estado de ese `refund_id` determinista en vez de reenviar); (b) `refund_id` derivado de `transaccion_id` — el reembolso con la misma clave es aceptado/reconocido una sola vez por la pasarela (idempotencia empujada al receptor, la respuesta correcta cuando el receptor puede sostenerla); (c) transacción de salida: registrar la intención + llamar + confirmar el resultado, con un job que **concilie** los markers huérfanos consultando a la pasarela en vez de reintentarla. La conclusión fina: cuando el receptor no puede ser idempotente, la idempotencia se transporta a un identificador del lado emisor y el reintento pasa de "repetir la llamada" a "consultar el resultado de la llamada".
