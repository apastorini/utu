# Corrección — Tarea 2 NoSQL 2026

## Datos del grupo

- **Estudiantes:** Gabriel Fiumarelli · Pablo Morales
- **Repositorio:** https://github.com/pm-pp-tecno/ShopExpress
- **Proyecto:** ShopExpress en **FastAPI (Python)** — distinto stack al resto del curso: 3 microservicios con **Neo4j** (catálogo como grafo) + **MongoDB** (usuarios, inventario y pedidos), SAGA dentro del proceso de Pedidos y CoR solo-validante
- **Commits:** 5 (todos 2026-10-29, dos autores diferenciados; el desarrollo real quedó concentrado en un solo día)
- **Tamaño:** 3 servicios Python completos, 8 tests de integración con pytest (incluida concurrencia y reanudación), Postman + environment, plan de desarrollo y bitácora de decisiones

**NOTA: 11 / 12**

---

## Resumen de la entrega

| Servicio | Puerto | Persistencia | Rol |
|---|---|---|---|
| `usuarios` | 8001 | MongoDB | Perfil + direcciones embebidas; el historial **no** se copia: se lo pide a Pedidos |
| `catalogo` | 8002 | **Neo4j** (producto/categoría/marca/relaciones) + MongoDB (inventario) | Ficha del producto + `RELACIONADO_CON` |
| `pedidos` | 8003 | MongoDB | CoR de validación + SAGA (reserva, pago simulado, confirmación, compensación) |

Cinco contenedores con healthchecks completos (Mongo, Neo4j con `cypher-shell`, y los 3 servicios con checks HTTP reales contra `/health`), Swagger en cada servicio, Neo4j Browser para la demo, Postman asertada y 8 tests pytest que corren contra los servicios desplegados (no mocks, sino API real `httpx`): la suite más realista del curso.

## Criterios evaluados

| Criterio | Evaluación |
|---|---|
| Justificación NoSQL / elección de motor | 10/10 — Neo4j para el grafo de catálogo (ficha por nodo + relaciones), MongoDB para inventario y pedidos (atomicidad documental), separación explícita escritura (stock en Mongo) vs lectura de relaciones (Neo4j). La bitácora además documenta qué variantes se descartaron (Redis para stock, Neo4j para stock) y por qué |
| Anti-sobreventa | 10/10 — Reserva en **una sola escritura condicional** (`find_one_and_update` con filtro `disponible >= cantidad` + antecedente de reserva previa del mismo pedido en el mismo filtro) que descuenta y apila la reserva con `$inc`/`$push` atómicos. Decisión elegante y muy bien explicada |
| SAGA / compensaciones | 10/10 — Máquina de estados explícita con `saga.paso` guardada en **cada transición** (`CREADO → RESERVANDO → RESERVADO → PAGO_APROBADO → CONFIRMADO`), reservas con flags `liberada`/`confirmada` que hacen idempotentes los pasos, compensación que libera solo lo pendiente, estados `RECHAZADO` (sin stock) y `CANCELADO` (pago) diferenciados. Bonus notable: `X-Pausar-Saga` + `POST /api/pedidos/reanudar` para demostrar caída a mitad de camino y reanudación al arrancar, sin doble cobro ni doble descuento |
| Idempotencia | 10/10 — Índice único sobre `idempotency_key` + lock por clave (`asyncio.Lock`) + `DuplicateKeyError → devolver el existente`; repetir clave devuelve el mismo pedido (y `avanzar` completa la SAGA si quedó pendiente, idempotente) |
| Chain of Responsibility | 9/10 — Cadena solo-validante (datos → usuario → productos → preparación con total `Decimal`), claro y defendido ("no es un contenedor aparte": CoR estructura, SAGA coordina), pero es la estructura más simple de las entregas (4 manejadores) |
| Modelado de datos | 9/10 — Embebido vs referencia bien resuelto y con decisión diferenciadora: el historial **no** se duplica en el usuario (query-time composition vía llamada a Pedidos), consistente con "no copiar datos de otro servicio"; precio/total como foto del momento con `Decimal` exacto |
| Pruebas | 10/10 — 8 tests de integración HTTP reales: Neo4j+stock, feliz, sin stock, pago rechazado (libera), **compensación parcial** (2° item sin stock revierte el 1°), **2 compras simultáneas por la última unidad**, **reanudar no vuelve a cobrar**, y la cadena rechaza antes de tocar stock. La mejor batería de pruebas de las 4 entregas |
| Despliegue | 9/10 — Compose sólido con volúmenes, tamaños de heap explícitos en Neo4j; el README advierte que los tests no fueron ejecutados en la máquina donde se generó el código (ver oportunidades) |
| Trazabilidad / repositorio | 7/10 — Dos autores diferenciados y bitácora que asigna aportes (Gabriel: plan y arquitectura; Pablo: revisiones y ajustes). Pero solo 5 commits en un día: no hay historia incremental de desarrollo |
| Opcionales | 6/10 — No implementados pero **declarados con precisión** en el README (qué está diseñado para el siguiente paso: vista de lectura de stock, enmascaramiento en exportación) |

---

## Cosas buenas del proyecto

1. **La reserva de inventario es de lo mejor del curso:** una única escritura atómica por producto que a la vez (a) verifica `disponible >= cantidad`, (b) evita reserva duplicada del mismo pedido (filtro `$elemMatch` inverso en el mismo update), (c) descuenta y (d) apila la reserva con su estado. Y el test `test_dos_compras_simultaneas_de_la_ultima_unidad` lo demuestra con datos, no con promesas.
2. **La SAGA es la más completa de las entregas:** estados persistidos en cada transición, reanudación (`reanudar()` al arrancar Pedidos recorre los `PENDIENTE` y continúa), pausa forzada para la demo, e idempotencia por flags en cada paso — `test_reanudar_no_vuelve_a_cobrar_ni_a_descontar` lo corrobora.
3. **Diferenciación conceptual CoR/SAGA clara y repetible para la defensa:** "la cadena solo valida y no toca datos; la SAGA reserva, cobra, confirma y compensa".
4. **Historial sin duplicación de datos:** pedir el historial a Pedidos en vez de copiarlo en el usuario es una decisión razonable de tamaño de documento y de propiedad del dato, bien justificada en la bitácora; incluye el escape `?historial=false` para que la validación del pedido no provoque bucles de dependencia.
5. **Neo4j con propósito:** constraints de unicidad al arrancar (`CREATE CONSTRAINT ... IF NOT EXISTS`), `MERGE` idempotente para categorías/marcas/productos, `RELACIONADO_CON` bidireccional para recomendaciones — uso real del grafo, no decorativo.
6. **Bitácora de decisiones con autoría:** registra qué descartó Pablo y por qué (Redis para stock, Neo4j para stock), más los ajustes concretos sobre el plan de Gabriel. Transparencia de proceso destacable.
7. **Dinero con `Decimal` y `quantize`** en todos los puntos de cálculo (precio, subtotal, total, persistido como string).

## Oportunidades de mejora

1. **El README declara que los tests no fueron ejecutados** ("no se ejecutaron en la máquina donde se generó el código"). Correr `pytest -q` contra el compose y pegar la salida en el README (o un script de CI) convierte esa batería en evidencia verificable — es lo que la próxima iteración debe cerrar.
2. **Historial de git concentrado en un día:** 5 commits el 29/10. El desarrollo probablemente empezó antes en archivos locales; versionar temprano y con commits temáticos mostraría el proceso (que la bitácora sí cuenta). Para la próxima entrega: commits por funcionalidad con convención habitual (feat/docs/test).
3. **Fallback del historial:** `GET /api/usuarios/{id}` depende de que Pedidos esté arriba (se mitiga con `?historial=false`, pero la ruta por defecto podría degradar con advertencia si Pedidos falla, en vez de fallar el GET, que es una lectura del propio servicio).
4. **Reanudación solo al arrancar:** `reanudar()` corre al arrancar Pedidos; si el proceso está vivo pero Catálogo cae entre reserva y cobro, el pedido `PENDIENTE` queda esperando el reinicio — un reintento periódico ligero (o exponer `POST /api/pedidos/reanudar` como retry on demand) lo haría operable sin reinicio.
5. **Neo4j y advertencia de límite:** un solo nodo (declarado). En la demo convendría mostrar la consulta `relacionados` con datos que evidencien el valor del grafo (más de una relación cruzada en el seed).
6. **Opcionales pendientes** (exportación anonimizada, cifrado de documento) — declarados como siguiente paso; eran diferenciadores frente a la escala de nota máxima.
7. Detalle menor de ortografía ("tamanho" → "tamaño") y versionar la evidencia de demo (Postman + tests) como un único "how to demo" ejecutable.

---

## Dos preguntas para cada estudiante

### Para Gabriel Fiumarelli

1. En `InventarioRepository.reservar()` la condición de "no repetir reserva del mismo pedido" va en el **mismo filtro** que el chequeo de stock. El documento puede quedar con `disponible` descontado y la reserva sin registrar si el `$inc` y el `$push` fueran operaciones separadas: ¿por qué con `find_one_and_update` eso es imposible, y qué cambiaría si el inventario estuviera en DynamoDB (qué tendría que modelar distinto para conservar la misma garantía)?
2. Decidieron que el historial de compras viva solo en Pedidos (se compone en lectura) y no como copia en el usuario: ¿por qué ese diseño, qué límite implica si Pedidos cae en producción, y cuándo sería el momento de pasar a una vista materializada (CQRS-lite)?

### Para Pablo Morales

1. El `OrquestadorSaga._confirmar()` marca cada reserva `confirmada = True` en el documento del pedido y luego persiste, pero la llamada HTTP a Catálogo y el update del flag local **no** son una unidad atómica: ¿qué pasa si el proceso muere justo después de confirmar en Catálogo y antes de persistir el flag, y por qué el diseño llega igual a un estado correcto (¿qué pasa si la SAGA se reanuda y vuelve a llamar `confirmar` sobre una reserva ya confirmada)?
2. En la bitácora consta que se descartó Redis para el stock y luego también Neo4j para el stock. Contame el criterio concreto con el que decidieron que el stock debía vivir en MongoDB y las fichas de producto en Neo4j: ¿qué diferencia de garantías y de modelo de consulta mostraron cada una y por qué la reserva atómica terminó siendo pieza central del diseño?

*(Respuestas esperadas en el apéndice.)*

---

## Apéndice — Respuestas esperadas

### A.1 Gabriel — Atomicidad de la reserva condicional

- **La garantía es la atomicidad a nivel de documento de MongoDB:** `find_one_and_update` aplica filtro, `$inc` y `$push` como **una sola operación** sobre el documento del producto. No existe un estado intermedio observable: o el filtro no coincide y no se aplica nada (devuelve `None`), o se aplican **todas** las modificaciones en el mismo instante. MongoDB evalúa los filtros concurrentes contra el documento ya actualizado por el request anterior, así que el segundo pedido ve el `disponible` nuevo.
- **En DynamoDB no hay documento anidado con esa expresividad:** el `UpdateItem` puede descontar con `SET stock = stock - :qty` y condición `stock >= :qty`, pero en una sola llamada **no puede** además insertar un elemento en una lista condicionado al contenido de esa lista (no existe un "update condicional de lista anidada" comparable a Mongo). Tendría que modelar distinto: la reserva como ítem separado (clave compuesta `pedido_id#producto_id` en otra tabla) y usar `TransactWriteItems` para descontar el stock y crear la reserva dentro de una misma transacción atómica — o cubrir el antecedente de duplicado con `attribute_not_exists` sobre un GSI.

### A.2 Gabriel — Historial por referencia (query-time composition)

- **Cuándo conviene:** mientras la consulta de usuario + historial sea de lectura puntual (perfil), componerla a demanda evita duplicar datos que todavía cambian (estados del pedido) y evita documentos que crecen sin control — coherente con el principio "cada servicio es dueño de su dato".
- **Límite:** el GET del usuario se acopla operativamente a la disponibilidad de Pedidos (una lectura que no le pertenece depende de otro servicio), y con volumen crece la latencia y el historial sin paginación.
- **Cuándo cambiar:** cuando (a) el historial requiera agrupaciones o búsqueda, (b) el perfil dependa de datos de pedidos para recomendaciones, o (c) haga falta paginar/recortar — ahí conviene una vista materializada (colección `historial_usuario` por usuario alimentada por el evento `PedidoConfirmado` = CQRS-lite), asumiendo consistencia eventual en esa copia. El README ya lo declara como "paso siguiente".

### A.3 Pablo — Confirmación no-atómica entre HTTP y flag local

- **El fallo:** si el proceso muere entre la confirmación remota y el guardado del flag, el documento del pedido queda `saga.reservas[n].confirmada = false` mientras en Catálogo la reserva ya es `CONFIRMADA` y el stock está asentado.
- **Por qué igual termina en un estado correcto:** las operaciones de Catálogo son **idempotentes por reserva_id**: si la SAGA se reanuda (`reanudar()` recorre los pedidos `PENDIENTE` y llama a `avanzar`) y vuelve a llamar `confirmar` sobre una reserva ya confirmada, el filtro `estado: "ACTIVA"` del `find_one_and_update` **no matchea** y no hay segundo efecto. El pedido termina CONFIRMADO con estado consistente en ambos lados.
- **Clave conceptual:** la idempotencia del receptor es lo que convierte "reenvío ciego" en seguro sin remover 2PC. Es lo mismo que los otros grupos implementaron con `_id = pedido_id` como candado; aquí es el estado de la reserva en el filtro.

### A.4 Pablo — El stock en MongoDB y los productos en Neo4j

**Criterio esperable:**
- **El stock es una escritura crítica con regla de negocio** (`disponible >= cantidad`): ese patrón de acceso necesita un motor transaccional documento-atómico con actualización condicional, y eso lo da MongoDB (el mismo rol que el CAS de Cassandra o el conditional write de DynamoDB en otras entregas). El documento del producto es el agregado correcto para serializar escrituras concurrentes sobre una sola fila.
- **Neo4j descartado para el stock** porque reservar es un update condicional numérico de una propiedad, no un recorrido de grafo: Cypher permitiría `SET` con condición, pero no aporta nada ahí. Usar el grafo para lo que es un contador es modelar contra la naturaleza del motor.
- **Neo4j queda para el catálogo** porque el patrón real de la ficha de producto es un recorrido (producto → categoría, producto → marca, `RELACIONADO_CON` en ambos sentidos). Modelar eso en documentos exigiría replicación de referencias o second lookup — el grafo es la herramienta nativa.
- **Redis descartado** por la parte CP de la consistencia: Redis es excelente para caché y locks (otras entregas lo usan así), pero como única fuente de verdad del stock compromete la durabilidad y no aporta el modelo del pedido (que ya es Mongo).
- **En la defensa** hay que mostrar la equivalencia conceptual: `find_one_and_update` condicional en Mongo, CAS en Cassandra, `attribute_exists + stock >= n` en DynamoDB — los tres resuelven el mismo problema; el test de dos compras simultáneas por la última unidad es la evidencia.
