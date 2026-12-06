# Corrección — Tarea 2 NoSQL 2026

## Datos del estudiante

- **Estudiante:** Germán Burgos
- **Repositorio:** https://github.com/gerburgos/ShopExpress
- **Proyecto:** ShopExpress — 3 microservicios Spring Boot con **MongoDB como replica set de un nodo** (para transacciones multi-documento), Redis cache-aside, cadena de 9 manejadores con pago **autorizar/capturar**, SAGA con **pivote**, recuperador en segundo plano con lease, y especificación de requerimientos formal
- **Commits:** 29, distribuidos en **dos semanas** (28/10 – 11/11), con convención `[INC-N]` (incrementos de código) y `[ESPEC]` (decisiones documentadas) — el mejor historial de desarrollo de todas las entregas
- **Tamaño:** 3 servicios completos, especificación de 738 líneas con IDs de decisión (D-xx, F-xx, RN-xx, INT-xx), diagramas editables (drawio + png), colección Postman en dos carpetas (Demo narrada + Pruebas), scripts de concurrencia, idempotencia y medición de caché

**NOTA: 12 / 12**

---

## Resumen de la entrega

| Servicio | Puerto | Base | Rol |
|---|---|---|---|
| `users-service` | 8081 | MongoDB `users` (replica set) + Redis caché | Perfiles, historial de compras (modelo de lectura CQRS), export seudonimizada |
| `catalog-service` | 8082 | MongoDB `catalog` + Redis caché | Productos, stock y **reservas transaccionales** |
| `orders-service` | 8083 | MongoDB `orders` | Orquestador SAGA, pasarela simulada, recuperador |

Rutas `/api/...` públicas y `/internal/...` solo del orquestador; SDK/estilos: código e API en inglés, textos para personas en español; Mongo 8.0 replica set `rs0` inicializado por el propio healthcheck; Redis 8 sin persistencia (reconstruible desde Mongo).

## Criterios evaluados

| Criterio | Evaluación |
|---|---|
| Justificación NoSQL / bases | 10/10 — MongoDB fuente de verdad por transacciones y updates condicionales; Redis **excluido del stock con argumento** ("puede perder hasta un segundo de escrituras, y perder un descuento es una sobreventa"); replica set de un nodo justificado por las transacciones que exigen la reserva multi-ítem |
| Anti-sobreventa / transacciones | 10/10 — Los ítems de un pedido se reservan en **una transacción MongoDB con reintento ante abort** (el reintento afuera porque una transacción abortada no se puede reusar); stock solo con `$inc` (nunca `set`, para que reposición y venta no se pisen); `find_and_modify` con condición `status = RESERVED` para que confirmación y liberación concurrentes resuelvan una sola ganadora |
| Idempotencia | 10/10 — Header `Idempotency-Key` + índice único; 409 si la original está en curso, 422 si la clave llega con otra compra; **todas** las llamadas internas llevan clave (orderId o clave del pedido): repetir no duplica reservas ni autorizaciones |
| SAGA / compensaciones | 10/10 — 9 pasos con **autorizar antes de capturar** (como pasarelas reales: se libera una retención, no se devuelve un cobro); pivote en `OrderConfirmer`: antes del pivote se compensa, después **solo se reintenta, nunca se deshace**; "se reserva antes de pagar" para que la falla más común (sin stock) no toque la pasarela. Tabla de 5 casos de falla con códigos específicos (`PAYMENT_TIMEOUT`, `RESERVATION_LOST`) |
| Recuperación / robustez | 10/10 — `SagaRecoveryJob` cada 10 s con **lease** por pedido (no toma compras en curso), `requiresAttention` tras 10 intentos con detalle (qué faltó, cuántas veces, último error); lápida (`tombstone`) de reserva liberada para el caso "Pedidos libera sin saber si la reserva llegó" — el nivel de razonamiento de carreras más alto del curso |
| Modelado de datos | 10/10 — Historial como **colección aparte** con argumento triple (crece sin límite, la escribe otro servicio, embeberla invalidaría la caché del usuario en cada compra); snapshot de nombre y precio en el pedido; sin borrados |
| Dinero | 10/10 — `Decimal128` explícito con el porqué (`double` no representa 0,10) |
| Caché | 10/10 — TTL diferenciado (60 s usuarios, 10 s productos); **las ventas no invalidan la caché** con argumento (vaciaría justo los productos más consultados, y la reserva igual controla contra Mongo); medición real con ab: 0,71 ms vs 1,60 ms, mediana de 3 rondas de 50.000 lecturas, y se analiza que parte de la diferencia es el log de cada lectura (sin log: 1,33 ms) |
| Privacidad | 10/10 — Seudonimización con HMAC-SHA256 + clave, sin direcciones, con el argumento del espacio de 10⁸ del documento |
| CQRS / ES | 10/10 — CQRS **aplicado** (historial como modelo de lectura copiado a Usuarios, eventualmente consistente vía recuperador); Event Sourcing no aplicado pero razonado con el mejor ejemplo de los candidatos (el pago: autorizar/capturar/reversar como eventos, con el historial del pago como antecedente) |
| Pruebas | 9/10 — Postman Demo narrada + carpeta Pruebas asertada; scripts de concurrencia con verificación aritmética exacta (200 reservas + 100 reposiciones → `50 + 100 - 150 = 0`, nunca negativo) y de idempotencia (10 compras simultáneas con la misma clave → 1 pedido, 1 reserva, 1 cobro); fallas provocadas con `SAGA_STEP_DELAY_MS` + detención de servicios. Único punto débil: solo 4 archivos de test Java automatizados |
| Trazabilidad / proceso | 10/10 — Especificación formal con alternativas descartadas por decisión; commits incrementales a lo largo de dos semanas con convención; cada comentario del código cita el ID de la decisión que justifica (`INT-01`, `F-05`, `RN-06`, `D-17`) — trazabilidad de decisión a código bidireccional, sin precedentes en el curso |

---

## Cosas buenas del proyecto

1. **La reserva transaccional con reintento correcto.** Tres detalles que casi nadie piensa: (a) los ítems van en una transacción MongoDB (exige replica set, y el compose lo inicializa desde el healthcheck); (b) el reintento va **afuera** de la transacción porque una abortada no se puede reusar; (c) al agotar intentos responde **503** (transitorio) y no 409 (definitivo), para que el orquestador reintente en vez de compensar — el comentario lo justifica citando `D-17`.
2. **La lápida de reserva liberada (`F-05`).** Cuando Pedidos libera sin saber si la reserva llegó a aplicarse, Catálogo inserta una reserva `RELEASED` vacía; si la reserva "en camino" llega después, encuentra la lápida y **no descuenta stock de un pedido cancelado**. Es el manejo de la carrera ambigua más fino de todas las entregas.
3. **Autorizar/capturar como pasarela real.** El pago se parte en retención (`PaymentProcessor`) y cobro (`PaymentCapturer`), con el pivote en medio: si algo falla después de confirmar, se libera una retención en lugar de intentar devolver un cobro. El orden de los pasos (reservar → autorizar → confirmar → capturar) está justificado por frecuencia de falla, no por comodidad.
4. **El recuperador con lease y `requiresAttention`.** Un job de fondo que completa o cancela compras a medias, con lease para no competir con una compra en curso, tope de intentos, y el pedido marcado para intervención humana con el detalle de lo faltado. Además el flujo de caída está **demostrable en la demo**: `SAGA_STEP_DELAY_MS` + `docker compose kill orders-service` → `INTERRUPTED` con stock devuelto o compra completada según el lado del pivote.
5. **Decisiones de caché con medición, no con dogma.** Las ventas no invalidan la caché (argumento de hot keys), y la diferencia con/sin caché se midió con `ab` (3 rondas × 50.000 lecturas, con calentamiento), incluyendo el análisis fino de cuánto del 1,60 ms es el log de la lectura. El único grupo que midió la caché con esa disciplina.
6. **Proceso de ingeniería formal.** Especificación de 738 líneas con alternativas descartadas, commits `[INC-N]`/`[ESPEC]` a lo largo de dos semanas, y comentarios de código que citan el ID de la decisión — el README no es la documentación: la especificación lo es, y el README la resume.
7. **CQRS aplicado de verdad y sin ceremonia:** el historial es un modelo de lectura que la compra copia a Usuarios como último paso; si Usuarios no responde, la copia la completa el recuperador — consistencia eventual con mecanismo, no con esperanza.

## Oportunidades de mejora

1. **Pocos tests Java automatizados:** 4 archivos (contextLoads + Pseudonymizer). La mecánica fina (`ReservationService`, `SagaRecoveryJob`, `Retrier`, pivote) merece tests unitarios con MockMVC/Testcontainers — hoy la cobertura real vive en la colección Postman y los scripts bash, que no corren en CI.
2. **Un nodo por motor** (declarado): el replica set de un nodo habilita transacciones pero no alta disponibilidad; un segundo miembro sería la evolución natural y el compose ya está preparado para eso.
3. **REST síncrono** (declarado): si Catálogo o Usuarios no responden, no se compra. El broker de mensajes (D-03) es la evolución anotada.
4. **`requiresAttention` requiere intervención manual:** con un mínimo de herramientas de operación (endpoint de reintento, webhook) ese caso dejaría de ser una cola de trabajo humana.
5. Detalles menores: la clave HMAC de la exportación tiene valor default en el compose (advertido como ejemplo); la medición de caché usa `ab` sobre un solo producto (con distribución de claves el resultado cambiaría).

---

## Dos preguntas macro para el estudiante

1. **El pivote y el modelo de dinero real.** Tu cadena ordena los pasos como una pasarela real: reservar → autorizar → confirmar (pivote) → capturar → registrar. Justificá a nivel de negocio — no técnico — por qué el pivote está exactamente ahí y no un paso antes ni después: qué riesgo asume el negocio en cada lado del pivote, y qué pasaría con la experiencia del cliente y con el dinero retido si el pivote estuviera en `PaymentProcessor` o en `PaymentCapturer`. Si mañana el pago fuera real, ¿qué tendría que agregar a la pasarela para que ese mismo pivote siga siendo el punto correcto, y qué nuevas compensaciones aparecerían que hoy no existen?
2. **Transacciones, caché y la pregunta del motor.** Tu diseño usa transacciones multi-documento de MongoDB para las reservas, y las justifica contra el update condicional simple que usan otros grupos (un documento, un `$gte`). A nivel de diseño: en qué se diferencia la garantía de una transacción de 4 documentos de la de 4 updates condicionales en serie con compensación manual, y qué riesgo introduce cada una (write conflict y reintento vs semidescontar y compensar). ¿Cuándo un sistema de esta escala debería **preferir** los updates condicionales con compensación y renunciar a las transacciones (p. ej. por particionamiento/sharding, donde las transacciones cruzan shards), y qué partes de tu diseño sobrevivirían a ese cambio sin tocar el orquestador?

*(Respuestas esperadas en el apéndice.)*

---

## Apéndice — Respuestas esperadas

### A.1 Dónde debe estar el pivote en una pasarela real

- **El pivote es el momento en que la venta se vuelve irreversible desde el punto de vista del cliente y del negocio: la reserva queda confirmada como venta definitiva.** La lógica esperable: los pasos antes del pivote son todos **reversibles con efectos limpios** (la reserva se libera y el stock vuelve; la autorización se reversa sin haber cobrado); los pasos después del pivote son **obligaciones hacia el cliente y hacia la contabilidad** (entregar entradas, cobrar, registrar historial). Deshacerlos ya no es "cancelar una operación" sino "des-hacer una venta": implica devolver dinero, notificar, y dejar rastro contable.
- **Riesgo asummído en cada lado:** antes del pivote, el riesgo es *operativo* (stock y retención mal gestionados) — se corrige sin hablar de dinero cobrado. Después del pivote, el riesgo es *financiero y reputacional*: cobrar y no entregar, o entregar y no poder cobrar. Por eso después del pivote solo se reintenta (la venta ya está comprometida), y el recuperador resuelve lo pendiente en vez de deshacer.
- **Si el pivote estuviera en `PaymentProcessor`:** una compra con autorización aprobada quedaría "no deshacible" antes de asegurar el stock confirmado — una caída de Catálogo justo después dejaría a un cliente con una retención activa y sin entrada, obligando a reversar como compensación de algo que el diseño ya declaró irreversible (mezcla de mundos). Si estuviera en `PaymentCapturer`: la compra quedaría reversible *después* de haber cobrado — el peor caso, porque la compensación sería un reembolso (dinero saliendo de la cuenta dos veces, fechas de liquidación, posible disputa).
- **Con pasarela real:** habría que agregar (a) **expiración de la autorización** (las pasarelas retienen ~7 días; si el cobro reintentado supera la ventana, la captura falla y el flujo necesita una re-autorización o un nuevo intento de compra — ese es el caso que hoy no existe); (b) reversa parcial parcialmente cobrada (captura por un monto menor si la pasarela lo permite); (c) tratamiento de 3DS/SCA: el "autorizar" puede exigir interacción del cliente, y entonces la autorización ya no es un paso backend transparente; (d) conciliación diaria con la pasarela (el recuperador hablaría de *levantar* retenciones expiradas y de cobros no aplicados). Las nuevas compensaciones que aparecen: `VOID` de autorización expirada, `REFUND` de captura ya liquidada (hoy impensable porque el pivote lo impide) y la re-emisión del pedido con una nueva autorización si la original expiró.

### A.2 Transacción multi-documento vs updates condicionales con compensación

- **La transacción da atomicidad y aislamiento *conjuntos* sobre 4 documentos:** o los 4 descuentos existen, o ninguno. No existe el estado "2 descontados y 2 no" **visible** para nadie: MongoDB bloquea las escrituras conflictivas y una de las transacciones aborta. La corrección no depende de que un orquestador reaccione bien ante el estado intermedio.
- **Los 4 updates condicionales en serie** son atómicos *individualmente* pero el grupo no: tras el ítem 2 fallar, el ítem 1 ya descontó y la corrección es una **compensación manual del propio servicio** (`revertir(aplicados)`), que es best-effort: si el proceso muere entre el fallo y la reversión, el stock queda semidescontado, y la reconciliación pasa a depender de datos persistidos (reserva con los ítems aplicados) o de un job. Es el patrón que varios grupos del curso implementaron correctamente pero con deuda de recuperación.
- **Riesgos comparados:** la transacción introduce *write conflicts* y aborts (carga de reintentos, latencia en colisión, y el requisito duro de replica set); la compensación introduce el riesgo de **consistencia intermedia persistida** (semidescontos visibles para otras compras durante la ventana, y la obligación de tener recuperación). En ambos casos el resultado final puede ser correcto; la diferencia es cuándo se ve el estado intermedio y quién garantiza el regreso: el motor (transacción) o el código (compensación).
- **Cuándo renunciar a las transacciones:** con **sharding/particionamiento** (transacciones entre shards son caras y con más fallbacks), con cargas donde la colisión de escritura sobre el mismo documento sea frecuente (los aborts concentran la contención en vez de repartirla), o con motores sin transacciones (DynamoDB tiene TransactWriteItems pero con límites; Cassandra no las tiene — de ahí el LWT de otros grupos). La respuesta fina: si la garantía del negocio se puede re-expresar como "un documento = una unidad atómica" (stock por producto), el update condicional es más barato y escala mejor, y la transacción solo se justifica cuando el invariante cruza documentos ("los 4 ítems del pedido, juntos o ninguno").
- **Qué sobrevive sin tocar el orquestador:** casi todo el contrato — el orquestador ya trata la reserva como una **llamada idempotente por orderId que termina en 200, 409 o 503**, y reintenta ante 503. Cambiar la implementación interna de `ReservationService` (transacción → updates condicionales + lápida + compensación con registro de aplicados) no cambia el contrato: el orquestador sigue viendo éxito, sin stock, o transitorio. Eso es exactamente la ventaja de haber puesto la decisión de stock detrás de una interfaz: el pivot de la SAGA, el recuperador y la idempotencia por orderId sobreviven intactos.
