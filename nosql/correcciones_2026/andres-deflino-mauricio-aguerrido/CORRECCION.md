# Corrección — Tarea 2 NoSQL 2026

## Datos del grupo

- **Estudiantes:** Andrés Deflino (andelfino) · Mauricio Aguerrido
- **Repositorio:** https://github.com/andelfino/eventflow.git
- **Proyecto:** EventFlow — plataforma de gestión de eventos con microservicios y polyglot persistence (MongoDB + Cassandra)
- **Commits:** 34 (contribución visible de ambos integrantes: Andrés septiembre, Mauricio octubre–noviembre)
- **Tamaño:** ~5.200 líneas de código principal + ~2.570 líneas de tests en los 3 servicios Java

**NOTA: 12 / 12**

---

## Resumen de la entrega

Sistema de 3 microservicios Spring Boot:

| Servicio | Puerto | Base | Rol |
|---|---|---|---|
| `usuarios-service` | 8081 | MongoDB 8.0 (db `eventflow_usuarios`) | Perfil + historial de compras embebido |
| `eventos-service` | 8082 | Cassandra 5.0 (keyspace `eventflow_eventos`) | Dueño autoritativo del stock |
| `reservas-pagos-service` | 8080 | MongoDB 8.0 (db `eventflow_reservas`) | Orquestador SAGA + pago simulado |

Todo levanta con `docker compose up --build`, con healthchecks, orden de arranque por condición (`service_healthy`, `service_completed_successfully`) y límites de memoria/CPU explícitos. Incluye además: el punto opcional 4 (Event Sourcing / CQRS) y el opcional 5 (privacidad de datos) con exportación anonimizada **implementada**, más plan JMeter con resultados versionados y Swagger OpenAPI por servicio.

---

## Criterios evaluados

| Criterio | Evaluación |
|---|---|
| Modelado NoSQL | 10/10 — Justificación por patrones de acceso real, embedding vs referencia decidido caso por caso (historial embebido, Pago embebido 0..1, referencias entre servicios) y con contraejemplos de cuándo NO conviene |
| Consistencia y concurrencia | 10/10 — Stock protegido con LWT/CAS de Cassandra (`UPDATE ... IF entradas_disponibles = ?`) con reintentos (MAX_INTENTOS=3); trade-off CAP explicado por operación, no un CAP único para todo |
| SAGA / transacciones distribuidas | 10/10 — SAGA orquestada con estados (`INICIADA → STOCK_RESERVADO → CONFIRMADA`, más `FALLIDA` y `CANCELADA_COMPENSADA`); compensaciones en orden inverso; idempotencia de historial por `reservaId` con `$push` condicional atómico |
| Operaciones CRUD y MongoDB | 10/10 — Updates atómicos con `MongoTemplate` (`$push` filtrado, `$pull`) en vez de read-modify-write, que es el error típico en estas entregas. Aquí no ocurrió |
| Despliegue / Docker | 10/10 — Compose con seeds de Cassandra (`cassandra-init`), healthchecks, límites de recursos, volúmenes |
| Pruebas | 9/10 — ~2.570 líneas de tests MVC/service/cliente/chain, incluido test del orden de la cadena. Falta integración end-to-end real contra Mongo/Cassandra en el pipeline |
| Documentación | 10/10 — Arquitectura dividida en 9 documentos, diagramas mermaid, limitaciones honestas, Swagger, Javadoc completo y protocolo de trazabilidad de IA con 21 prompts registrados por integrante |
| Extras / opcionales | 10/10 — Exportación anonimizada implementada (UUID efímero, sin re-identificación, riesgo residual reconocido), diseño de CSFLE/HMAC, Event Sourcing+CQRS con comparación honesta contra su solución actual, medición JMeter reproducible con 3 ejecuciones documentadas |

**Puntos de honestidad técnica muy valorables:** las limitaciones están declaradas por escrito (sin idempotency key en `POST /reservar`, Cassandra de 1 nodo con RF=1, sin TLS, endpoints internos sin autenticación, sin retry durable de compensaciones). No se disfraza nada; la ejecución de JMeter con 11 errores y agotamiento de reintentos CAS (2026-09-27) queda versionada y analizada en lugar de ocultarse.

---

## Cosas buenas del proyecto

1. **Elección de base por patrón de acceso, no por moda.** Cada servicio justifica por qué Mongo o Cassandra. La tabla de embedding vs referencias con el motivo y el contraejemplo es de nivel profesional.
2. **El stock se maneja como debe:** LWT/CAS sobre el valor leído, liberación que nunca supera el aforo (con `Math.addExact` para overflow), y prueba concurrente real descrita (aforo 1, dos requests simultáneos → 1 gana, otro 409).
3. **`registrarCompra` idempotente:** combina el filtro `historialCompras.reservaId != X` en el mismo update atómico que el `$push`. Es exactamente cómo se hace en producción.
4. **SAGA bien diferenciada del Chain of Responsibility:** explican que la cadena organiza pasos y la SAGA coordina estado distribuido y compensaciones. La compensación degradada (si falla quitar del historial, libera stock igual y deja `FALLIDA` pero con stock recuperado) muestra criterio de ingeniería: priorizan no retener entradas.
5. **Trazabilidad de IA ejemplar:** protocolo, tipos de uso (ANÁLISIS/IMPLEMENTACIÓN/VERIFICACIÓN/DOCUMENTACIÓN), nombres de archivos con fecha y autor, regla de no reconstruir prompts inventados y de no registrar verificaciones que no ocurrieron.
6. **JMeter con evidencia reproducible:** plan `.jmx`, `results.jtl` y reporte HTML versionados, verificación post-carga (stock final 50 = 100 − 50, historial sin duplicados ni faltantes).

---

## Oportunidades de mejora

1. **Idempotencia de `POST /api/reservar`:** hoy un reintento del cliente puede crear varias reservas. Una `idempotency-key` (o índice único en MongoDB) cerraría ese hueco, que es la limitación más importante de las declaradas.
2. **Endpoints internos sin autenticación:** `stock/reservar`, `stock/liberar` y `/compras` aceptan llamadas de cualquiera en el puerto publicado al host. Bastaría con separarlos de la publicación del puerto o un token de servicio, y queda cubierto.
3. **Falta de prueba de integración real:** los tests usan mocks. Con Testcontainers (MongoDB + Cassandra) se probaría de punta a punta la SAGA y el LWT en CI sin cambiar nada del código.
4. **MongoDB standalone:** un solo nodo sin replica set (lo nombran ellos mismos para change streams). Mencionar replica set de 2 nodos + arbiter o 3 nodos en una próxima iteración fortalecería la parte de alta disponibilidad vista en clase.
5. **Estados SAGA como historial:** la reserva sobrescribe su estado (`INICIADA → ...`). Agregar un array de transiciones con timestamp dentro del documento sería una mini-auditoría barata, y conecta con el Event Sourcing que ya diseñaron.

---

## Dos preguntas para cada estudiante

*(Ver respuestas esperadas en el apéndice al final de la corrección.)*

### Para Andrés Deflino

1. En `EventoStockService.reservar()` leen el stock, calculan el nuevo valor y aplican un CAS `IF entradas_disponibles = valorEsperado`. ¿Por qué eligieron compare-and-set sobre el valor leído en vez de una modificación atómica del tipo "restar si alcanza" en una sola sentencia CQL, y qué garantía pierde el sistema si en el futuro `MAX_INTENTOS` se agota (HTTP 503) justo cuando el stock ya había sido leído por otra reserva?
2. En el `docker-compose.yml` compartes una sola instancia de MongoDB entre `usuarios-service` y `reservas-pagos-service` (dos databases distintas). ¿Qué problemas de operación, seguridad y escalado introduce compartir ese contenedor, y cómo lo resolverías sin cambiar a dos clusters distintos?

### Para Mauricio Aguerrido

1. Agregaste el paso `RegistrarCompraHandler` a la SAGA y documentaste que cambiar el código de stock daba 503 en una corrida de JMeter por agotamiento de reintentos CAS pero no en la siguiente. Con esos datos, ¿qué hipótesis alternativas descartaste antes de atribuir la diferencia al entorno, y qué experimento harías para confirmar la causa de forma más rigurosa?
2. En la exportación anonimizada elegís UUID efímero y hash HMAC con clave solo como propuesta; explicás por qué un hash determinista simple es reversible. ¿Por qué la caracterización de `historialCompras` (eventoId + cantidad + día) podría igualmente "rehacer" a una persona, y qué criterio usarías para decidir entre k-anonimato y agregación en un caso real?

---

## Apéndice — Respuestas esperadas

> Nivel de detalle esperable en una defensa oral; sirven como guía de corrección y para pautar el debate.

### A.1 Andrés Deflino — CAS sobre valor leído vs "restar si alcanza" en una única sentencia

En Cassandra, `UPDATE ... SET stock = stock - ? WHERE evento_id = ?` también es internamente un LWT (CAS sin condición previa de valor), así que la diferencia es de control, no de mecanismo:

- Con **CAS sobre el valor leído** (`IF entradas_disponibles = valorEsperado`) el servicio puede **leer el evento completo en el mismo intento** (que exista, campo no nulo, validar aforo) y decidir con lógica de aplicación. Si no coincide, sabe *exactamente* qué pasó: otro request reservó o liberó entre lectura y escritura; relee y reintenta con datos frescos.
- Permite validar reglas de negocio ("no superar el aforo") **antes** de escribir, en vez de modelarlas dentro del CQL.
- Desventaja asumida: con CAS explícito hay más contención y por eso existe `MAX_INTENTOS = 3`.
- **Qué se pierde si se agotan los intentos:** no consistencia (nunca hay doble venta; el CAS sigue siendo correcto), sino **disponibilidad**: falla con 503 y la SAGA cancela. Trade-off CP visible: prefieren fallar rápido a bloquear. Mejora: reintento con backoff o cola duradera.

### A.2 Andrés Deflino — Un solo contenedor MongoDB para dos servicios

- **Operación:** punto único de falla para ambos; reinicio, OOM (comparten los 768 MB de `mem_limit`) o mantenimiento afecta usuarios y reservas a la vez. Upgrades acoplados.
- **Escalado:** no se puede escalar por servicio, y el monitoreo por servicio se distorsiona al medir recursos agregados.
- **Seguridad:** hoy no se definen usuarios de Mongo por database (limitación reconocida). Lo correcto es crear usuarios con roles limitados (`readWrite` solo sobre su database) para que comprometer un servicio no exponga el otro.
- **Resolución sin dos clusters:** usuarios separados + `authSource` correcto (proceso compartido, acceso disjunto). Si se busca aislamiento real de recursos, dos contenedores Mongo.

### A.3 Mauricio Aguerrido — Hipótesis y experimento para los 503 de JMeter

- *Descartado explícitamente:* el código de stock **no cambió** entre corridas (no es causa de lógica), y la corrida exitosa era la que tenía **más** carga (paso `RegistrarCompraHandler` extra), lo que hace contraintuitiva una causa de "más trabajo".
- *Otras hipótesis:* arranque en frío (JIT, caches de Mongo/Cassandra, page cache), disponibilidad real de CPU de Docker en cada momento, y mala suerte en la distribución temporal de las 50 requests (ramp-up).
- *Experimento:* 5–10 corridas por variante, mismo hardware, **warm-up previo** de las JVMs, variando threads (5/10/20); además, probar el endpoint de stock directo con JMeter (sin pasar por la SAGA). Si los 503 se correlacionan con frío y no con el paso extra → entorno. Complemento ideal: trazar cuántas veces `wasApplied()` fue `false` por request para medir contención real de CAS en vez de solo códigos HTTP.

### A.4 Mauricio Aguerrido — Re-identificación vía `historialCompras` y k-anonimato vs agregación

- *Fingerprint conductual:* aunque el usuario sea un UUID efímero, cruzar la exportación con datos externos (lista de eventos, entradas conocidas de una persona, compras de un grupo familiar, `tipoDocumento` exportado) puede igualar a una sola persona: "el que fue a tal evento con 2 entradas el día D". El propio README declara el riesgo residual.
- *k-anonimato:* a **nivel de registro**: cada fila indistinguible de k-1 filas (fechas por mes, cantidades por rangos). Útil si se necesita granularidad por persona.
- *Agregación:* a **nivel de dataset**: conteos por evento/día/cantidad; no hay filas individuales. Correcto para análisis poblacional.
- *Criterio:* ¿el análisis necesita individuos o poblaciones? Solo métricas → agregación (más simple y segura). Seguimiento longitudinal → k-anonimato con k alto (p. ej. k ≥ 5), o seudónimo HMAC que formalmente es **seudonimización** (dato personal). Default recomendado: agregación; k-anonimato solo si se necesita fila por usuario.
