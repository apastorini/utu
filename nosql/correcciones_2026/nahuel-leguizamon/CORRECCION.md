# Corrección — Tarea 2 NoSQL 2026

## Datos del estudiante

- **Estudiante:** Nahuel Leguizamón
- **Repositorio:** https://github.com/Nahuellx7/shopexpress-nosql
- **Proyecto:** ShopExpress — 3 microservicios FastAPI con MongoDB (usuarios y pedidos) y **Redis como base principal del catálogo e inventario**, SAGA orquestada y Chain of Responsibility
- **Commits:** 3 (30/10 y 01/11 para el código, 11/11 la presentación)
- **Tamaño:** 3 servicios completos, colección Postman con 13 endpoints, Swagger por servicio, consigna PDF versionada en el repo

**NOTA: 8.5 / 12**

---

## Resumen de la entrega

| Servicio | Puerto | Base | Rol |
|---|---|---|---|
| `servicio-usuarios` | 8080 | MongoDB (colección `usuarios`) | Perfil con direcciones embebidas; documento **nunca** se guarda en claro |
| `servicio-catalogo` | 8081 | **Redis** (productos, stock, reservas) | Ficha de producto, reservas con estados `ACTIVA/CONFIRMADA/LIBERADA` |
| `servicio-pedidos` | 8082 | MongoDB | CoR (datos/stock/pago) + SAGA (reservar → pagar → guardar → confirmar) |

El README es claro y ordenado, con diagramas mermaid de arquitectura, SAGA y cadena; la colección Postman cubre el camino feliz y los dos casos de falla (stock insuficiente, pago rechazado con `RECHAZAR_TEST`); privacidad de datos implementada con criterio.

## Criterios evaluados

| Criterio | Evaluación |
|---|---|
| Elección de bases / justificación | 6/10 — La separación Mongo/Redis es razonable en abstracto, pero justificar el catálogo completo (ficha + stock + reservas) en Redis con "el stock puede tolerar leves desactualizaciones" confunde la lectura con la **escritura**: el stock no se tolera desactualizado cuando decide una venta. Y Redis como única fuente de verdad sin persistencia (el compose no le monta volumen) hace que los productos se pierdan con un reinicio |
| Anti-sobreventa (consistencia en la reserva) | 4/10 — **Punto crítico:** la reserva hace *read-modify-write* en Python (`GET` producto → chequear stock → `SET` producto). Sin `WATCH/MULTI`, ni Lua, ni `DECRBY` condicional. Dos pedidos concurrentes pueden leer el mismo stock y descontarlo dos veces: **doble venta posible**, exactamente el riesgo central que la tarea pide evitar. La idempotencia de reserva (GET-then-return) también tiene carrera |
| SAGA / compensaciones | 8/10 — Cuatro pasos con compensaciones definidas por punto de falla (pago → liberar; guardar → liberar + revertir; confirmar → liberar + revertir + eliminar). Correcto y legible, pero: cada `catch` repite a mano su lista de compensaciones (en vez de un solo compensador LIFO con pila), **no se persiste el avance de la SAGA** (si el servicio muere a mitad, las reservas en Redis quedan huérfanas para siempre — sin TTL), y las compensaciones fallidas se tragan con `pass` sin registro |
| Chain of Responsibility | 8/10 — Tres manejadores con contrato claro y respuesta dict; el stock se valida por HTTP contra el catálogo. Debilidad: la validación de stock consulta el stock **del propio almacén que va a vender** (no hay separación lectura/decisión), y la cadena no marca el pedido antes de empezar la SAGA (no queda rastro de un pedido rechazado) |
| Modelado de datos | 8/10 — Embebido/referencia bien resuelto en usuarios y pedidos; estados de reserva bien definidos. Debilidades: reserva_id derivado de `pedido+producto` (bien), pero las reservas no tienen TTL ni limpieza; el `total` y el `precio_unitario` vienen del cliente en el request (el backend no los calcula — riesgo de precio manipulado); `pedido_id` lo provee el cliente |
| Privacidad | 10/10 — La implementación más correcta posible en un campo: el documento real **nunca** se guarda (ni en claro ni cifrado): se guarda el enmascarado + HMAC-SHA256 con clave de entorno para verificar unicidad, y el hash se quita de las respuestas. Es minimización de datos verdadera (mejor que cifrar), con el detalle de que la clave default viene en el compose |
| Despliegue | 5/10 — Compose funcional pero sin healthchecks (los servicios esperan a las bases por `depends_on` simple), Redis **sin volumen** (pérdida total del catálogo al reiniciar), sin `.env.example` para la clave HMAC documentada |
| Pruebas | 4/10 — Solo la colección Postman (13 requests, sin aserciones de estado documentadas) y Swagger. No hay tests automatizados, ni script de concurrencia, ni evidencia de escenarios ejecutados documentada en el README (los otros grupos documentan resultados reales) |
| Trazabilidad / repositorio | 6/10 — 3 commits con mensajes descriptivos, consigna versionada, presentación incluida. Sin registro de uso de IA y sin secciones de limitaciones conocidas (el README no declara ninguna limitación, que es justamente donde la entrega tiene las más importantes) |

---

## Cosas buenas del proyecto

1. **Privacidad de datos impecable en el campo que importaba:** el número de documento no se persiste ni en claro ni cifrado — se guarda el enmascarado (`*****678`) y un HMAC con clave de entorno para la unicidad, y el hash se elimina de toda respuesta. Minimización de datos de verdad (la mejor respuesta al riesgo del campo documento de todas las entregas, junto con la de Felipe).
2. **Estructura y legibilidad del proyecto:** tres servicios con la misma forma (app/main.py, models.py, database.py), separación limpia de responsabilidades, README bien diagramado y consigna versionada.
3. **La SAGA está bien contada y bien dibujada:** pasos y compensaciones por punto de falla en diagrama y tabla, estados de reserva (`ACTIVA/CONFIRMADA/LIBERADA`) con reingreso idempotente en confirmar/liberar, y la distinción correcta entre rechazo (cadena, sin efectos) y compensación (SAGA, con efectos que deshacer).
4. **Diseño de reserva idempotente en la forma:** `reserva_id = res_{pedido_id}_{producto_id}` hace que reintentar la misma reserva del mismo pedido devuelva la existente — la idea correcta, solo falta hacerla atómica.
5. **Swagger automático en los tres servicios** y colección Postman con el flujo de pruebas pensado (feliz, sin stock, pago rechazado).

## Oportunidades de mejora (en orden de impacto)

1. **Hacer atómica la reserva — es la corrección más importante.** Con Redis, la herramienta nativa es un script **Lua** (chequear stock, `DECRBY`, crear la reserva en una ejecución indivisible — Redis ejecuta scripts de a uno) o `WATCH/MULTI/EXEC`. Con eso, dos compras concurrentes de la última unidad producen exactamente una venta y un 409. Es el mismo rol que el CAS de Cassandra, el conditional write de DynamoDB y el `$gte` de MongoDB que usaron los otros grupos.
2. **Persistencia y vida de las reservas:** montar volumen para Redis (o mover productos/reservas a MongoDB y dejar Redis solo como caché, como la mayoría de los grupos), y dar TTL a las reservas `ACTIVA` para que una SAGA muerta no retenga stock para siempre.
3. **Persistir el avance de la SAGA:** guardar el pedido `PENDIENTE`/`PROCESANDO` antes de reservar, con el paso en curso y la lista de compensaciones pendientes; hoy un crash a mitad deja reservas huérfanas y ningún rastro del pedido.
4. **Precio y total calculados por el backend:** hoy `total` y `precio_unitario` llegan del cliente. El precio debe venir del catálogo en la validación, y el total calcularse server-side.
5. **Compensaciones con registro:** reemplazar los `pass` por log + estado, y centralizar en un compensador LIFO (la pila de compensables que usan los demás grupos) para no repetir la lista en cada catch.
6. **Healthchecks y dependencias condicionales** en el compose; `KEYS` reemplazado por `SCAN` (bloquea Redis con muchos datos).
7. **Tests automatizados y evidencia:** un pytest de integración con dos compras simultáneas sobre stock 1 documentaría (o revelaría) la carrera de la reserva; declarar limitaciones conocidas en el README.

---

## Dos preguntas macro para el estudiante

1. **¿Dónde vive el stock y quién garantiza la venta?** Elegiste Redis como base del catálogo (ficha + stock + reservas) con el argumento de "lectura ultra rápida" y que "el stock puede tolerar leves desactualizaciones". Distinción pedida: esa tolerancia aplica a la **lectura** (mostrar la ficha), pero en la **reserva** el stock no se tolera desactualizado: la decisión de venta necesita atomicidad. Explicá qué pasa exactamente si dos pedidos concurrentes reservan la última unidad de un producto con tu implementación actual (dos `GET` → dos `SET`), y qué mecanismo de Redis (script Lua, `WATCH/MULTI`, `DECRBY` condicional) usarías para cerrar esa ventana — y por qué, con esa corrección, la elección de Redis se vuelve defendible o si preferirías mover el stock a MongoDB y dejar Redis como caché (justificando el trade-off con los grupos que tomaron cada camino).
2. **¿Qué pasa si el servicio de pedidos se cae a mitad de una SAGA?** Tu SAGA no persiste su avance: las reservas quedaron `ACTIVA` en Redis, el pago quedó aplicado en memoria y el pedido no llegó a guardarse. Pensá el escenario end-to-end: qué queda en cada base, quién lo detecta y cuándo, y qué mecanismo mínimo agregarías (persistir el pedido `PROCESANDO` antes de reservar + TTL en las reservas + un recuperador al arrancar) para que el sistema se recupere solo. Comparalo con cómo lo resuelven en producción los sistemas con pivote: qué pasos de tu SAGA son reversibles con efectos limpios y cuál es el momento a partir del cual solo corresponde reintentar y nunca deshacer.

*(Respuestas esperadas en el apéndice.)*

---

## Apéndice — Respuestas esperadas

### A.1 La carrera de la reserva y las opciones de atomicidad en Redis

- **Qué pasa hoy:** `crear_reserva` lee el producto (`GET`), chequea `stock >= cantidad` en Python, descuenta en memoria y escribe (`SET`). Dos requests concurrentes pueden ambos leer `stock = 1`, ambos pasar el chequeo y ambos escribir `stock = 0` con su reserva creada: **dos ventas de una unidad**. Ningún mecanismo de Redis serializa ese patrón porque son tres comandos separados; el chequeo en Python no vale nada sin aislamiento entre lectura y escritura.
- **Script Lua (la solución canónica):** una sola función que reciba `producto_id`, `cantidad` y `reserva_id`, que haga `HGETALL`/`GET`, verifique el stock, haga `DECRBY`, y `SET` la reserva — **en una única ejecución** (Redis no intercala scripts; es su unidad de atomicidad, igual que el `UpdateItem` condicional de DynamoDB o el `$gte` de MongoDB en los otros grupos). Con eso, la segunda reserva concurrente ve el stock ya decrementado y sale con 409. Bonus idempotencia: dentro del mismo script, `EXISTS reserva:{id}` antes de tocar nada convierte el reintento en un no-op seguro (cerrando también la carrera del GET-then-return actual).
- **`WATCH/MULTI/EXEC`:** transacción optimista — se mira el producto, se arma la transacción, y si otro cliente modificó la clave en el medio, `EXEC` devuelve nil y se relee/reintenta. Correcta pero con reintento manual en el cliente y más sensible a contención que el script.
- **¿Redis se defiende como base del catálogo?** Con script Lua + AOF/persistencia + volumen, sí es defendible para esta escala (latencia y TTL nativos para reservas); el trade-off honesto es que el catálogo deja de ser descartable y pasa a necesitar backup. La alternativa (la que usan la mayoría de los grupos): stock en MongoDB con update condicional (`$gte`), Redis solo como caché de lecturas con TTL e invalidación. El criterio para decidir: si la fuente de verdad necesita durabilidad fuerte y consultas por más campos que la clave, va a MongoDB; si el patrón es exclusivamente clave-valor y se acepta reconstruir desde el cliente ante un desastre, Redis con persistencia alcanza.

### A.2 Recuperación de una SAGA interrumpida

- **Estado residual en el crash actual:** reservas `ACTIVA` en Redis sin TTL (stock retenido indefinidamente), pago aplicado solo en memoria del proceso muerto (no persistido), y **ningún documento del pedido** (se guarda recién en el paso 3): el sistema ni siquiera sabe que existió. El fallo es silencioso: nadie lo detecta salvo que el stock de un producto "no cuadre" a mano.
- **Mecanismo mínimo esperado:** (1) persistir el pedido en `PROCESANDO` **antes** de reservar (con `pedido_id` generado por el servidor y el paso en curso — la bitácora que usan los otros grupos), (2) reponer compensaciones pendientes en ese documento (pila LIFO), (3) TTL en las reservas `ACTIVA` de Redis como red de seguridad (que la retención caduque sola), y (4) un recuperador que al arrancar (o periódico) tome los pedidos `PROCESANDO` con lease/lock vencido y los complete (paso a paso, idempotente) o los compense en orden inverso.
- **El pivote:** los pasos anteriores a la confirmación de reservas son reversibles con efectos limpios (liberar reserva devuelve stock; el pago simulado no persiste nada). A partir de la confirmación de reservas y del pedido guardado `APROBADO`, la venta existe para el negocio: deshacer ya no es cancelar una operación sino des-hacer una venta (devolver dinero, notificar) — desde ahí solo se reintenta lo faltante. Esa frontera es la que los mejores grupos del curso implementan como paso pivote y que esta entrega todavía no marca.
