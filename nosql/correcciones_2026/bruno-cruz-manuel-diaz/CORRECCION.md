# Corrección — Tarea 2 NoSQL 2026

## Datos del grupo

- **Estudiantes:** Bruno Cruz (BrunoCruz11) · Manuel Díaz (Quince-dev)
- **Repositorio:** https://github.com/BrunoCruz11/Tarea2-NOSQL
- **Proyecto:** ShopExpress — 3 microservicios FastAPI, **cada uno con su MongoDB propio corriendo como replica set** (para `majority` y transacciones), Redis como caché aparte por servicio, SAGA orquestada con **eventos append-only en la misma transacción del pedido**, idempotencia con 4 casos de respuesta
- **Commits:** 9 (19/10 – 06/11), contribución visible de ambos autores (Manuel: catálogo y pedidos/saga; Bruno: usuarios, exportación, Postman, README)
- **Tamaño:** 3 servicios completos con tests (pytest unitarios de cadena y saga, ~780 líneas + tests de integración por servicio), colección Postman completa, scripts de concurrencia end-to-end y de idempotencia

**NOTA: 11.5 / 12**

---

## Resumen de la entrega

| Servicio | Puerto | Base | Caché |
|---|---|---|---|
| Usuarios | 8001 | `mongo-usuarios` (rs0) | `redis-usuarios` (TTL 60 s) |
| Catálogo e Inventario | 8002 | `mongo-catalogo` (rs0) | `redis-catalogo` (TTL 30 s) |
| Pedidos y Pagos | 8003 | `mongo-pedidos` (rs0) | — (lecturas `majority`) |

Compose destacable: los tres Mongo son replica sets **auto-inicializados por el propio healthcheck** (si `rs.status()` falla, `rs.initiate` con el hostname del contenedor; "healthy" recién cuando es PRIMARY), Redis sin persistencia y con LRU, y healthchecks reales de los servicios. Pedidos escribe/lee con `writeConcern` y `readConcern` `majority` — y lo justifican: "sin caché: el estado de un pedido se lee siempre actualizado".

## Criterios evaluados

| Criterio | Evaluación |
|---|---|
| Justificación NoSQL / CAP por operación | 10/10 — Tabla operada-por-operación (lecturas AP con TTL y degradación; escrituras CP con majority sin caché; stock CP con update condicional; unicidad CP con índice único), y argumento explícito de por qué cada Mongo corre como replica set |
| Anti-sobreventa | 10/10 — Update condicional atómico (`$gte` + `$inc` en la misma operación), con el argumento **textual correcto**: "no se lee para comparar y después escribir, porque entre esos dos pasos otro pedido podría llevarse la misma unidad". Y la decisión diferencial: reserva **por pedido** (`_id = pedido_id`, "todos o ninguno": si un producto no tiene stock, catálogo devuelve exactamente los que ya descontó), repetible por `pedido_id` sin descontar ni devolver de más |
| Idempotencia | 10/10 — `Idempotency-Key` obligatoria con **4 casos de respuesta** bien definidos (400 falta / 200 mismo pedido / 409 en curso / 422 clave con otro contenido), garantizada por índice único; colección Postman la prueba entera (repetido, otro contenido, sin header) |
| SAGA / compensaciones | 9/10 — 4 pasos con compensaciones de los pasos completados en orden inverso, historial de la saga en el pedido, códigos HTTP por paso que falló (409/402/503). **Sin recuperación al arrancar** (un crash a mitad deja el pedido PENDIENTE/PROCESANDO y reservas sin liberar — no lo declaran en limitaciones) |
| Chain of Responsibility | 10/10 — 6 manejadores con la decisión de diseño más madura del curso: **el pago no es un manejador** ("la letra menciona ProcesadorDePago, pero necesita compensación: la cadena solo valida y calcula, sin cambiar nada en otros servicios; los cambios que hay que deshacer los hace la SAGA") — separación CoR/SAGA con criterio, no por cumplir la lista |
| Event Sourcing | 10/10 — **Implementado en versión liviana:** cada paso y compensación es un evento append-only en la colección `eventos`, con índice único `(pedido_id, secuencia)`, y **pedido + evento se escriben en la misma transacción** (`with_transaction` reintenta ante choques transitorios) — los eventos nunca quedan desfasados del estado. `GET /api/pedidos/{id}/eventos` permite reconstruir el pedido |
| Modelado de datos | 9/10 — Embebido/referencia/snapshot bien resuelto; historial como lista de `pedido_id` con `$addToSet`. Precio y total calculados con `Decimal` y `ROUND_HALF_UP` (con un test que demuestra el error de float: `0.1*3 + 0.2*3 = 0.9000000000000001`), aunque **se persisten como `float`** en Mongo |
| Caché | 9/10 — Cache-aside con TTL por servicio (60 s / 30 s), `X-Cache: HIT|MISS`, invalidación en cada escritura, degradación a Mongo si Redis cae. Sin medición de latencia (otros la midieron) |
| Privacidad | 9/10 — Export con HMAC-SHA256 con clave (`CLAVE_SEUDONIMIZACION`), iniciales de nombre/apellido, ciudad y CP, solo cantidad de pedidos; y el argumento correcto del espacio de 10⁸ del documento. Clave con default en el compose (advertido) |
| Pruebas | 9/10 — pytest unitarios de cadena y saga (~780 líneas, con servicios HTTP falsos inyectables que se "caen" a voluntad), tests de integración por servicio, script end-to-end de concurrencia (N clientes × stock limitado: exactamente `stock` confirmados, stock 0, historial consistente) y script de idempotencia simultánea. Falta verlos en CI o con salida versionada |
| Trazabilidad / proceso | 9/10 — Commits temáticos de ambos autores, Postman que encadena ids, README disciplinado "solo lo que pide la letra, en el orden de la guía de entrega", registro de IA. 9 commits en 3 semanas |

---

## Cosas buenas del proyecto

1. **Event Sourcing liviano bien hecho.** Los eventos de la saga son append-only con secuencia única por pedido y — el detalle clave — se escriben **en la misma transacción que el cambio de estado del pedido** (`with_transaction`): el registro nunca queda desfasado del estado. Ningún otro grupo logró esa coherencia entre el event log y el estado.
2. **La reserva "todos o ninguno" por pedido.** Catálogo guarda una reserva por `pedido_id` con los productos ya descontados; si el segundo ítem no tiene stock, devuelve **exactamente los que descontó** para que el orquestador los compense — y liberar/reservar repetidos no descontan ni devuelven de más. La corrección está en el receptor, no en el orquestador.
3. **La decisión de no usar transacción para el stock, con argumento.** "Con muchas compras simultáneas del mismo producto, las transacciones chocan entre sí y hay que reintentarlas; la actualización condicional resuelve la carrera en una sola operación." Es exactamente el trade-off correcto para un contador contencioso (y lo usan al revés para pedido+evento, donde la atomicidad del par sí importa).
4. **La separación CoR/SAGA más argumentada del curso:** el pago no es un manejador aunque la letra lo pida como ejemplo — porque necesita compensación, y la cadena "solo valida y calcula, sin cambiar nada en otros servicios". Los otros grupos dicen lo mismo con palabras; este lo aplica en la estructura.
5. **Replica sets auto-inicializados y `majority` con significado:** tres Mongo en replica set (el healthcheck hace `rs.initiate` si falta), `w=majority&readConcernLevel=majority` en pedidos — la mayoría de los grupos configura `majority` sobre un standalone donde no aporta nada; aquí sí.
6. **Tests con ingeniería real:** pytest unitarios con servicios falsos inyectables que se caen a voluntad (`servicios.caidos["liberar_stock"] = float("inf")`) — permiten probar la compensación sin levantar nada — más script end-to-end de concurrencia e idempotencia simultánea.
7. **Pago con rechazo demostrable** (`TARJETA_RECHAZADA`) y **tope de monto** (`LIMITE_PAGO=5000`) que dispara el reembolso — los dos caminos de la SAGA se pueden mostrar en la demo sin tocar código.

## Oportunidades de mejora

1. **Recuperación de SAGA interrumpida:** no hay job de recuperación ni reconciliación al arrancar; un crash a mitad deja el pedido `PENDIENTE`/`PROCESANDO` y reservas sin liberar. Con el event log que ya tienen, el mecanismo sería barato: un job que lea eventos sin paso final y complete o compense.
2. **Dinero persistido como `float`:** el cálculo es correcto (Decimal + `ROUND_HALF_UP`), pero en Mongo llega como `float` (`precio_unitario`, `total`). Persistir `Decimal128` (como Nicolás y Germán) cerraría el círculo; su propio test demuestra por qué el float es traicionero.
3. **El historial del usuario depende de la llamada de la SAGA:** si `CONFIRMAR_PEDIDO` falla por caída de Usuarios, la compensación reembolsa y cancela — es una decisión defendible, pero es la única parte de la venta que se cancela por una falla ajena al stock y al pago; un reintento async (como el historial best-effort de otros grupos) reduciría ese acoplamiento.
4. **Sin medición de caché/rendimiento** documentada (sí tienen el cache-aside probado funcionalmente con `X-Cache`).
5. Detalles menores: `CLAVE_SEUDONIMIZACION` con valor default en el compose (advertido como demo); el Redis sin autenticación (aunque no publica puertos).

---

## Dos preguntas macro para cada integrante

> En la defensa ambos deberían poder responder todo; estas se orientan por el tramo que cada uno desarrolló (Manuel: catálogo/reserva y pedidos/SAGA; Bruno: usuarios, idempotencia y exportación).

### Para Manuel Díaz

1. **Cuándo NO usar transacciones.** Descartaron la transacción multi-documento para la reserva de stock con el argumento de la contención ("las transacciones chocan entre sí y hay que reintentarlas"), pero **sí** la usan para escribir pedido + evento juntos. Explicá a nivel de diseño por qué la misma tecnología (transacciones Mongo + replica set) es la decisión **equivocada** en un caso y la **correcta** en el otro: qué propiedad del negocio protege cada uso, y cuál sería el umbral de carga (o de particionamiento de datos) a partir del cual la reserva también tendría que renunciar a lo que hoy le da atomicidad — y qué quedaria garantizando el "todos o ninguno" en ese mundo.
2. **El event log como fuente de verdad futura.** Guardan pedido + eventos en la misma transacción para que nunca queden desfasados, y exponen `GET /eventos`. Hoy el pedido sigue siendo la fuente de verdad y los eventos el registro. Si mañana quisieran invertirlo (Event Sourcing completo: el estado se **calcula** de los eventos), ¿qué tendría que cambiar exactamente en su modelo (snapshots, versiones, proyecciones), qué se gana (auditoría, reconstrucción a cualquier momento del pasado, vistas nuevas sin migrar datos), y qué se arriesga (consistencia eventual en lecturas, crecimiento del log)? ¿Es una evolución que le conviene a *pedidos* o solo a *analítica*?

### Para Bruno Cruz

1. **Idempotencia: qué garantiza el índice y qué garantiza el protocolo.** Su `ValidadorDeIdempotencia` maneja cuatro casos (falta clave, repetido, en curso, clave con otro contenido). El índice único de Mongo hace imposible insertar dos veces, pero hay una ventana de raza que el índice solo resuelve a nivel de almacenamiento: el primer pedido está en curso cuando llega el segundo. Explicá qué diferencia hay entre lo que protege el índice (no duplicar) y lo que protege la respuesta 409 (no cobrar dos veces ni dejar dos SAGAs corriendo), y qué pasaría sin el 409 — con dos clientes que reintentan con la misma clave mientras la primera compra sigue en curso. ¿Por qué la clave con "otro contenido" se rechaza con 422 en vez de devolver el pedido original, y qué comportamiento de cliente asume esa decisión?
2. **Seudonimización: qué pide realmente la exportación.** Su export combina técnicas: documento y email con HMAC con clave, iniciales de nombre, ciudad/CP, cantidad de pedidos. Analíticamente, ¿qué puede hacer un tercero con ese dataset y qué no? ¿Cuándo ese conjunto de "iniciales + ciudad + cantidad de pedidos" pasa de seudonimizado a **re-identificable** (k-anonimato no aplicado — ¿con qué tamaño de dataset empieza a importar?), y qué decisión tomarían si el negocio pidiera "seguir a la misma persona entre exportaciones" (¿HMAC estable o pseudónimo por corrida?) — conectando con la diferencia entre anonimizado y seudonimizado que su propio README argumenta bien.

*(Respuestas esperadas en el apéndice.)*

---

## Apéndice — Respuestas esperadas

### A.1 Manuel — Transacción sí acá, no allá

- **En la reserva, la propiedad a proteger es el *invariante de venta*** (`stock >= 0` por producto) bajo **contención del mismo documento**: muchas compras concurrentes golpean la misma fila. Las transacciones no mejoran eso — peor: serializan el choque (una aborta, reintentar) en el caso más frecuente. El update condicional resuelve la carrera **dentro de una sola operación** en el motor: no hay ventana ni reintento, la segunda compra solo ve el filtro no coincidente. Es el patrón correcto cuando el invariante vive en un documento.
- **En pedido+evento, la propiedad a proteger es la *coherencia entre dos documentos*** que por separado no significan nada (un evento sin su estado, o un estado sin su rastro, dejan un pedido no auditable). Ahí no hay contención del mismo documento (cada pedido es su `_id`), la frecuencia es baja y el costo de la transacción es marginal — y el beneficio (el event log nunca miente) es alto. Es el patrón correcto cuando el invariante **cruza** documentos y la contención es baja.
- **El umbral:** cuando el particionamiento (sharding por `_id` de producto) haga que la transacción cruce shards (donde son más caras y con más aborts), o cuando el volumen de colisiones haga que los reintentos dominen la latencia, la reserva tendría que renunciar a la transacción. En ese mundo el "todos o ninguno" lo seguiría garantizando **la reserva por pedido**: insertar primero la reserva `_id = pedido_id` (candado único), descontar por producto con update condicional, y si alguno falla, compensar los aplicados; el reintento con el mismo `pedido_id` choca con la reserva existente y no re-descuenta — la idempotencia por clave es lo que reemplaza a la transacción como garantía del todo-o-nada.

### A.2 Manuel — Invertir la fuente de verdad

- **Qué cambiaría:** los eventos ya tienen lo esencial (secuencia única por pedido, `cambios` aplicables en orden). Para invertir la fuente hacen falta: (a) **versiones/nonce** para detectar escrituras concurrentes sobre el stream (hoy la transacción pedido+evento lo suple); (b) **snapshots** periódicos para no reproducir todo el stream en cada lectura; (c) **proyecciones** para las lecturas de negocio (listar pedidos de un usuario, ventas por evento), que hoy son queries directas sobre el estado; (d) consumidores idempotentes para alimentar esas vistas.
- **Qué se gana:** auditoría total (ya la tienen en partes), reconstrucción del estado a cualquier momento del pasado, y vistas nuevas sin migrar datos (reprocesar eventos viejos).
- **Qué se arriesga:** las lecturas del estado pasan a ser eventuales (la proyección puede ir atrasada unos instantes), el log crece con cada transición (hoy una compra genera ~5-7 eventos), y la complejidad operativa sube (snapshots, retención, idempotencia de consumidores).
- **Veredicto esperable:** para *pedidos* como modelo operativo, la inversión completa no conviene (el estado actual es lo que el cliente consulta; la eventualidad en la lectura de "tu pedido" es difícil de aceptar). Para **analítica** sí: ventas por evento, tasa de compensaciones, cohortes — ahí las vistas derivadas de eventos (CQRS completo) son el paso natural, y su event log ya es el insumo.

### A.3 Bruno — Índice único vs 409: qué protege cada uno

- **El índice único protege el *almacenamiento***: es imposible que existan dos pedidos con la misma clave. Pero no protege el **comportamiento**: si no existiera el 409, el segundo request que llega mientras el primero está en curso fallaría con el `DuplicateKeyException` del insert (que hoy se traduce en "en curso"), y lo importante es **no dejar que ese segundo cliente empiece una segunda SAGA**: sin el 409 temprano (en la cadena, antes de tocar catálogo y pasarela), dos orquestaciones concurrentes correrían sobre el mismo pedido, ambos reservarían stock (el catálogo es idempotente por pedido, así que no doble-descuenta, pero ambos cobrarían con la pasarela y ambos escribirían el historial) — el cobro doble es lo que el índice **no** puede impedir, porque el cobro no es un insert: es una llamada con efectos ajenos a Mongo. La respuesta 409 temprana es la que garantiza "una sola SAGA por clave".
- **La clave con otro contenido → 422:** devolver el pedido original sería **más** peligroso que crear otro: el cliente "compró" con una clave ajena y recibiría un pedido que no es el suyo (posiblemente de otro usuario), con su dinero cobrado — el 422 obliga al cliente a generar una clave nueva, convirtiendo el error en un accidente de programación visible. La decisión asume un cliente **correcto** que genera una clave por compra (doble clic / reintento = mismo contenido); un cliente que recicla claves es un bug que el sistema prefiere rechazar a malinterpretar.
- **La ventana restante honesta:** entre el chequeo de la cadena ("¿hay pedido con esta clave?") y el insert puede colarse otro insert — pero el índice cierra esa ventana a nivel de motor, y el código traduce el `DuplicateKeyError` a los mismos 4 casos. Índice + chequeo temprano son redundancia deseable: el índice garantiza, el chequeo da el mensaje correcto sin excepción.

### A.4 Bruno — De seudonimizado a re-identificable

- **Qué puede hacer un tercero:** cruzar exportaciones (mismo HMAC = misma persona, sin saber quién es), contar cuántos compró cada pseudónimo, perfiles de comportamiento por ciudad/CP. **No puede** nombrar a nadie: sin la clave no hay reversión ni verificación de un valor concreto (por eso HMAC y no SHA-256 simple: 10⁸ documentos son brute-force-ables, su propio README lo argumenta).
- **Cuándo pasa a re-identificable:** cuando el resto de cuasi-identificadores estrecha el conjunto: `iniciales + ciudad + CP + cantidad de pedidos` en un dataset chico (un barrio con pocas personas y un comprador con "J.P." y 12 pedidos) puede igualar a una persona con datos externos (lista de clientes, redes sociales). El umbral de k-anonimato es tamaño-dependiente: en un dataset de miles por CP, iniciales no identifican; en uno de decenas, sí. Por eso la decisión correcta no es técnica sino de **tamaño de dataset y de audiencia** del export.
- **"Seguir a la misma persona entre exportaciones":** eso es exactamente lo que su HMAC estable ya da (mismo dato → mismo pseudónimo → cruzar corridas). La decisión de negocio es invertir la semántica: con clave estable el export **pasa a ser dato personal seudonimizado** (Ley 18.331: obligaciones mantenidas, acceso restringido, log de accesos); con pseudónimo efímero por corrida, el dataset es más anónimo pero pierde el seguimiento longitudinal. La respuesta fina: dos exportes distintos para dos usos distintos — anónimo (efímero, k-anonimato sobre ciudad/CP) para análisis compartible, y seudonimizado con clave custodiada para el análisis interno que necesita cohortes.
