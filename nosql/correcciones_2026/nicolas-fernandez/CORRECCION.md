# Corrección — Tarea 2 NoSQL 2026

## Datos del estudiante

- **Estudiante:** Nicolás Fernández
- **Repositorio:** https://github.com/fernic777/NoSql-Nicolas-Fernandez (rama `tarea-2-shopexpress`)
- **Proyecto:** ShopExpress — 3 microservicios FastAPI con **un contenedor MongoDB por servicio** (database per service real) + Redis cache-aside protegido, SAGA orquestada y Chain of Responsibility
- **Commits:** 6 en la rama de la tarea (también de un solo día, pero granulares y descriptivos), registro de prompts de IA con 10 entradas
- **Tamaño:** 3 servicios completos, colección Postman asertada (19 requests), scripts de prueba PowerShell con resultados ejecutados y documentados, presentación de defensa

**NOTA: 11 / 12**

---

## Resumen de la entrega

| Servicio | Puerto | Base | Redis |
|---|---|---|---|
| `usuarios-service` | 8001 | Contenedor `mongo-usuarios` propio | DB 0, prefijo `usuario:` |
| `catalogo-service` | 8002 | Contenedor `mongo-catalogo` propio | DB 1, prefijo `producto:` |
| `pedidos-service` | 8003 | Contenedor `mongo-pedidos` propio | No usa |

Diferencia distintiva frente al resto del curso: la separación de datos es **física** (tres MongoDB distintos, cada uno con usuario/contraseña propios vía `.env`), no solo lógica. Redis con `requirepass` y **sin puertos publicados**; las tres bases tampoco exponen puertos. `writeConcern` majority configurado, dinero con `Decimal128`, decisiones CAP separadas por operación, sección de limitaciones de las más honestas del curso, y tablas de escenarios ejecutados con resultados reales.

## Criterios evaluados

| Criterio | Evaluación |
|---|---|
| Justificación NoSQL / CAP | 10/10 — Elección por agregado natural (usuario, pedido) + atomicidad documental para stock; CAP por operación (AP lecturas con caché / CP stock y pedidos), y la observación de alcance clave: "con un único nodo, `writeConcern majority` no aporta garantías adicionales" — pocos estudiantes enuncian eso |
| Aislamiento de datos | 10/10 — Database per service **física**: contenedores, credenciales y volúmenes separados; credenciales por `.env`, Redis sin puertos publicados y con contraseña. El aislamiento operativo más riguroso de las entregas |
| Anti-sobreventa | 10/10 — `find_one_and_update` con `_id` + `stock >= cantidad` (verificado en el código) y decisión de stock **solo** en la reserva atómica: la lectura del catálogo puede venir de caché y no decide — principio "el stock que se muestra no es el que decide" bien articulado |
| SAGA / compensaciones | 9/10 — Orquestada con CoR de 6 manejadores y contexto compartido; compensaciones LIFO (liberar ítems reservados), registro de cada paso en `historial` del pedido, estados PENDIENTE/CONFIRMADO/CANCELADO con mapeo explícito al `PROCESANDO` del enunciado. Sin recuperación al arrancar ni reintento de compensaciones (declarado) |
| Modelado de datos | 10/10 — Embebido/referencia/snapshot decidido con motivo por fila; `precio_unitario` como foto del momento; historial **por referencia** (el usuario no copia pedidos; los consulta a Pedidos por HTTP, sin ciclo de arranque) |
| Dinero | 10/10 — `Decimal` de 2 decimales → `Decimal128` en Mongo; validación de escala (422); única conversión a float declarada y en la serialización de salida |
| Caché | 9/10 — Cache-aside con TTL, `X-Cache` HIT/MISS, invalidación al cambiar stock, 404 no cacheable, degradación elegante si Redis falla. Falta el caso "lectura concurrente re-guarda valor viejo tras invalidación" (lo reconoce) |
| Privacidad | 9/10 — Export con HMAC-SHA256 estable (`HMAC_SECRET`), sin nombre/apellido, ciudades solamente; honesto en llamarlo **seudonimización, no anonimización** (contraste con otros grupos que lo venden como anónimo). Sin autenticación (declarado) |
| Pruebas | 8/10 — Escenarios ejecutados y documentados con resultados (concurrencia 1/10 y 5/20 reservas, extremo a extremo 1/10 y 3/12 pedidos, catálogo detenido → 503), Postman asertada, scripts de limpieza quirúrgicos. Pero son scripts, no suite automatizada (pytest/Testcontainers) y no hay evidencia versionada en el repo |
| Trazabilidad / proceso | 9/10 — `REGISTRO_PROMPTS_IA.md` con 10 entradas distinguiendo prompts **reconstruidos** de literales (criterio de honestidad correcto); commits granulares; README con índice y secciones numeradas |

---

## Cosas buenas del proyecto

1. **Database per service llevada a la práctica de verdad.** Mientras los demás grupos comparten un Mongo con bases lógicas, Nicolás separa contenedores, credenciales y volúmenes, y además protege todo: Redis con contraseña y sin puertos publicados, credenciales por `.env`, `authSource=admin`. Es la postura de seguridad y aislamiento más completa de las 6 entregas.
2. **Honestidad técnica sobresaliente.** La sección de limitaciones enuncia 11 limitaciones con su consecuencia y su mejora (pendientes al caer a mitad de saga, compensaciones sin reintento, timeout en reserva con posible fuga de stock, reintento del cliente duplica pedidos, export sin autenticación, caché con carrera de invalidación). Y la observación de que `writeConcern majority` no aporta nada en un nodo único es el tipo de matiz que distingue un diseño entendido de uno copiado.
3. **La decisión de stock en un solo lugar.** La lectura del catálogo (posiblemente de caché) valida existencia y toma precio, pero **no** decide stock: la única autoridad es la reserva atómica. Evita tanto rechazar pedidos por dato viejo como aceptar sin stock real.
4. **Dinero exacto de punta a punta:** `Decimal` validado (422 ante 3 decimales) → `Decimal128` en Mongo → snapshot del precio por ítem. Sin `float` en el camino de escritura (el único float es la serialización de salida, declarado).
5. **Evidencia de pruebas ejecutadas y documentada:** tablas de resultados concretos (stock final 0 tras 10 reservas concurrentes sobre stock 1; catálogo detenido → 503 con pedido CANCELADO en la base; TTL expirado a los 62 s) — no tests prometidos sino tests corridos, con la salvedad honesta de que la simultaneidad con `Start-Job` es aproximada.
6. **Historial de compras sin duplicar datos:** el usuario no guarda pedidos; los consulta a Pedidos por HTTP en runtime (sin `depends_on`, evitando ciclo de arranque) — decisión coherente con la propiedad de datos, con el trade-off de dependencia runtime reconocido.
7. **Registro de IA con criterio:** distingue prompts reconstruidos de literales, alineado con la regla de no inventar textuales.

## Oportunidades de mejora

1. **Suite de pruebas automatizada:** los scripts PowerShell y Postman demuestran el sistema, pero no son ejecutables en CI ni repetibles con un comando; pytest (o Testcontainers) convertiría esa evidencia en regresión. El README mismo sugiere redirigir salidas a `pruebas/evidencia` — versionarlas sería el paso siguiente.
2. **Idempotencia de `POST /api/pedidos`** y **reconciliación de PENDIENTE al arrancar**: ambas son las dos limitaciones con mayor impacto productivo y están declaradas pero no implementadas (otros grupos cerraron la primera).
3. **Tres contenedores MongoDB tienen costo operativo:** backups ×3, actualizaciones ×3, memoria ×3; en la escala de la tarea se justifica por pureza del patrón, pero conviene poder argumentar cuándo pasaría a instancias compartidas o a un clúster.
4. **Réplicas ausentes:** con sets de réplicas, el `majority` ya configurado pasaría a significar algo y las lecturas `secondaryPreferred` (mencionadas en el README del marco) serían reales.
5. **Opcionales sin implementar** (Event Sourcing/CQRS descritos, seudonimización sí implementada): correcto el alcance, aunque eran diferenciadores.

---

## Dos preguntas macro para el estudiante

1. **Aislamiento de datos vs costo operativo.** Elegiste la forma más pura de database per service: tres contenedores MongoDB independientes con credenciales propias, mientras otros grupos comparten una instancia con bases lógicas. En qué escenarios concretos esa separación física **paga** (y cuáles son las señales de que ya no paga): pensá en backups, actualizaciones, memoria, escalado y fallas compartidas. ¿A partir de qué señal operativa pasarías a compartido — o al revés, a un clúster de réplicas por servicio — y por qué ninguna de las dos opciones intermedias (bases lógicas en un Mongo, o réplicas sin separar) te pareció el punto dulce de esta tarea?
2. **El lugar de la consistencia en el sistema.** Tu arquitectura reparte la responsabilidad de consistencia en tres lugares distintos: la reserva atómica del catálogo (CP), el caché de lecturas (AP, con TTL) y la SAGA que persiste cada transición del pedido. En producción, cuál de tus tres componentes es el más probable punto de falla silenciosa (el que produce pérdidas sin que nadie lo note en el momento), y por qué la consistencia eventual del caché es aceptable para mostrar un producto pero no lo sería en el camino de la compra. Si tuvieras que invertir un mes de trabajo en un solo mecanismo de confiabilidad (idempotencia de pedidos, reconciliación de PENDIENTE, o reintento de compensaciones), cuál elegís y en qué orden los tres.

*(Respuestas esperadas en el apéndice.)*

---

## Apéndice — Respuestas esperadas

### A.1 Cuándo paga la separación física de las bases

**Paga cuando los servicios tienen perfiles de carga, ciclo de vida o riesgo distintos:**
- **Falla aislada:** con instancias separadas, un índice que reconstruye, un upgrade de versión o un OOM en `mongo-pedidos` no tumba las lecturas de usuarios ni catálogo. Con instancia compartida, todo comparte el punto de falla (y el `mem_limit`).
- **Escalado y tuning independientes:** pedidos probablemente crece más rápido y necesita working set distinto que usuarios; separado se dimensiona por servicio. Los grupos que compartieron instancia se vieron obligados a negociar `mem_limit` únicos.
- **Seguridad y cumplimiento:** credenciales distintas por servicio implican que comprometer un servicio no da acceso al resto de las bases — el resto del sistema solo ve UUIDs.
- **Señales de que ya no paga:** tres contenedores = tres backups, tres upgrades, tres conjuntos de alarmas y ~3× la memoria base. En equipos chicos con datos homogéneos y bajo volumen, ese costo operativo no se justifica. Las señales de cambio serían: (a) costos operativos comiendo más tiempo que las funcionalidades, (b) cargas suficientemente homogéneas, (c) necesidad de reports/analítica que crucen datos de los tres (con separación física, la analítica cruza se vuelve más cara).
- **Por qué ninguna opción intermedia en esta tarea:** bases lógicas en un Mongo solo resuelve el costo, no el aislamiento de credenciales ni de fallas — y la tarea pedía mostrar el patrón; réplicas por servicio resuelven la alta disponibilidad pero agravan el costo (3 replica sets) — y con `majority` ya configurado, la mejora natural en producción es **primero** replica sets, **después** evaluar consolidación. El punto dulce de la respuesta: separar por dominio de falla y por dueño del dato, no por comodidad.

### A.2 Dónde vive el riesgo silencioso y qué mecanismo priorizar

**El más probable punto de falla silenciosa: las compensaciones sin reintento.** El argumento esperable:
- La reserva atómica no falla silenciosamente: si el stock no alcanza, responde 409 y nadie compra de más — el error es **visible en la respuesta**.
- El caché tampoco: la consistencia eventual que introduce es visible y acotada por TTL, y el diseño ya toma la decisión de venta fuera del caché.
- Las **compensaciones sin reintento** en cambio son silenciosas: si el catálogo está caído en el instante del liberar, el pedido queda CANCELADO pero el stock queda **retido para siempre** — pérdida de inventario sin error en la cara del cliente ni alerta por defecto. Ídem el timeout de `/reservar` (la reserva pudo aplicarse y el pedido la trata como no reservada: fuga de stock). Son los dos casos donde el sistema dice "cancelado" y el mundo real quedó a medio camino.
- **Por qué el caché eventual es aceptable en el producto y no en la compra:** un precio/stock desactualizado en pantalla genera fricción tolerable (el usuario ve "quedan 3" y al comprar recibe 409); el sistema degrada a un rechazo correcto. En la compra, un dato vencido que **decidiera** la venta produciría doble venta — por eso el diseño separa lectura (AP) de decisión (CP), y esa separación es la que hace tolerable el TTL.
- **Orden de prioridad del mes de trabajo:** 1º **reintento de compensaciones** (o equivalente: marcar el pedido con `compensacion_pendiente` y un worker que reintente) — porque es el que retiene stock sin rastro para el usuario; 2º **idempotencia de pedidos** (un reintento de cliente hoy crea dos cobros — riesgo directo de dinero); 3º **reconciliación de PENDIENTE** al arrancar (es el caso más raro: requiere que el proceso muera exactamente a mitad de la SAGA, y al reiniciar puede resolverse con el mismo mecanismo de reintento del punto 1). La justificación del orden es por frecuencia × impacto: compensaciones fallidas y reintentos de cliente son frecuentes; el crash a mitad de SAGA es raro.
