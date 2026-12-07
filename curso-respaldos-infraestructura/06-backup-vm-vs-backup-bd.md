# Clase 06 — Backup de VM vs. backup de base de datos

## Objetivo
Esta es la clase que resuelve la confusión central de tu caso. Al terminar vas a poder explicar, con precisión, **por qué un snapshot de VMware no es un respaldo de base de datos**, qué es el **quiesce**, y cómo conviven sin romperse un respaldo de VM y una cadena de respaldos nativos.

---

## 1. Los dos mundos

| | Backup de VM | Backup de base de datos |
|---|---|---|
| **Qué captura** | Discos completos de la máquina: SO, binarios, config, y los archivos de la base "tal como están" | Solo la base, en un formato del motor |
| **Para qué sirve** | Reconstruir la máquina completa (desastre, ransomware, migración) | Recuperar la base, hasta un minuto exacto |
| **Consistencia de la base** | Depende de un mecanismo extra (quiesce / snapshot de aplicación) | Garantizada por el propio motor |
| **Velocidad/frecuencia** | Pesado; no es viable cada 15 minutos | Logs chicos cada 15 minutos: viable |
| **Herramienta típica** | NetBackup tipo VMware | Agente de SQL / dumps nativos |

**La frase que resume todo el curso:** el backup de VM te da el *edificio*; el backup de base te da el *estado de las cuentas*. Para un banco, se necesitan los dos, pero **responden a preguntas distintas** y se rompen de formas distintas.

---

## 2. El problema de fondo: los archivos estaban "a medio escribir"

Recordá la clase 03: SQL Server escribe cada transacción **primero al log (.ldf)** y a los archivos de datos (.mdf) cuando le viene bien (checkpoint). Es decir, **en un instante normal, el .ldf está "más adelante" que el .mdf**.

Ahora tomá un snapshot de la VM **sin avisarle a nadie**:

- El snapshot congela el disco tal como está: un `.mdf` atrasado respecto a su `.ldf`.
- Al querer "abrir" esa copia (adjuntar los archivos), el motor encuentra data y log desfasados → **la base no abre, o abre corrupta**.

Esto se llama copia **crash-consistent**: es válida como "se cortó la luz", no como "la base está ordenada".

> **Sí se puede** a veces recuperar una base desde una copia crash-consistent (el motor tiene mecanismos de recovery de crash), pero **no es una garantía**: depende del estado exacto, y no permite restauración point-in-time ni validación previa confiable. No se diseña una estrategia bancaria sobre "a veces funciona".

---

## 3. Quiesce: avisarle a la base antes de la foto

### Qué es
**Quiesce** = pedirle al sistema operativo invitado que "se ponga en reposo" antes de que el hipervisor tome el snapshot. El flujo:

1. vCenter le pide a la VM: "preparate para snapshot" (con quiesce).
2. **VMware Tools** (dentro del Windows) invoca al **VSS** de Windows.
3. **VSS** notifica a todos los "escritores" registrados, incluido el **SQLWriter** de SQL Server.
4. SQL Server hace un **checkpoint** (vacía el buffer pool a disco, clase 03) y congela brevemente las escrituras.
5. El hipervisor toma el snapshot **sobre un disco ordenado**.
6. Se libera todo y sigue la vida normal.

Resultado: copia **application-consistent** — la base dentro del snapshot está consistente.

### Por qué falla "a veces" (los picos intermitentes)
- El VSS tiene **límites de tiempo estrictos** (del orden de decenas de segundos) para todo el ciclo.
- Vaciar el buffer pool de un servidor grande con mucha carga puede tardar más que el límite (clase 03).
- Cuando vence: **el quiesce falla**, el job sigue y toma el snapshot igual → copia crash-consistent → NetBackup reporta **Status 1** (éxito parcial).
- Como el fallo depende de la carga del momento (¿había batch? ¿era fin de mes?), el error **aparece intermitentemente**.

### Si el quiesce vence, ¿qué se puede hacer?
- **Dar más tiempo**: hay timeouts configurables (registro de VMware Tools, parámetros de VSS). Pero solo tapa el síntoma: si la base es grande y la carga alta, el problema de fondo sigue.
- **Atacar la causa**: checkpoints más frecuentes (menos que vaciar de golpe), corregir versiones de VMware Tools/cliente, y mover el respaldo fuera de las horas de carga.
- **Eliminar el mecanismo**: los **T-SQL Snapshots** (SQL 2022 + NetBackup 10.2+) sacan a VSS del camino — el motor se ordena en milisegundos y el snapshot sale con `quiesce = false`.
- **Ver el diagnóstico con claridad**: los logs de **bpfis** y el Event Log (VSS/SQLWriter) dicen exactamente qué venció y cuándo. Exactamente los "picos que no ocurren siempre" que describían en tu reunión.

### Los otros escritores
VSS congela *todo el volumen*, no solo SQL: si en la VM hay otros servicios con sus propios escritores, todos participan y cualquiera puede ser el que se cuelga. Cuanto más "multiuso" es la VM, más frágil es el quiesce.

### ¿Y en Linux?
El concepto es igual, el mecanismo no: Linux no tiene VSS. VMware Tools usa **scripts pre-freeze/post-thaw** (que uno puede escribir: "antes de la foto, hacé esto") y utilidades del kernel (`fsfreeze`). Cada motor de base define su propio método: misma idea, distinta plomería.

---

## 4. T-SQL Snapshots: la vía moderna (SQL Server 2022)

SQL Server 2022 trajo un mecanismo que **elimina el intermedio de VSS/VMware Tools**:

1. NetBackup se conecta **directamente al motor** (vía ODBC) y ejecuta `ALTER SERVER CONFIGURATION SET SUSPEND_FOR_SNAPSHOT_BACKUP = ON`.
2. El **motor mismo** ordena sus escrituras (checkpoint quirúrgico, en milisegundos, sin congelar todo el volumen).
3. Recién entonces se pide el snapshot a vCenter — con `quiesce = false`, porque la base ya está ordenada.
4. El motor genera un archivo de metadatos (`.bkm`) que registra estructura, LSNs y estado de la cadena, y se reanudan las escrituras.

### Qué aporta el `.bkm`
Permite tratar el snapshot de VM como un **respaldo de base de verdad**: restaurar base por base (granular), mantener la cadena (NORECOVERY + logs) y validar firmas de los archivos antes de abrir. Sin `.bkm`, un snapshot de VM es solo "discos congelados".

### Requisitos para que funcione (y por qué a veces no se usa)
- NetBackup **10.2+** en primary, media server **y el cliente dentro de la VM** (si el cliente es viejo, no conoce el mecanismo → fallback a VSS).
- SQL Server 2022 (no existe en 2019 ni anteriores).
- Cuenta del servicio NetBackup dentro de la VM con permiso **sysadmin** en SQL (necesario para el SUSPEND).
- Driver ODBC 17/18 for SQL Server instalado en la VM.
- Bases ONLINE y, en un AG, restricciones de réplica secundaria (clase 04).

Si cualquiera de esas condiciones falta, NetBackup **hace fallback silencioso a VSS**: el job corre "bien" pero por el camino frágil. Los logs de **bpfis** dicen explícitamente cuál camino tomó.

---

## 5. La convivencia: dónde se rompe la integridad

Escenario de tu caso: NetBackup respaldando la VM (con Application Protection) **y** los DBAs con su cadena nativa (dumps + logs). Los cuatro modos de romperse:

### Modo 1: El snapshot pisa la cadena
Si la política VMware toma el snapshot de la base **sin COPY_ONLY** y **con truncamiento de log**, SQL Server lo registra como full oficial:
- Resetea el punto base de los diferenciales nativos → el próximo diferencial de los DBAs **falla** (Msg 3035).
- Trunca el log en un momento que la cadena nativa no esperaba → **hueco en los LSN** → cadena rota.

### Modo 2: Doble truncamiento
NetBackup y los jobs nativos respaldan el log en momentos distintos y compiten: solapamientos y saltos. El `.ldf` crece (nobody lo recicla bien) y aparecen huecos.

### Modo 3: Crash-consistent que "pareció" funcionar
Un quiesce falló, el snapshot salió crash-consistent, el job terminó en Status 1 y nadie lo miró. Meses después, la restauración de emergencia falla.

### Modo 4: Restauración que bifurca
Se restaura la base (desde VM o desde dump) → nueva bifurcación de recuperación → hay que tomar un **full nuevo inmediato** y verificar el `USEVSSCOPYBACKUP` / modo COPY_ONLY de la política, o el primer diferencial posterior rompe la cadena de nuevo.

### La regla que lo resuelve todo
> **Un solo dueño de la cadena + el otro siempre en COPY_ONLY + auditoría diaria que compare lo que dice NetBackup con lo que dice `msdb`.**

---

## 6. Cómo verificar cuál camino está usando NetBackup

En el **Activity Monitor**, detalle del job, y en los logs `bpfis` del cliente:

| Lo que ves | Significado |
|------------|-------------|
| `Using SQL Server T-SQL snapshot backup` | Camino moderno (2022 + NBU 10.2+). Bien. |
| `Using VSS writer for SQL Server` | Camino clásico vía VMware Tools/VSS. Funciona, pero frágil bajo carga. |
| `Falling back to VSS` | Intentó el camino bueno y **falló**; siguió por el frágil. ⚠️ Alertar. |
| `quiesce=0` en el snapshot de vCenter **sin** suspensión T-SQL previa | Crash-consistent. ⚠️ La base no está garantizada. |
| En `msdb.dbo.backupset`: `is_snapshot = 1` con `is_copy_only = 0` | El snapshot pisó la cadena. ⚠️ Verificar convención con DBAs. |

---

## Resumen de la clase

1. Backup de VM y backup de base responden preguntas distintas; **ninguno reemplaza al otro**.
2. Un snapshot sin avisar al motor es **crash-consistent**: los archivos data/log pueden estar desfasados.
3. **Quiesce** (vía VMware Tools + VSS + SQLWriter) ordena el disco antes de la foto, pero tiene límites de tiempo que **fallan intermitentemente** bajo carga — Status 1.
4. **T-SQL Snapshots** (SQL 2022 + NBU 10.2+) hacen el ordenamiento dentro del motor: más rápido y robusto, con el `.bkm` que permite restauración granular y con cadena.
5. La convivencia de cadenas se gestiona con **un dueño de la cadena**, **COPY_ONLY** para el otro, y **auditoría diaria**. Los cuatro modos de romperla son: snapshot sin COPY_ONLY, doble truncamiento, crash-consistent silencioso, y restauración sin nuevo full.

## Preguntas de auto-evaluación
1. ¿Por qué el `.ldf` puede estar "más adelante" que el `.mdf` y qué implica eso para un snapshot?
2. ¿Qué diferencia hace el `.bkm` entre "discos congelados" y "un respaldo de base de verdad"?
3. Enumerá las condiciones para que funcione un T-SQL Snapshot y qué pasa con cada una si falta.

🏦 **Ejemplo de contexto:** el pedido típico en una reunión de "probar snapshots sin quiesce para SO y binarios" es correcto **solo si** la base deja de estar en esos discos o si simultáneamente existe una cadena nativa de la base verificada. "Snapshot sin quiesce" de una VM que contiene la base = crash-consistent = el riesgo de "que la base no esté bien". La pregunta clave: **¿quién es hoy el dueño de la cadena del sistema core?**
