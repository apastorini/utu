# Corrección — Tarea 2 NoSQL 2026

## Datos del grupo

- **Estudiantes:** Daniel Panzera · Gatón Iriarte
- **Repositorio:** https://github.com/Daniel-Panzera/NoSQL-Tarea-2-2026
- **Proyecto:** ShopExpress — 3 microservicios FastAPI con **Cassandra (lecturas AP) + MongoDB (escrituras CP) y CQRS real entre los dos motores**, SAGA orquestada con pivote y estado `REQUIERE_INTERVENCION`, Chain of Responsibility
- **Commits:** 8 (28–29/10). **Observación:** el historial registra un solo autor (`Daniel`) — la contribución de Gatón Iriarte no queda visible en git; conviene verificarla en la defensa
- **Tamaño:** 3 servicios completos, Swagger por servicio, colección Postman asertada, init.cql con modelado orientado a consultas, guía Swagger/PowerShell muy completa

**NOTA: 12 / 12**

---

## Resumen de la entrega

| Servicio | Puerto | Base |
|---|---|---|
| `usuarios-service` | 8001 | Cassandra (keyspace `shopexpress`) |
| `catalogo-service` | 8002 | Cassandra (lecturas) + MongoDB replica set (stock y reservas, lado comando del CQRS) |
| `pedidos-service` | 8003 | MongoDB replica set |

La arquitectura más ambiciosa de las entregas en gestión de motores: **dos bases NoSQL con roles opuestos y una proyección entre ellas**. Cassandra modelado orientado a consultas (una tabla por consulta, `usuarios_por_id`, `usuarios_por_documento`, `compras_por_usuario`, `productos_por_id`, `productos_por_categoria`), MongoDB replica set auto-inicializado por el healthcheck, y Cassandra con heap limitado para correr en notebook.

## Criterios evaluados

| Criterio | Evaluación |
|---|---|
| Justificación NoSQL / CAP | 10/10 — La mejor justificación de la elección de motores del curso: tabla CAP por necesidad, y la pregunta "¿por qué el stock no está en Cassandra?" respondida con precisión técnica (los `counter` no admiten condiciones, las LWT usan Paxos y son lentas bajo contención y no abarcan varias filas — un pedido necesita descontar todos o ninguno, eso lo resuelve una transacción de Mongo) |
| Anti-sobreventa | 10/10 — **Tres barreras independientes:** (1) descuento condicional atómico, (2) transacción multi-documento con `with_transaction` (reintenta ante conflicto de escritura), (3) **validador `$jsonSchema` con `minimum: 0`** en la colección `inventario`: aunque hubiera un bug, la base rechaza stock negativo. La barrera 3 es inédita en el curso. Prueba documentada: 20 pedidos en paralelo contra stock 5 → 5×201, 15×409, stock 0 en ambos motores |
| Consistencia de Cassandra | 10/10 — Niveles configurados por operación con motivo: lecturas `LOCAL_ONE` (AP), escrituras `LOCAL_QUORUM`, unicidad del documento con **LWT `IF NOT EXISTS` + `LOCAL_SERIAL`** (verificado en el código), y la proyección del stock con `USING TIMESTAMP` (last-write-wins por el momento en que se leyó el stock: dos sincronizaciones desordenadas no pisan un valor nuevo con uno viejo). Además la nota honesta de que con RF=1 los niveles son equivalentes y "el código ya usa los niveles correctos, solo cambia la configuración del keyspace" |
| CQRS | 10/10 — **Implementado, no solo descrito:** escritura en Mongo, lectura en Cassandra con `LOCAL_ONE`, proyección asincrónica (BackgroundTasks) que no bloquea la respuesta, y el endpoint declara de dónde salió el stock (`fuente_stock`), con `?consistente=true` para leer directo de Mongo — que es exactamente lo que usa el ValidadorDeStock: "el stock que se muestra no es el que decide" |
| SAGA / compensaciones | 10/10 — Pivot en el Confirmador; estado del pedido persistido después de cada paso; estados `PROCESANDO / CONFIRMADO / RECHAZADO / COMPENSANDO / CANCELADO / REQUIERE_INTERVENCION` (esta última cuando una compensación falla 3 veces — la respuesta de ingeniería a la compensación fallida que otros resuelven con silencio); compensaciones idempotentes y reintentables con espera creciente; historial registrado como paso no crítico (si Usuarios cae, la venta sigue) |
| Chain of Responsibility | 10/10 — Cadena de 7 manejadores con la integración correcta: la cadena define el orden y marca los pasos compensables; el orquestador recorre al revés la lista llamando `compensar()`. Doble chequeo de stock solo para fallar rápido y tomar precios — la garantía es la reserva |
| Idempotencia | 10/10 — `Idempotency-Key` + índice único parcial; reservas idempotentes por `pedido_id`; y el detalle fino de seguridad: `X-Simular-Fallo` **solo funciona con `SIMULACION_FALLOS_HABILITADA=true`** ("en producción la variable iría en false y el header se ignoraría, para que nadie pueda provocar fallos desde afuera") — nadie más pensó en apagar el truco de demo en producción |
| Modelado de datos | 10/10 — Mongo: items/pago/saga embebidos acotados (máx 20 items), precio como foto con `NumberDecimal`, pagos y reservas en colecciones separadas por su índice único; Cassandra: una tabla por consulta, direcciones como `list<frozen<direccion>>` (UDT), historial en tabla propia porque "crece sin límite", escritura del producto en dos tablas con BATCH logged |
| Dinero | 10/10 — `NumberDecimal` en items y total |
| Pruebas | 8/10 — Postman asertada + Swagger guiado (con las instrucciones de `Idempotency-Key` y `X-Simular-Fallo` paso a paso), prueba de concurrencia documentada (5/20), y verificación del stock en ambos motores vía CQL/mongosh. Sin tests automatizados en el repo ni evidencia versionada |
| Documentación | 10/10 — README exhaustivo con Swagger, PowerShell (incluye la nota honesta de los acentos en PS 5.1), comandos de inspección de ambas bases y la demo de cada camino de la SAGA |

---

## Cosas buenas del proyecto

1. **El CQRS real entre dos motores es el punto más alto de las entregas.** No es "separar lecturas en Redis": es Mongo como fuente de verdad del stock (lado comando, con transacciones y validador de esquema) y Cassandra como modelo de lectura proyectado, con `USING TIMESTAMP` para que la proyección desordenada no pise el valor nuevo, `fuente_stock` en la respuesta para que el cliente sepa qué está viendo, y la lectura consistente (`?consistente=true`) separada de la eventual. Con `LOCAL_ONE` para la lectura del lado AP y `LOCAL_QUORUM` para las escrituras del lado Cassandra.
2. **La justificación de "por qué no Cassandra para el stock" es técnica y correcta:** counters sin condiciones, LWT con Paxos lentas bajo contención y sin abarcar varias filas — un pedido necesita todos o ninguno. Pocos estudiantes pueden articular por qué la LWT de Cassandra no es la herramienta de ese caso.
3. **Tres barreras de defensa en profundidad contra la sobreventa:** condicional atómico + transacción con reintento + **validador de esquema `stock >= 0` en la base**. La tercera barrera convierte un bug de código en un error de escritura rechazado por el motor — defensa en profundidad que nadie más trajo.
4. **`REQUIERE_INTERVENCION` como estado de primera clase.** Cuando una compensación falla 3 veces, el pedido queda marcado con el estado para revisión manual en vez de esconder el fallo — es la respuesta honesta a "¿y si deshacer también falla?" que solo Germán (con `requiresAttention`) y este grupo implementaron.
5. **La unicidad del documento en Cassandra bien resuelta:** LWT `IF NOT EXISTS` con `serial_consistency_level = LOCAL_SERIAL` (verificado en `repository.py`), en una tabla separada cuya PK es el documento — el único punto del sistema donde Cassandra necesita consenso, y está elegido y configurado como corresponde.
6. **El simulador de fallos con apagado de producción:** el header `X-Simular-Fallo` queda gobernado por una variable de entorno — muestra cada camino de la SAGA en la demo y desaparece en producción. El razonamiento de seguridad ("que nadie pueda provocar fallos desde afuera") es de nivel profesional.
7. **Documentación de demo de primer nivel:** guía Swagger paso a paso con los headers, PowerShell con verificación en ambos motores (CQL para la proyección, mongosh para la verdad), y las notas honestas de entorno (acentos de PS 5.1, tiempo de arranque de Cassandra).

## Oportunidades de mejora

1. **Sin tests automatizados en el repo:** la batería real (Postman + la prueba de concurrencia documentada) es buena, pero no hay pytest ni script reproducible de concurrencia versionado — la evidencia de 5/20 queda en el README, no en el repo.
2. **Proyección CQRS fire-and-forget:** la tarea en segundo plano que proyecta el stock a Cassandra usa `BackgroundTasks`; si el proceso muere o Cassandra está caída en ese momento, la proyección se pierde silenciosamente hasta la próxima reserva/liberación de ese producto. Un outbox o una cola de pendientes lo haría robusto.
3. **Sin reconciliación al arrancar:** un crash a mitad de SAGA deja el pedido en `PROCESANDO` sin recuperador (los compensadores tienen reintento, pero nadie reactiva un pedido abandonado). El estado `REQUIERE_INTERVENCION` sería el lugar natural para que un job de arranque los reencamine.
4. **Historial de git:** 8 commits de un solo día y un solo autor visible — la contribución de Gatón no queda registrada (a futuro: commits por integrante o por funcionalidad). Es el punto de proceso más débil de una entrega técnicamente sobresaliente.
5. Detalles menores: clave HMAC con default en el compose (advertido); Cassandra de un nodo con `SimpleStrategy` RF 1 (declarado, con la nota correcta de que el código ya usa los niveles de producción).

---

## Dos preguntas macro para cada integrante

> En la defensa ambos deberían poder responder todo. Para Daniel, las preguntas se orientan por lo que la trazabilidad del código puede acreditar (repositorio, inventario, CQRS); para Gatón, como su contribución no queda visible en git, las preguntas cubren el sistema completo.

### Para Daniel Panzera

1. **La proyección CQRS y el orden de los eventos.** Usaron `USING TIMESTAMP` con el momento en que se **leyó** el stock de Mongo para que una sincronización desordenada no pise un valor nuevo con uno viejo. Explicá el escenario exacto que eso resuelve (dos reservas, dos proyecciones, qué escribiría cada una sin el timestamp), y qué **ventana** queda igual: entre la escritura en Mongo y la proyección a Cassandra, ¿qué pasa si el proceso muere o Cassandra está caída — la proyección se pierde, quién la reintentar, y por qué eso es aceptable o no para un dato que el cliente ve en la ficha del producto? Conectalo con el outbox pattern: qué cambiaría para que la proyección no se pierda nunca.
2. **Tres barreras y el costo de cada una.** La reserva pasa por un update condicional dentro de una transacción, sobre una colección con validador de esquema. Cada barrera tiene un costo (el validador evalúa en cada escritura, la transacción coordina en el replica set, el condicional limita el plan). A nivel de diseño: qué compra cada barrera que las otras dos no dan, y cuál de las tres descartarías primero si el volumen de escrituras creara cuello de botella — argumentando por qué el orden de sacrificio es ese y qué se arriesga con cada renuncia.

### Para Gatón Iriarte

1. **El stock entre dos motores visto desde afuera.** `GET /api/productos/{id}` puede devolver el stock desde Cassandra (eventual, `LOCAL_ONE`) o desde MongoDB (consistente), con `fuente_stock` que lo declara. A nivel de producto: ¿qué experiencia de cliente es correcta en cada caso (qué muestra la ficha del producto, qué muestra el carrito, qué responde al "Comprar"), y por qué la eventualidad es tolerable en la ficha pero no en la reserva? ¿Qué harías si un cliente se queja de que "la página decía 3 y me rechazaron la compra" — es un bug del sistema o una consecuencia documentada del diseño, y cómo se explica al negocio?
2. **El estado `REQUIERE_INTERVENCION` y la operación del sistema.** Cuando una compensación falla 3 veces, el pedido queda marcado para revisión manual. Pensá el proceso operativo completo: quién ve ese estado, con qué información decide, qué puede hacer (reintentar la compensación a mano, cancelar definitivamente, reponer stock), y cómo evitar que ese estado sea un "basural" donde terminan pedidos que nadie revisa (alertas, SLA, métricas). Y la pregunta de diseño: ¿por qué 3 reintentos — qué criterio usarías en general para elegir el número de reintentos y la espera entre ellos en un sistema que compensa contra otro servicio?

*(Respuestas esperadas en el apéndice.)*

---

## Apéndice — Respuestas esperadas

### A.1 Daniel — La proyección y su ventana de pérdida

- **El escenario que resuelve `USING TIMESTAMP`:** reserva A lee stock=7 de Mongo (timestamp T1) y proyecta 7; luego reserva B descuenta a 5, lee (T2 > T1) y proyecta 5. Si por latencia de red la proyección de A **llega después** que la de B, sin `USING TIMESTAMP` la escritura de A (7) pisaría la de B (5) — un stock mostrado inflado por un dato viejo. Con `USING TIMESTAMP T1` < `T2`, Cassandra aplica last-write-wins **por timestamp del dato**, no por orden de llegada: la escritura vieja (T1) no pisa la nueva (T2). El matiz fino que la respuesta debe tener: el timestamp es el de la **lectura** de Mongo (el momento de la verdad del dato), no el de la escritura en Cassandra.
- **La ventana que queda:** entre el commit en Mongo y la proyección, el stock correcto existe solo en Mongo; si el proceso muere en ese intervalo (o Cassandra está caída), esa proyección **no existe más**: no hay cola de pendientes. Se recupera solo por accidente — la próxima reserva o liberación de **ese mismo producto** proyecta de nuevo. Para un producto que no vuelve a venderse, la ficha queda desactualizada hasta que alguien lo toque.
- **Por qué (parcialmente) aceptable:** es consistente con la prioridad AP del lado de lectura — la ficha ya era eventual por TTL/degradación, y el único dato que *decide* es el de Mongo. La consecuencia máxima es "la ficha muestra un stock desactualizado hasta la próxima interacción", nunca una doble venta.
- **Outbox:** para que no se pierda nunca, la escritura de la proyección pendiente debería **confirmarse en la misma transacción** de Mongo (colección `proyecciones_pendientes` con producto, stock leído y timestamp), y un worker la drenaría con reintentos — eso es exactamente el transactional outbox: el evento y el estado en la misma unidad atómica, la publicación aparte y reintentable. Costo: una fila pendiente por cambio y un worker con limpieza.

### A.2 Daniel — El orden de sacrificio de las barreras

- **Qué compra cada barrera que las otras no dan:** el **update condicional** es la barrera de corrección (es lo que impide la doble venta bajo concurrencia — sin él, las otras dos no salvan la carrera); la **transacción** es la barrera de coherencia multi-producto (todos o ninguno — sin ella, un pedido de 3 ítems puede descontar 2 y fallar en el tercero, dejando semidescontos que la reversión manual tiene que arreglar); el **validador de esquema** es la barrera de *última línea*: no impide la carrera ni el semidesconto, pero garantiza que ningún estado final del mundo tenga stock negativo — convierte cualquier bug futuro de código en un error del motor en el momento exacto.
- **El orden de sacrificio esperado: primero el validador** (es el más caro por escrito — evalúa el documento en cada update — y su garantía es un invariante que en un sistema maduro el código ya respeta; se sacrifica la red de seguridad, no la corrección). **Después la transacción** (si el volumen de escritura hace que la coordinación en el replica set sea el cuello, se puede pasar al patrón que otros grupos usan: reserva por pedido como candado de idempotencia + updates condicionales individuales + compensación de los aplicados — perdiendo el "todos o ninguno" atómico y ganando la necesidad de reconciliación). **Nunca el condicional:** renunciar a él es aceptar la doble venta. El riesgo de cada renuncia: sin validador, un bug futuro escribe stock negativo sin que nadie lo sepa; sin transacción, semidescontos visibles durante la ventana de compensación; sin condicional, doble venta directa.

### A.3 Gatón — Eventualidad en la ficha vs decisión en la reserva

- **Experiencia correcta por superficie:** la **ficha** muestra el stock proyectado (eventual) porque es informativo y de alta frecuencia; el **carrito** puede seguir mostrándolo (sigue siendo informativo); el **"Comprar"** nunca decide con ese dato — la reserva va contra Mongo y responde 409 si el stock real no alcanza. La regla general: eventual donde se *muestra*, consistente donde se *decide*.
- **El reclamo "decía 3 y me rechazaron":** no es un bug — es la consecuencia esperada del diseño (la lectura eventual sirve para mostrar, no para decidir; la reserva es la única autoridad). La respuesta al negocio: mostrarlo como mensaje de producto, no de error ("quedan menos unidades de las indicadas") y, si el negocio exige, mitigaciones: TTL de la ficha más corto en productos calientes, o refresco on-demand al abrir el carrito — nunca relajar la reserva.
- **El matiz de diseño fino:** la solución no es "mostrar el stock consistente siempre" (eso mata la AP que justifica Cassandra) sino gestionar la expectativa: el `fuente_stock` que la API ya expone permite al frontend decidir con qué confianza mostrar cada número.

### A.4 Gatón — Operación de `REQUIERE_INTERVENCION` y la elección de reintentos

- **El proceso operativo esperado:** el estado tiene que ser **consultable y visible**: un endpoint de administración (o dashboard) que liste los `REQUIERE_INTERVENCION` con su información (qué paso falló, cuántos intentos, último error, qué compensación falta), una alerta cuando el primer pedido entra al estado, un SLA de revisión (p. ej. horas, no días) y la acción manual posible: reintentar la compensación (idempotente, así que es seguro), cancelar definitivamente con rastro, o reponer stock si la deshonestidad ya es irrecuperable. Cada revisión queda registrada.
- **Cómo evitar que sea un basural:** métricas de tasa (si los `REQUIERE_INTERVENCION` crecen, hay un problema de fondo — seguramente de conectividad entre servicios), prioridad en la alerta, y el criterio de que el estado debe contener **la acción pendiente explícita** ("reintentar LIBERAR_STOCK del pedido X"), no solo el diagnóstico.
- **¿Por qué 3 reintentos?** El criterio esperable: los reintentos sirven para fallas **transitorias** (caída breve, timeout, reinicio del contenedor — que se resuelven en segundos/minutos); no sirven para fallas **determinísticas** (bug, servicio destruido). Con espera creciente (exponencial/backoff), 3–5 intentos cubren el rango transitorio típico (pocos segundos a ~1 minuto); más intentos no agregan recuperación de transitorios pero alargan la latencia del pedido para el cliente que espera la respuesta. La espera creciente (y no fija) es lo que da el cubrimiento temporal con pocos intentos. Y la coherencia con el diseño: después del agotamiento no se tira el trabajo, se degrada a un estado **humano** (`REQUIERE_INTERVENCION`) en vez de perderlo en un log — que es exactamente la decisión correcta cuando la falla supera lo que la máquina sola puede resolver.
