# Clase 07 — Caso práctico de ejemplo (todo junto)

## Objetivo
Aplicar las seis clases anteriores a un **caso ficticio pero realista** — un sistema core de una organización financiera — para que puedas reconstruir la explicación completa en una reunión. Al final, el mapa de hipótesis y la evidencia que falta.

> **Nota:** este caso es un ejemplo compuesto, construido a partir de situaciones que ocurren con frecuencia en organizaciones reales. Los números y fechas son ilustrativos.

---

## 1. El escenario (el caso de ejemplo)

| Pieza | Dato |
|-------|------|
| Motor | SQL Server 2022 |
| Plataforma | VMware (ESXi + vCenter), VM(s) Windows Server |
| Clúster | Se comenta que un nodo tiene bases primarias y otras secundarias → compatible con Always On (a confirmar) |
| Respaldo | Veritas NetBackup, política(s) VMware con Application Protection, conviviendo con jobs nativos de DBAs (a confirmar) |
| Síntoma 1 | El respaldo de producción demora **18 horas** |
| Síntoma 2 | "Picos" de consumo que **no ocurren siempre** |
| Incidente de ejemplo | Un día hábil, al mediodía: un respaldo fuera de ventana generó errores que pusieron en riesgo la estabilidad del servidor **a nivel virtual** |
| Restricción | No romper la segmentación de red: la infra de respaldos no debe comunicarse directamente con los servidores virtuales |
| Contexto confuso | En una reunión se mencionó otro motor de base de datos (ASE, de SAP/Sybase) que no es el real — a aclarar |

---

## 2. La cronología probable de los problemas

### Problema 1: las 18 horas
Hipótesis, en orden de probabilidad:

1. **CBT no funciona** (deshabilitado, desincronizado tras una restauración, o el Accelerator está apagado): se lee el disco completo todas las noches.
2. **Transporte por NBD**: los jobs están cayendo silenciosamente al modo lento y todo viaja por la red de VMware.
3. **Snapshot huérfano**: un snapshot antiguo sin consolidar hace que cada respaldo lea delta + base, y cada consolidación demore horas.
4. **Doble peso**: la VM entera (SO + binarios + base de cientos de GB) cuando lo que hace falta respaldar por la vía VM es mucho menos.

> Cada una se confirma o descarta con los mismos tres datos: lista de snapshots de vCenter, detalle de jobs de NetBackup (transporte/GB leídos/duración), y estado de CBT en las VMs.

### Problema 2: los picos intermitentes
Candidatos a coincidir y producir latencia/errores (clase 01 y 03):
- Dump nativo de la base (lectura/escritura intensa).
- Snapshot de VM + **quiesce** (vaciar buffer pool bajo límite de tiempo → a veces vence).
- **Consolidación** de un delta (horas de I/O extra + stun final).
- Sincronización del clúster / failover.
- Procesos batch de la aplicación.

El error solo aparece cuando **varios** coinciden → por eso "no ocurren siempre".

### Problema 3: el incidente del mediodía
Reconstrucción probable (a confirmar con eventos):
1. Alguien lanzó (o algo programó) un respaldo **fuera de la ventana**.
2. Snapshot + quiesce sobre una base activa en horario de carga, o consolidación de un delta grande.
3. Stun/latencia → el clúster o las aplicaciones sintieron el golpe → "riesgo de estabilidad a nivel virtual".

Preguntas clave: ¿qué política corrió?, ¿quién la lanzó?, ¿consolidó algo en ese momento?, ¿qué dicen los eventos de vCenter y VSS de esa hora?

### Problema 4: el riesgo de integridad (el "no se qué puede pasar")
Es el problema conceptual (clase 06): **mezcla de cadenas**. Si la política VMware toma snapshots de la base sin COPY_ONLY mientras los DBAs llevan dumps y logs, la cadena LSN nativa se rompe **sin síntomas**. El peligro real no es que un respaldo demore: es descubrir **durante un desastre** que la última copia útil es vieja o inconsistente.

### Problema 5: la segmentación
El agente NetBackup necesita hablar con las VMs productivas; la postura de seguridad exige no crear caminos nuevos. Las salidas (clase 02 y 09): media server intermedio con flujos mínimos documentados, o staging con push desde producción, o una combinación — siempre con matriz de comunicaciones y pruebas negativas.

---

## 3. El mapa de hipótesis → evidencia

| Hipótesis | Evidencia que la confirma | Dónde está |
|-----------|--------------------------|------------|
| CBT roto / sin Accelerator | `accelerator ... 0%` o GB leídos ≈ tamaño del disco | Detalle de jobs NetBackup |
| Transporte NBD | `transport mode: nbd` | Detalle de jobs NetBackup |
| Snapshot huérfano | Snapshot con más de 24 h en las VMs SQL | vCenter / PowerCLI |
| Quiesce fallando intermitente | `VSS` / `SQLWriter` errores en Event Log; `Falling back to VSS` en bpfis; Status 1 | Windows + bpfis + Activity Monitor |
| Cadena rota (integridad) | `is_snapshot=1` con `is_copy_only=0` mezclado con logs nativos; LSNs sin enlazar | `msdb.dbo.backupset` |
| Log sin truncar | `log_reuse_wait_desc = LOG_BACKUP`, `.ldf` creciendo | Consulta de estado de logs |
| Respaldo del nodo equivocado tras failover | Jobs que fallan solo en algunos días; AG con roles cambiados | Activity Monitor + historial AG |

---

## 4. Qué NO hacer mientras se diagnostica

- **No** cambiar la política de respaldo productiva "a ver qué pasa" sin ventana coordinada con los DBAs: puede romper la cadena (modo 1 de la clase 06).
- **No** responder el incidente con "más respaldos manuales al mediodía".
- **No** abrir conexiones de red "temporales" que después nadie cierra.
- **No** asumir que un Status 0 significa que la base está consistente.

---

## 5. La narrativa de una sola frase (para la reunión)

> "Hoy tenemos un único proceso que intenta hacer dos trabajos (máquina y base), por un camino lento que probablemente lee todo cada noche, sobre una arquitectura de red que no podemos abrir. La salida es separar los dos trabajos, verificar el camino rápido, y diseñar la conectividad con flujos mínimos documentados — manteniendo la segmentación como requisito de diseño."

---

## Resumen de la clase

1. Las 18 h: CBT/transporte/snapshot huérfano/doble peso. Tres datos de diagnóstico bastan.
2. Los picos: coincidencia de dump + quiesce + consolidación + batch. Intermitencia por carga.
3. El incidente del mediodía: respaldo fuera de ventana + mecanismo frágil bajo carga. Confirmar con eventos.
4. La integridad: mezcla de cadenas sin dueño claro. Silencioso hasta el desastre.
5. La segmentación: exigible con matriz + reglas mínimas + pruebas negativas, sin bloquear la solución.

## Preguntas de auto-evaluación
1. ¿Por qué "18 horas" casi nunca significa "la base es muy grande"?
2. ¿Qué pregunta de una sola respuesta descarta (o confirma) el problema de integridad?
3. ¿Cuáles son las tres piezas de evidencia que pedirías primero y por qué?

🏦 **Ejemplo de contexto:** la clase 11 arma el plan de propuesta. El orden de batalla es: diagnóstico (los 3 datos) → decisión de separación de respaldos → diseño de conectividad con la matriz → pilotos en testing → producción. Sin saltear pasos.
