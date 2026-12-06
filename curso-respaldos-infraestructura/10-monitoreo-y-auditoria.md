# Clase 10 — Monitoreo y auditoría diaria

## Objetivo
Los errores más peligrosos de los respaldos son **silenciosos**. Esta clase define qué vigilar cada día, qué errores aparentan ser otra cosa, y qué logs pedir a quién (con los comandos exactos). Es la clase que convierte el conocimiento de las anteriores en una rutina operativa.

---

## 1. El principio: confiar en tres fuentes, no en una

Un respaldo "exitoso" se verifica cruzando **tres capas**, porque cada una miente de forma distinta:

| Fuente | Qué dice | Qué NO ve |
|--------|----------|-----------|
| **NetBackup** | "El job terminó bien" | No sabe si la base quedó consistente, ni si la cadena sigue intacta |
| **SQL Server (msdb)** | "Se registró un respaldo de la base" | No sabe si el archivo llegó sano al storage |
| **VMware** | "El snapshot se tomó y consolidó" | No sabe nada de la base |

Solo cuando las tres coinciden hay respaldo real. Ejemplos de mentiras:
- NetBackup Status 0/1 + base crash-consistent (quiesce falló).
- msdb registra el respaldo + el archivo se corrompió en tránsito o el staging lo borró antes de tiempo.
- VMware consolidó bien + el motor quedó suspendido por un snapshot fallido.

---

## 2. El catálogo de chequeos diarios

### Capa SQL Server (una consulta, la misma de la clase 04)
```sql
SELECT
    d.name AS base,
    d.recovery_model_desc AS modo,
    d.log_reuse_wait_desc AS espera_log,
    MAX(CASE WHEN b.type='D' AND b.is_copy_only=0 THEN b.backup_finish_date END) AS ultimo_full_oficial,
    MAX(CASE WHEN b.type='D' AND b.is_copy_only=1 THEN b.backup_finish_date END) AS ultimo_copy_only,
    MAX(CASE WHEN b.type='I' THEN b.backup_finish_date END) AS ultimo_diferencial,
    MAX(CASE WHEN b.type='L' THEN b.backup_finish_date END) AS ultimo_log,
    SUM(CASE WHEN b.type='D' AND b.is_snapshot=1 AND b.is_copy_only=0
             AND b.backup_start_date > DATEADD(HOUR,-24,GETDATE()) THEN 1 ELSE 0 END) AS snapshots_sin_copyonly_24h
FROM sys.databases d
LEFT JOIN msdb.dbo.backupset b ON b.database_name = d.name
WHERE d.database_id > 4 AND d.state_desc='ONLINE'
GROUP BY d.name, d.recovery_model_desc, d.log_reuse_wait_desc
ORDER BY d.name;
```

**Alertas que nacen de esta consulta:**
| Señal | Significado | Gravedad |
|-------|-------------|----------|
| `ultimo_log` con más de X horas (X = frecuencia definida + margen) | Cadena de logs atrasada o rota | 🔴 Alta |
| `snapshots_sin_copyonly_24h > 0` con DBAs llevando la cadena | Un snapshot pisó la cadena | 🔴 Alta |
| `espera_log = LOG_BACKUP` sostenido | Log sin reciclar; el `.ldf` crece | 🔴 Alta |
| Base en FULL con `ultimo_log = NULL` | Nunca se respaldó el log | 🔴 Alta |
| `ultimo_full_oficial` con más de X días | Fulls atrasados | 🟡 Media |

### Capa NetBackup
| Chequeo | Cómo | Alerta |
|---------|------|--------|
| Jobs con Status ≠ 0 en 24 h | `bpdbjobs -report -most_columns -hoursago 24` (o Activity Monitor) | Cualquier Status ≠ 0, incluido **Status 1** |
| La política corrió | `bpimagelist -policy <politica> -hoursago 24 -U` | "no entity was found" = no hubo respaldo |
| Transporte degradado | En detalles: `transport mode: nbd`, `accelerator ... 0%` | Caída silenciosa al camino lento |
| Retención/duplicación | Catálogo: imágenes duplicadas a 2do destino | Si la 2da copia no existe, se rompe el 3-2-1 |

### Capa VMware
| Chequeo | Cómo | Alerta |
|---------|------|--------|
| Snapshots > 24 h | `Get-VM \| Get-Snapshot \| Where {$_.Created -lt (Get-Date).AddHours(-24)}` | Cualquiera |
| CBT activo | Propiedades avanzadas `ctkEnabled` | VM SQL con CBT off |
| Consolidaciones en curso/errores | Eventos de vCenter | Cualquier fallo de consolidación |

### Automatización
Los tres bloques se pueden unir en un script único (PowerShell + SQL + PowerCLI + CLI de NetBackup) que corra a diario y envíe un **reporte HTML con alertas** (la charla Gemini contiene un script completo de referencia que combina exactamente estas tres capas). Lo importante no es el script: es que **exista y corra todos los días**, con un dueño que lea el resultado.

---

## 3. Los errores silenciosos (el zoológico)

| Error | Se disfraza de | Lo delata |
|-------|----------------|-----------|
| Quiesce falló → copia crash-consistent | Job "verde" (o Status 1) | `Falling back to VSS` en bpfis; eventos VSS/SQLWriter |
| Snapshot pisó la cadena | Todo funciona | `is_copy_only=0` inesperado en msdb |
| Cadena rota por archivo faltante | Todo funciona | LSNs sin enlazar; Msg 4305 **al restaurar** |
| Log sin truncar | "Hay espacio" | `.ldf` creciendo; `LOG_BACKUP` sostenido |
| CBT roto | Respaldo "exitoso" | GB leídos ≈ tamaño del disco; duración inflada |
| Caída a NBD | Respaldo "exitoso" | `transport mode: nbd` en el detalle |
| Snapshot huérfano | Producción "algo lenta" | Snapshot > 24 h en vCenter |
| Segunda copia nunca se hizo | 3-2-1 "en el papel" | Catálogo sin duplicados |
| Base suspendida por snapshot fallido | Producción "ralentizada" | `is_suspended_for_snapshot_backup = 1` |

> Patrón general: **casi todo lo grave aparenta "éxito"**. Por eso el monitoreo no mira "¿terminó?", mira *cómo* terminó.

---

## 4. Qué logs pedir y a quién (la lista de pedidos)

| # | Log / dato | Quién lo tiene | Cómo lo obtiene |
|---|------------|----------------|-----------------|
| 1 | Output de la consulta SQL de arriba | DBA | SSMS → exportar |
| 2 | Estado de logs (`log_reuse_wait`, tamaño `.ldf`) | DBA | SSMS |
| 3 | Errorlog de SQL Server (últimas 2 semanas) | DBA | SSMS → SQL Server Logs |
| 4 | Detalle de jobs NetBackup 48 h (con Status y transporte) | Respaldos | Activity Monitor o `bpdbjobs` |
| 5 | Detalle completo del job del día del incidente | Respaldos | Activity Monitor |
| 6 | Configuración de la política (capturas) | Respaldos | Web UI |
| 7 | Lista de snapshots de las VMs SQL + eventos del día del incidente | Infraestructura VMware | vCenter / PowerCLI |
| 8 | Estado de CBT de esas VMs | Infraestructura VMware | Config avanzada |
| 9 | Eventos VSS/SQLWriter del Event Log (Application) | Administradores Windows | Visor de eventos |

---

## 5. Rutina de trabajo cuando algo dispara alerta

1. **No corregir de inmediato**: primero capturar la evidencia (logs de la hora del evento).
2. Clasificar: ¿amenaza a **producción** (`.ldf` creciendo, base suspendida) o a **recuperabilidad** (cadena, copia inconsistente)? La primera tiene prioridad operativa.
3. Corregir con ventana coordinada con DBAs (por el riesgo de cadena, clase 06).
4. Registrar en el mismo lugar donde vive la auditoría diaria: **la bitácora es la memoria del sistema**.

---

## Resumen de la clase

1. Verificar respaldos = cruzar **NetBackup + msdb + VMware**; cada fuente miente distinto.
2. La consulta diaria sobre `msdb` detecta cadenas rotas, logs atrasados y snapshots sin COPY_ONLY.
3. El zoológico de errores silenciosos casi siempre se disfraza de "éxito": mirar el *cómo*, no el *qué*.
4. La lista de pedidos de logs está definida: 9 ítems, 4 dueños.
5. Un script diario con reporte (HTML/correo) + un dueño que lo lea = la rutina mínima profesional.

## Preguntas de auto-evaluación
1. ¿Por qué un Status 0 de NetBackup no garantiza nada sobre la base?
2. ¿Qué tres señales de la consulta diaria son de gravedad alta y qué significan?
3. Si mañana hay que reconstruir "qué pasó con los respaldos del mes pasado", ¿qué te salva?

🏦 **En tu contexto:** entregá al equipo un solo documento con la consulta SQL, los tres comandos de NetBackup y la consulta PowerCLI, y pidan correrlos **hoy**. Con esos tres outputs ya tenés el diagnóstico de las 18 h y de la cadena. Luego, la propuesta formal es automatizarlo (clase 11).
