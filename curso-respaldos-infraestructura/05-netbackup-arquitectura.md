# Clase 05 — Veritas NetBackup: arquitectura

## Objetivo
Entender cómo está construido NetBackup: sus piezas, cómo organiza los respaldos (políticas), cómo acelera (dedup, Accelerator) y cómo comunica los resultados (Status codes). Es una de las herramientas más usadas en grandes organizaciones, y la mitad de las confusiones de las reuniones nacen de no distinguir sus piezas.

---

## 1. Las piezas

### Primary server (antes "master server")
El **cerebro**. Mantiene:
- El **catálogo**: la base de datos interna que sabe qué se respaldó, cuándo, dónde está cada imagen y cuándo expira.
- Las **políticas**: qué se respalda, cuándo, hacia dónde, con qué opciones.
- La programación y el lanzamiento de los jobs.

### Media server
El **músculo**: el servidor que mueve datos entre el origen y el almacenamiento de respaldo. Puede haber varios, repartidos por zonas (acá aparece la propuesta del "media server intermedio" de tu reunión).

### Cliente
El software instalado **dentro** de cada servidor a respaldar. Hay dos estilos:

| Estilo | Cómo trabaja |
|--------|--------------|
| **Agente clásico** | El cliente hace el trabajo pesado en el origen: por ejemplo, el agente de SQL Server le pide al motor un dump y lo envía. Habla "el idioma" de la aplicación. |
| **Sin agente (VMware)** | No hay cliente dentro del invitado: los discos se leen desde el hipervisor (clase 01). Se usa para respaldar la VM entera. |

### Almacenamiento: MSDP y deduplicación
**MSDP (Media Server Deduplication Pool)** es el formato de almacenamiento de NetBackup con **deduplicación**: guarda cada bloque **una sola vez**. Si 20 VMs tienen el mismo archivo de Windows, se guarda una vez con referencias.

Consecuencia: el primer respaldo es "pesado" (trae todo), los siguientes solo traen lo nuevo. La dedup es la que hace viable respaldar TB todas las noches... **siempre que el respaldo lea solo lo cambiado** (CBT + Accelerator). Dedup sin CBT = leer todo igual, y el ancho de banda sigue siendo el cuello de botella.

---

### Los flujos típicos (quién inicia qué)
Según versión y funciones, los flujos entre piezas siguen este patrón:

| Flujo | Quién inicia | Para qué |
|-------|--------------|----------|
| Primary → Cliente | Primary | "Lanzá el job ahora" (programación) |
| Cliente → Media server | Cliente | **Enviar los datos** del respaldo |
| Cliente → Primary | Ambos según función | Estado, listas de archivos, catálogo |
| Primary → Media server | Primary | Coordinación del destino |
| Media server → Storage | Media server | Escribir en MSDP |

⚠️ Fíjate que hay flujos **desde respaldos hacia producción** (la primera y la tercera fila): ese es exactamente el punto que exige la **matriz de comunicaciones del fabricante** para la versión concreta en uso (clase 02).

**Aclaración de vocabulario:** el "cliente" de NetBackup es **cualquier servidor que se respalda**. Con agente, el cliente es el servidor productivo. En la arquitectura de staging (clase 09), el cliente es el **servidor de staging** y el productivo **no es cliente de NetBackup** en absoluto.

## 2. Políticas: cómo se define qué se respalda

Una **política** es la "receta": atributos + clientes + programaciones.

### Tipos de política que importan en tu caso

| Tipo | Qué respalda |
|------|--------------|
| **VMware** | VMs completas, leyendo los `.vmdk` desde el hipervisor. Opciones avanzadas: transporte (SAN/HotAdd/NBD), CBT, Accelerator, y "Application Protection" (para bases dentro de la VM — clase 06). |
| **MS-SQL-Server** | Respaldos a nivel de base vía agente: full, diferencial, **Transaction Log**. En modo **Intelligent Policy** consulta al AG qué réplica es la preferida (clase 04). |
| **Standard / otros** | Archivos y directorios: es el tipo que usaría la estrategia de **staging** (respaldar una carpeta de dumps sin entrar a la base). |

### Programaciones (schedules)
Cada política tiene programaciones por tipo: "Full los domingos", "Diferencial los días de semana", "Log cada 15 minutos", con su ventana horaria y su **retención** (cuánto tiempo se guarda cada copia).

### Replicación de imágenes (para el 3-2-1)
Las imágenes en MSDP pueden **duplicarse** a otra ubicación (otro storage, otra sede): es la segunda copia del patrón 3-2-1 (clase 09).

---

## 3. Accelerator: el turbo

**Accelerator** combina CBT + deduplicación **incluso en los fulls**:

- Lee solo los bloques cambiados desde el último respaldo.
- "Sintetiza" el full completo en el MSDP combinando lo nuevo con lo ya almacenado.

Resultado: un "full" de una VM de 2 TB puede leer 50 GB y demorar minutos en lugar de horas. **Es la función que, si no está activa o falla silenciosamente, explica respaldos que demoran muchísimo.**

### Forced rescan
Un full especial que **ignora el mapa de CBT y releelo todo**, reconstruyendo el mapa desde cero. Se usa:
- Tras una restauración o clonación de la VM (el mapa quedó desfasado).
- Periódicamente (cada 3-6 meses) como control de calidad, para descartar que el mapa venga "mintiendo" silenciosamente.

---

## 4. Status codes: cómo leer los resultados

Cada job termina con un código:

| Status | Significado | Peligro |
|--------|-------------|---------|
| **0** | Éxito completo. | — |
| **1** | **Éxito parcial.** Ej: respaldó la VM pero falló el quiesce de la base. | ⚠️ **Alto**: mucha gente lo trata como éxito. Puede significar "la copia no es consistente". |
| Otros (50, 156, 196...) | Fallos: cliente no responde, snapshot error, ventana vencida... | Depende. |

✅ **Punto clave:** la auditoría debe alertar sobre **cualquier Status ≠ 0**, y sobre los Status 0 que en su detalle interno digan "fell back to VSS" o "crash-consistent" (clase 06). Un job "verde" con quiesce fallido es una copia que no sirve para la base.

---

## 5. De dónde salen los datos: los logs

| Dónde | Qué contiene | Comando / ruta |
|-------|--------------|----------------|
| **Activity Monitor** (Web UI) | Jobs en ejecución e histórico, con detalle de cada uno | Interfaz gráfica |
| **bpdbjobs** | El mismo histórico, en texto, para scripts | `bpdbjobs -report -most_columns -hoursago 48` |
| **bpimagelist** | Las imágenes en catálogo (qué se respaldó y cuándo expira) | `bpimagelist -policy <politica> -hoursago 24 -U` |
| **bpbkar** | El proceso que lee los datos en el cliente: acá aparecen "transport mode", velocidad, quiesce | `...\NetBackup\logs\bpbkar\` (en el cliente) |
| **bpfis** | El proceso que negocia los snapshots: acá está el "por qué" del quiesce y de los fallbacks a VSS | `...\NetBackup\logs\bpfis\` (en el cliente y en el backup host) |
| **VERBOSE = 5** | Nivel de detalle de logs; se sube temporalmente en `bp.conf` / registro para diagnosticar | Config de cliente y backup host |

---

## 6. Las dos arquitecturas que se discuten en tu caso

### A) Política VMware con Application Protection
Una sola política respalda la VM **y** se ocupa de la base dentro (mediante quiesce de VSS o T-SQL Snapshots). Ventaja: una sola imagen, restauración granular de bases desde la imagen de VM. Riesgos: mezcla de cadenas (clase 06), dependencia del quiesce, y toda la infra necesita hablar con vCenter.

### B) Políticas separadas: VMware (solo máquina) + MS-SQL-Server (base)
- La política VMware respalda la VM **sin** tocar la base (sin quiesce de aplicación).
- La política MS-SQL-Server respalda full/diferencial/logs vía agente, respetando el AG.

Es la **separación de responsabilidades** que resuelve el problema conceptual central del caso de ejemplo: cada respaldo con un propósito claro (clase 06).

---

## Resumen de la clase

1. NetBackup = **primary** (cerebro/catálogo) + **media servers** (músculo) + **clientes** (agente en el invitado, o lectura por hipervisor).
2. **MSDP** deduplica: viable solo si los respaldos leen solo lo cambiado (CBT + **Accelerator**).
3. Las **políticas** definen el qué/cuándo/dónde; para SQL hay tipo VMware y tipo MS-SQL-Server (Intelligent Policy, que sigue al AG).
4. **Status 1 = éxito parcial** y puede esconder copias inconsistentes: la auditoría alerta por cualquier Status ≠ 0.
5. Los logs que importan: Activity Monitor/bpdbjobs (resultados), bpbkar (velocidad/transporte), bpfis (quiesce/fallbacks).

## Preguntas de auto-evaluación
1. ¿Qué es el catálogo y qué pasaría si se perdiera sin respaldo propio?
2. ¿Por qué la deduplicación no sirve de nada si el respaldo lee todo el disco todas las noches?
3. ¿Qué significa exactamente un Status 1 en una VM que aloja SQL Server?

🏦 **Ejemplo de contexto:** las preguntas concretas para el equipo de respaldos salen de acá: ¿la política del sistema core usa Accelerator? ¿qué transport mode observan los jobs? ¿hay politicas VMware y MS-SQL-Server separadas o una sola con Application Protection? ¿cuál es la retención y la duplicación a segunda copia?
