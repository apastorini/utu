# Clase 04 — SQL Server: el arte de respaldar

## Objetivo
Dominar el vocabulario y la lógica de los respaldos de SQL Server: full, diferencial, log, la **cadena LSN**, **COPY_ONLY**, la recuperación **point-in-time**, la verificación de integridad y el clúster **Always On**. Esta clase es el corazón del curso.

---

## 1. Los tres tipos de respaldo

Imaginá la base como un libro de contabilidad que se sigue escribiendo:

### Full (completo)
Copia **toda** la base: todos los archivos de datos (.mdf/.ndf) y la estructura del log. Es la línea de base. Caro y lento, pero autosuficiente.

### Diferencial
Copia **todo lo que cambió desde el último full**. Se hace apoyado en el full: para restaurar necesitás el full + el diferencial. Mucho más rápido que un full.

### Log (de transacciones)
Copia el **diario** (.ldf): cada transacción en orden. Es el más chico y el más frecuente. Su superpoder: encadenando full + logs, podés recuperar la base a **cualquier minuto exacto** (point-in-time).

### La secuencia típica de una semana
```
Domingo 02:00  Full          (lento, grande)
Lunes-Sábado   Diferencial   (medio)
Cada 15 min    Log           (chico, rápido)
```

Para restaurar al miércoles 14:37: full del domingo + diferencial del miércoles (si hay) + todos los logs desde entonces, hasta el de las 14:30, con `STOPAT = '14:37'`.

---

## 2. La cadena LSN: el concepto que explica los "errores silenciosos"

### Qué es un LSN
Cada registro del log tiene un **número de secuencia (LSN, Log Sequence Number)**, como el número de página de un diario. Cada respaldo registra en qué rango de LSNs trabajó: `first_lsn` y `last_lsn`.

### La cadena
Para restaurar, los logs se aplican en orden y **sin huecos**. Si el log de las 09:00 cubre hasta el LSN 5000, el log de las 09:15 debe **empezar** en 5000. Si empieza en 6000, falta el trozo de 5000 a 6000: **cadena rota**, y todo lo que venga después es inútil.

### Cómo se rompe una cadena (las tres formas clásicas)
1. **Falta un archivo.** Un `.trn` se perdió, se borró, o nunca se generó.
2. **Un respaldo "no oficial" truncó el log.** Si algo respalda la base truncando el log cuando no debía (ver COPY_ONLY), los siguientes logs de los DBAs parten de otro punto.
3. **Una restauración.** Al restaurar una base, esta "arranca una nueva vida" (nueva bifurcación de recuperación): los diferenciales y logs previos ya no aplican hasta que se tome un full nuevo.

### Por qué es tan peligroso
Una cadena rota **no da síntomas en producción**. Todo sigue funcionando. El problema se descubre **el día que necesitás restaurar**, cuando ya es tarde. Por eso la auditoría diaria (clase 10) cruza los LSNs: para descubrir el hueco el día que ocurre, no el día del desastre.

✅ **Punto clave:** los errores de cadena son **silenciosos por diseño**. Solo la auditoría proactiva los detecta.

---

## 3. COPY_ONLY: el respaldo que "no molesta"

### El problema
El sistema de respaldos externo (NetBackup) quiere tomar una copia de la base. Pero si toma un **full oficial**, ese full se convierte en el "nuevo punto de partida" de los diferenciales, y puede truncar el log — pisando el trabajo de los DBAs que llevan su propia cadena.

### La solución
**COPY_ONLY**: un respaldo que se toma "al margen". Copia todo, pero:
- **No** resetea el punto base de los diferenciales.
- **No** trunca el log.
- Se registra en el historial (msdb) marcado con `is_copy_only = 1`.

Es el mecanismo que permite la **convivencia** entre un sistema externo y la cadena nativa. Regla de oro de esta clase:

> **Un solo dueño de la cadena.** O lleva la cadena el motor/DBAs (y el externo trabaja siempre en COPY_ONLY), o la lleva el externo (y entonces es el responsable de full + logs, y los jobs nativos se adaptan). **Los dos truncando el log a la vez = huecos garantizados.**

---

## 4. Recuperación point-in-time: el final de la historia

### La secuencia de restauración
Para recuperar una base al instante X:

1. `RESTORE DATABASE ... FROM full` con **NORECOVERY** (la base queda "en espera", aceptando más partes).
2. `RESTORE DATABASE ... FROM diferencial` con NORECOVERY (opcional).
3. `RESTORE LOG ... FROM cada .trn` en orden, con NORECOVERY, hasta el último antes de X.
4. El último, con **RECOVERY** (y `STOPAT` si querés un instante exacto): la base se abre.

**NORECOVERY** = "todavía no abro, sigue aceptando piezas". **RECOVERY** = "cierro, abro la base". El error clásico es abrir con RECOVERY a mitad de camino: ya no podés aplicar más logs.

### Antes de restaurar: validar la cadena
Antes de correr nada, se valida que los `.trn` enlacen sin huecos (comparando `first_lsn` de cada uno con `last_lsn` del anterior). Existen scripts que detectan el hueco y **bloquean** la ejecución desde el punto roto, para no dejar la base a mitad de camino (el script que viste en la charla Gemini hace exactamente eso).

---

## 5. Integridad: qué revisar después de restaurar

Una base restaurada no está "lista" hasta validar:

### DBCC CHECKDB
El chequeo médico de la estructura interna: páginas, índices, asignaciones. Detecta **corrupción silenciosa** (bloques dañados en disco que nadie notó). Se corre con `DBCC CHECKDB ('Base')`; en bases enormes se hace primero en modo `PHYSICAL_ONLY` (rápido) y el chequeo completo en ventana nocturna.

### Usuarios huérfanos
Al restaurar en otra instancia, los usuarios internos de la base pierden el vínculo con los logins del servidor (los **SIDs** no coinciden). Se detectan con una consulta sobre `sys.database_principals` y se reparan con `ALTER USER ... WITH LOGIN`. Detalle clásico que hace que la aplicación "no entre" después de una restauración perfecta.

### Configuración
Estado MULTI_USER, propietario de la base, Service Broker si la app lo usa, Query Store activo, estadísticas actualizadas (`sp_updatestats`) para que las consultas no anden lento el primer día.

---

## 6. Always On: el clúster y sus reglas de respaldo

### Qué es
**Always On Availability Group (AG)**: la característica de SQL Server para tener las bases **replicadas en tiempo real** entre 2+ nodos. Cada base tiene una **primaria** (se escribe ahí) y una o más **secundarias** (copias sincronizadas, para alta disponibilidad y/o lectura).

> **No confundir los dos niveles** (clase 01): el **cluster de infraestructura** (varios ESXi bajo vCenter) y este **cluster de aplicación** (Always On dentro de las VMs) viven en capas distintas. Es perfectamente posible tener ambos: las VMs sobre un cluster VMware, y el AG corriendo dentro de esas VMs.

### Roles por base
Un mismo servidor puede ser primario de unas bases y secundario de otras. Tras un **failover** (caída o cambio de rol), los roles se intercambian.

### Cómo respalda un AG (las reglas)
1. **Las secundarias solo aceptan respaldos COPY_ONLY**, y solo si están sincronizadas. Un intento de full "oficial" sobre una secundaria **falla**.
2. La función `sys.fn_hadr_backup_is_preferred_replica` le dice a cualquier herramienta **qué nodo es el preferido** para respaldar cada base según la configuración del AG (puede ser "preferir secundaria" para descargar al primario).
3. Tras un failover, la política debe **seguir** al rol actual, no al nodo original.

### Por qué esto genera los problemas que discutimos
- Una política de respaldo **apuntada a una VM por nombre** no sabe nada del AG: si el rol cambia, respalda el nodo equivocado y falla (o falla silenciosamente).
- Respaldo de ambas VMs del AG sin COPY_ONLY = uno funciona y el otro hace fallback a un método peor (clase 06).
- Lo correcto para logs en un AG es una política que consulte la preferencia del AG (la "Intelligent Policy" de NetBackup, clase 05).

---

## 7. TDE y los certificados (detalle que salva restauraciones)

Si la base está cifrada con **TDE (Transparent Data Encryption)**, la clave vive en un **certificado** en la base `master` del servidor. Para restaurar esa base **en otro servidor**, hay que restaurar primero el certificado (y su clave privada) en el `master` del destino. Si no, la restauración falla con "Cannot find server certificate".

🏦 **Ejemplo de contexto:** preguntá si el sistema core usa TDE y dónde está respaldado el certificado. Es un detalle que en un desastre real bloquea toda la recuperación si nadie lo pensó.

---

## Resumen de la clase

1. Tres tipos de respaldo: **full** (base), **diferencial** (desde el último full), **log** (el diario, permite point-in-time).
2. La **cadena LSN** debe ser continua; se rompe sin síntomas y se descubre al restaurar.
3. **COPY_ONLY** permite que un sistema externo copie sin pisar la cadena de los DBAs. **Un solo dueño de la cadena.**
4. Restaurar = full + diferencial + logs con NORECOVERY, cerrando con RECOVERY; y validar con **DBCC CHECKDB** + usuarios huérfanos.
5. En **Always On**: secundarias solo COPY_ONLY, respetar la réplica preferida, y políticas que sigan los failovers.

## Preguntas de auto-evaluación
1. ¿Por qué una cadena rota de logs es tan peligrosa si no da ningún síntoma?
2. ¿Qué pasaría si NetBackup y los jobs de los DBAs truncaran el log a la vez, cada uno en su horario?
3. Querés recuperar la base al martes 10:23. ¿Qué piezas aplicás y en qué estado (NORECOVERY/RECOVERY) cerrás?

🏦 **Ejemplo de contexto:** el temor típico —"cuidar que la integridad de la base porque no se qué podía pasar con esos dos respaldos"— es exactamente el punto 3 de la sección de cadena: la mezcla de la política VMware de NetBackup con los dumps nativos, **sin COPY_ONLY**, rompe la cadena silenciosamente. La consulta sobre `msdb.dbo.backupset` (is_snapshot / is_copy_only) es la que lo confirma o lo descarta.
