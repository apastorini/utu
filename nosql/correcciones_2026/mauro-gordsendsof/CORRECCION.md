# Corrección — Tarea 2 NoSQL 2026

## Datos del estudiante

- **Estudiante:** Mauro Gordsendsof
- **Repositorio:** https://github.com/MGM1989/Microservicios-ShopExpress
- **Proyecto:** ShopExpress — 3 microservicios Spring Boot con **DynamoDB Local** (usuarios y catálogo) + **MongoDB** (pedidos), SAGA de orquestación HTTP síncrona y Chain of Responsibility
- **Commits:** 17 (desarrollo incremental real, un solo autor; el historial tiene ruido: 3 commits repetidos con el mismo mensaje y 7 merges idénticos "Merge origin/master con el modelo entidad-relación del README")
- **Tamaño:** 3 servicios Java completos con Swagger (springdoc), Postman collection + environment, scripts de seed/reset y dynamodb-admin para inspección

**NOTA: 10 / 12**

---

## Resumen de la entrega

| Servicio | Puerto | Persistencia | Rol |
|---|---|---|---|
| `servicio-usuarios` | 8081 | DynamoDB Local (tabla por servicio) | Perfiles y direcciones |
| `servicio-catalogo` | 8082 | DynamoDB Local | Productos y stock (lado AP, lectura eventual) |
| `servicio-pedidos` | 8083 | MongoDB (db `pedidos`, colección `pedidos`) | Orquestador SAGA + pago simulado (lado CP) |

Levanta con dos compose (`docker-compose.yml` para bases + `docker-compose.app.yml` para servicios), healthchecks en Mongo, `dynamodb-admin` en el puerto 8001 para ver las tablas durante la demo, seed con escenarios preparados (`prod_feliz` stock 5, `prod_comp` stock 2, `prod_agotado` stock 0) y script `reset-demo.sh` idempotente. Postman organizada en carpetas asertadas: 00 Health, 01 Feliz, 02 Compensación, 03 Cortes.

## Criterios evaluados

| Criterio | Evaluación |
|---|---|
| Justificación NoSQL / CAP | 10/10 — Elección DynamoDB (AP, lectura eventual por defecto, consistencia final OK para lecturas) vs MongoDB (CP, atomicidad documental) alineada al requerimiento; honesta la argumentación de que DynamoDB también lo trae de la Tarea 1 (aprovechar el aprendizaje previo es decisión legítima y la declara) |
| Anti-sobreventa | 10/10 — Descuento con `UpdateItem` **condicional** de DynamoDB: `SET stock = stock - :qty` con `ConditionExpression: attribute_exists(producto_id) AND stock >= :qty` y `ReturnValues: ALL_NEW`. Es la forma nativa y correcta en DynamoDB (equivalente al CAS/LWT) |
| SAGA / compensaciones | 9/10 — Orquestación HTTP síncrona bien justificada (columna "diseño inicial vs demo"); pedido se persiste `PROCESANDO` antes de tocar nada, `saga_log` embebido en el documento, compensación en orden inverso de las reservas hechas, fallo de compensación logueado sin romper las demás. Estados: `PROCESANDO → COMPLETADO / COMPENSADO` |
| Chain of Responsibility | 9/10 — 6 handlers con corte por excepción tipada (`CadenaPedidoException` con status HTTP), orden explícito en `PedidoCadenaConfig`, separación clara CoR (lógica interna) vs SAGA (transacción entre servicios) — bien articulado para la defensa |
| Modelado de datos | 9/10 — ER diagram con embebido (direcciones, items, pago) y referencias entre dominios; MongoDB absorbe el pedido jerárquico con `@Field("saga_log")`. Falta profundizar el patrón clave de DynamoDB (PK + atributos, no hay GSI usadas) |
| Dinero | 10/10 — BigDecimal en todo el código (precio, total, precio_unitario), nunca float; el cliente nunca envía precios: el total se calcula desde el catálogo en `ValidadorDeStockHandler` |
| Despliegue / reproducibilidad | 9/10 — Compose con health, seed/reset scripts, dynamodb-admin para inspección; DynamoDB in-memory se pierde al reiniciar (declarado). Mongo con volumen persistente |
| Pruebas | 5/10 — Solo `contextLoads` en los 3 servicios (sin valor real). La cobertura funcional viene de Postman asertado, pero no hay tests unitarios de SAGA/CoR ni de los repos con condición |
| Trazabilidad / repositorio | 6/10 — Hay historial incremental (a diferencia de otros grupos), pero sucio: commits duplicados con el mismo mensaje y 7 merges consecutivos "Merge origin/master" del mismo tema, señal de flujo de trabajo desordenado con GitHub web + local |
| Opcionales (privacidad / Event Sourcing) | 0/10 — No desarrollados (eran opcionales; los otros grupos los cubrieron parcialmente) |

---

## Cosas buenas del proyecto

1. **El descuento condicional en DynamoDB es el punto técnico más fuerte.** `UpdateItem` con `ConditionExpression stock >= :qty` y `ReturnValues: ALL_NEW` es exactamente el patrón nativo de DynamoDB para evitar sobreventa (equivalente al CAS de Cassandra y al update condicional de Mongo). El commit lo documenta: "UpdateItem con stock >= cantidad para bloquear sobreventa".
2. **Justificación honesta y madura de la SAGA síncrona:** la tabla "diseño inicial vs implementación de la demo" admite que se descartó mensajería por las restricciones de la demo, y deja claro que el patrón es el mismo (orquestador, pasos, compensación). Ese tipo de transparencia es muy valorable.
3. **`saga_log` embebido en el documento del pedido:** el GET muestra paso a paso qué hizo la SAGA (y qué compensó). Diseño pensado para la defensa, y técnicamente sólido (trazabilidad con el dato, no en logs de consola).
4. **Compensación inteligente según el punto de corte:** si falla antes de `ReservarStock`, no toca catálogo (lo registra: "corte antes de reservar stock; no hay compensación remota"); si falla después, restaura las reservas en orden inverso, y un fallo de restauración se loguea sin abortar las demás.
5. **Herramientas de demo bien elegidas:** `dynamodb-admin` para ver las tablas en vivo, Mongo Compass para los pedidos, seed con los 3 escenarios precisos (feliz, compensable, agotado) y `reset-demo.sh` para repetir el guion en la defensa.
6. **Detalle de robustez en repos:** `ResourceNotFoundException → ensureTable() → reintento` — la app recrea las tablas si faltan, clave cuando DynamoDB es in-memory. Y `mapDescuentoFallido()` distingue "no existe" (404) de "stock insuficiente" (409) relanzando la condición fallida.
7. **Precio siempre BigDecimal y calculado del lado servidor** desde el catálogo — correcto para dinero y para no confiar en el cliente.

## Oportunidades de mejora

1. **Pruebas unitarias:** los 3 servicios solo tienen `contextLoads` (y deshabilitado por defecto en CI no llegaría a correr sin las bases). La SAGA, la cadena y los repos condicionales merecen al menos un test con pasos falsos y un test de integración con DynamoDB Local. Es la mayor deuda del proyecto.
2. **Idempotencia de `POST /api/pedidos`:** no hay `Idempotency-Key` ni candado; un reintento del cliente (doble clic) crea otro pedido y puede descontar stock dos veces válidamente. Un índice unique en Mongo o una tabla de claves en DynamoDB lo resolvería.
3. **Historial de git:** commits duplicados ("Documentar la persistencia políglota con el teorema CAP" ×3) y 7 merges consecutivos con el mismo mensaje revelan conflicto entre editar por web y por local. Flujo recomendado: trabalhar solo local, commits temáticos, push directo sin merge-sync.
4. **Unicidad de usuarios en DynamoDB:** la verificación de duplicados es `findById` + `save` (dos operaciones), sin condición `attribute_not_exists(producto_id)` ni GSI sobre email — dos requests concurrentes podrían crear duplicados. Aplicar el mismo conditional-write que ya dominan en `descontarStock` (`ConditionExpression: attribute_not_exists(...)`) sería gratuito con el conocimiento ya demostrado.
5. **El descuento de stock es una llamada HTTP por ítem:** un pedido de N productos hace N llamadas a Catálogo; si el ítem 2 falla, el ítem 1 queda descontado hasta compensarse. Funciona (compensación correcta), pero DynamoDB permitiría `TransactWriteItems` multi-ítem atómico en una sola llamada — vale como mejora.
6. **Opcionales sin cubrir:** privacidad de datos (`nro_documento` en claro en DynamoDB) y Event Sourcing/CQRS no aparecieron; eran opcionales pero eran diferenciadores que otros grupos aprovecharon.

---

## Dos preguntas para el estudiante

1. En `ValidadorDeStockHandler` obtenés producto y stock del catálogo (lectura **eventual**, porque el lado AP acepta atraso), el total se calcula con esos precios, y recién después `ReservarStockHandler` hace el descuento condicional. Si entre esas dos llamadas otro pedido consumió parte del stock, ¿qué pasa exactamente (409, mensaje, compensación) y por qué ese "aire" entre lectura y descuento es correcto de acuerdo a la estrategia AP/CP que defendés? ¿Qué pasaría si la condición del `UpdateItem` fallara **después** de que tu servicio ya cobró el pago?
2. Tu repositorio tiene 3 commits con el mismo mensaje ("Documentar la persistencia políglota con el teorema CAP") y 7 merges consecutivos "Merge origin/master con el modelo entidad-relación del README". Contame exactamente qué flujo de trabajo generó ese historial, qué problema real de sincronización lo causó, y qué política de commits adoptarías para la próxima entrega para que el historial muestre el proceso de desarrollo en lugar de ocultarlo.

*(Respuestas esperadas en el apéndice.)*

---

## Apéndice — Respuestas esperadas

### A.1 Eventualidad entre lectura y descuento condicional

- **Qué pasa:** la reserva condicional es la barrera real. Si el stock bajó entre el GET y el descuento, el `UpdateItem` falla con `ConditionalCheckFailedException` → `StockInsuficienteException` (409), la cadena corta y —si ya se habían descontado ítems previos del mismo pedido— la SAGA restaura lo aplicado y deja el pedido `COMPENSADO`. El pedido no se vende sin stock nunca, aunque el "pre-chequeo" fuera optimista y estuviera atrasado.
- **Por qué es correcto según AP/CP:** la lectura eventual se usa para decidir temprano los casos obvios (mostrar catálogo, validar usuario, reducir rechazos), pero la **autoridad** de venta es el conditional write (CP) contra la fila del producto. El atraso aceptado de la lectura tolera hasta el momento de la transacción: si el dato cambió, la condición no se cumple y no se aplica. Igual que los otros grupos: "el stock que se muestra no es el que decide". La diferencia es que aquí la decisión es un `ConditionExpression` de DynamoDB y no un CAS de Cassandra o un `$gte` de Mongo.
- **Si la condición fallara después del cobro:** no puede ocurrir en el orden actual porque el descuento (T2) es **anterior** al cobro (T3). Es la pregunta trampa: el diseño coloca la operación condicional **antes** del paso irreversible (cobro) justamente para no tener que reembolsar. Si el orden se invirtiera (cobrar y luego descontar), un `ConditionalCheckFailed` después del cobro exigiría reembolso como compensación C2, que hoy no existe — la respuesta esperada es reconocer que el orden de los pasos ES la estrategia de consistencia (ordenar efectos reversibles antes que los irreversibles) y que el paso pivote (cobro aprobado) solo se cruza cuando el stock ya está fijado.

### A.2 Historial de git: qué pasó y qué política adoptar

**Respuesta esperable (reconstrucción honesta):** los 3 commits con el mismo mensaje corresponden a la misma edición de README hecha varias veces por la web de GitHub (cada "Update" genera un commit), y los 7 merges "Merge origin/master con..." aparecen cuando se edita por web y además se trabaja local sin hacer pull: el push local se ve obligado a fusionar el master remoto que avanzó por la web, generando un merge por cada ida y vuelta.

**Política esperable para la próxima entrega:**
- Trabajar solo local → push (o solo web, nunca mezclar los dos canales).
- Commits pequeños y temáticos con convención (feat/fix/docs/test) que cuenten qué se hizo y por qué.
- Trabajar solo en un canal: local con commits temáticos + `git pull --rebase` antes de push; desactivar la edición por web.
- El historial debe permitir reconstruir el desarrollo (quién, cuándo, qué y por qué): es parte del entregable académico, igual que el registro del uso de IA.
