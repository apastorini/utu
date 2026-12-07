# Clase 01 — Fundamentos de virtualización

## Objetivo
Entender qué es la "virtualización", cómo vive una base de datos dentro de una máquina virtual, y qué pasa cuando le tomamos una "foto" (snapshot) a esa máquina. Sin esto, nada de lo que se discute con NetBackup va a tener sentido.

---

## 1. De servidores físicos a servidores virtuales

### El problema original
Hace años, cada aplicación corría en **un servidor físico**: una máquina con su procesador, su memoria RAM, sus discos duros y su sistema operativo (Windows o Linux). Una organización típica tiene decenas de sistemas (ventas, contabilidad, el sistema core...), así que necesitaba decenas de cajas físicas.

Problemas:
- Cada caja se usaba al 10-20% de su capacidad (desperdicio).
- Comprar hardware por cada sistema nuevo demoraba semanas.
- Recuperar un servidor caído significaba rearmar hardware + sistema + aplicación.

### La solución: el hipervisor
Un **hipervisor** es un software que se instala directamente sobre el hardware físico y hace de "administrador de edificios": con un solo servidor físico potente, crea y gestiona muchas **máquinas virtuales (VMs)**.

Una **máquina virtual** es "una computadora dentro de una computadora": tiene su propio sistema operativo, su propia memoria y sus propios discos... pero todo eso en realidad son **archivos** en el disco del servidor físico.

La analogía: un edificio (servidor físico) con apartamentos (VMs). Cada apartamento funciona como casa independiente, pero comparten la estructura del edificio y hay un administrador (el hipervisor) que reparte agua, luz y espacio.

### Los nombres que vas a encontrar

| Término | Qué es |
|---------|--------|
| **ESXi** | El hipervisor de VMware. Es el sistema que corre *directamente* en el servidor físico. No tiene ventanas ni escritorio: se administra por red. |
| **Host / Anfitrión** | El servidor físico que ejecuta ESXi y aloja las VMs. |
| **vCenter** | La consola central que administra muchos ESXi a la vez. Desde vCenter se encienden/apagan VMs, se ven los snapshots, se hacen migraciones. Si tenés 10 hosts ESXi, vCenter es el "cuartel general". |
| **vSphere** | El nombre del conjunto de productos de VMware (ESXi + vCenter). A veces se dice "vSphere" refiriéndose a todo el entorno. |
| **Guest / invitado** | El sistema operativo que corre *dentro* de una VM. Ej: el Windows Server con SQL Server. |
| **VMware Tools** | Un software que se instala *dentro* de cada VM (en el invitado) para que el hipervisor y el invitado "hablen": sincronización de tiempo, apagado limpio, y —clave para respaldos— el mecanismo de quiesce que veremos en la clase 06. |

---

**Dónde vive ESXi:** directamente sobre el hardware del servidor, sin Windows debajo (*bare metal*). Toda la potencia de que dispone es la de esa máquina física. Existe el "ESXi anidado" (un ESXi dentro de una VM), pero es solo para laboratorios.

### Clusters de dos niveles (no mezclarlos)
- **Cluster de infraestructura:** varios ESXi físicos agrupados bajo un vCenter. Si un host cae, sus VMs se levantan en otro (HA) y las VMs pueden migrarse vivas entre hosts (vMotion). Es "físico" en su base, y ojo: los hosts **comparten la misma SAN/datastore** (es lo que permite vMotion y HA).
- **Cluster de aplicación:** un clúster armado **dentro** de las VMs (ej.: SQL Server Always On). Se dice "virtual" solo porque corre sobre VMs; para el motor, sus VMs son máquinas reales.

Una organización puede tener los dos a la vez: VMs sobre un cluster VMware, y el clúster SQL dentro de esas VMs.

## 2. Los discos de una VM

Cuando creás una VM, sus discos duros no son discos físicos: son **archivos** en un almacenamiento compartido.

| Concepto | Explicación |
|----------|-------------|
| **.vmdk** | El archivo que representa el disco virtual de una VM. Si la VM tiene un disco de 500 GB, existe un archivo (o varios) `.vmdk`. |
| **Datastore** | El "depósito" de almacenamiento compartido donde viven los `.vmdk`. Suele ser una SAN (red de almacenamiento) que ven varios hosts a la vez. |
| **SAN** | Storage Area Network: una red especializada, de alta velocidad, solo para almacenamiento. Los servidores "ven" los discos como si fueran locales. |

🏦 **Ejemplo de contexto:** el sistema core es una (o varias) VM con Windows Server + SQL Server 2022, cuyas bases de datos viven en archivos `.mdf`/`.ldf` dentro de discos `.vmdk` en un datastore.

---

## 3. Snapshots: la "foto" del disco

Este es el concepto central de toda la historia de los respaldos de VM.

### Qué es
Un **snapshot** (instantánea) es una foto del estado de los discos de la VM en un instante dado.

### Cómo funciona *de verdad* (esto es lo importante)
No se "congela" ni se "copia" el disco completo:

1. En el momento del snapshot, VMware **deja de escribir** en el disco original (`.vmdk` base).
2. Crea un archivo nuevo, el **delta**, donde a partir de ese momento van **todas las escrituras nuevas**.
3. Cuando la VM necesita leer algo: si el bloque fue modificado después del snapshot, lo lee del delta; si no, del disco base.

La analogía: es como poner una hoja de calco sobre un libro. El libro queda intacto; todo lo que escribís va a la calco.

### Las consecuencias (por qué esto explica medio curso)

- **El delta crece.** Cuanto más tiempo vive el snapshot y más escribe la aplicación, más grande es la calco. En una base de datos que escribe constantemente, un delta puede crecer gigas por hora.
- **Rendimiento se degrada.** Cada lectura requiere "¿está en la calco? ¿o en el libro?". Con deltas grandes, SQL Server va lento.
- **Si nunca se limpia el snapshot, el disco se llena.** Esto no es un problema de respaldos: es un problema de **producción**.
- **Consolidación.** "Cerrar" el snapshot = fusionar el delta de vuelta al disco base. Si el delta es gigante, la consolidación demora **horas** y en el tramo final congela la VM unos segundos (ver abajo).

### El "stun" de la VM
Durante la consolidación, al final del proceso VMware necesita hacer un cambio de punteros que pausa la VM brevemente: **stun**. Típicamente 1-10 segundos.

¿Por qué importa? Si dentro de esa VM hay un **clúster** de SQL Server (Always On, clase 04), un micro-corte de unos segundos puede hacer que los nodos crean que el otro "murió" y se dispare un **failover** no deseado. Esto conecta directamente con el tipo de incidente que se estudia en la clase 07.

### Snapshot huérfano
Un snapshot que quedó abierto (porque un respaldo falló a mitad de camino y nunca cerró). Es el peor escenario: la VM lleva días escribiendo en el delta, el disco crece, el rendimiento cae, y cada respaldo nuevo es más lento porque hay más que consolidar. **Detectar snapshots de más de 24 horas es una de las primeras verificaciones de cualquier diagnóstico.**

---

## 4. CBT: no leer todo siempre

### El problema
Un disco de VM de 2 TB, respaldado todas las noches, lee 2 TB todas las noches. Aunque solo hayan cambiado 10 GB. Horas de lectura para nada.

### La solución
**CBT (Change Block Tracking)** = seguimiento de bloques cambiados. VMware, en un archivo aparte (`-ctk.vmdk`), anota **qué bloques del disco cambiaron** desde el último respaldo.

Con CBT activo: el respaldo nocturno lee solo los bloques marcados como cambiados (por ejemplo, 10 GB en lugar de 2000). Es quizás la diferencia más grande entre un respaldo de 2 horas y uno de 18.

### Modos de CBT que vas a escuchar

| Modo | Qué hace |
|------|----------|
| **CBT habilitado** | Funcionamiento normal: lee solo lo cambiado en incrementales. |
| **CBT desincronizado / Change ID perdido** | Tras una restauración, clonación o fallo, el mapa ya no vale: hay que reconstruirlo. Mientras tanto, lecturas completas. |
| **Accelerator** | Función de NetBackup que usa CBT *incluso en los fulls*: lee solo lo cambiado y "arma" el full en el destino con lo ya respaldado (clase 05). |
| **Forced rescan** | Un full "de control" que ignora el mapa y releelo todo una vez, para reconstruir el mapa desde cero y descartar corrupción silenciosa. |

✅ **Punto clave:** si un respaldo de VM demora "demasiado", la primera sospecha es CBT roto o deshabilitado, y la segunda es snapshots huérfanos.

---

## 5. Cómo viajan los datos del respaldo: modos de transporte

Cuando el sistema de respaldo lee el disco de la VM, los datos tienen que viajar hasta el destino. Hay tres caminos, de más rápido a más lento:

| Modo | Cómo funciona | Cuándo conviene |
|------|---------------|-----------------|
| **SAN** | El servidor de respaldo lee los `.vmdk` **directamente** del datastore por la red de almacenamiento. La producción ni se entera. | El más rápido. Requiere que el host de respaldo tenga acceso a la SAN. |
| **HotAdd** | Los discos de la VM a respaldar se "enchufan" virtualmente a la VM de respaldo, que los lee como discos locales. | Rápido, cuando no hay acceso SAN directo. |
| **NBD (Network Block Device)** | Los datos viajan **por la red de VMware** (la misma red de gestión del hipervisor) hasta el host de respaldo. | El más lento, y compite con el tráfico de administración. |

⚠️ **Trampa clásica:** la política dice SAN/HotAdd como preferidos, pero si algo falla, el sistema **cae silenciosamente a NBD**. El job termina "bien", pero por el camino lento. Un respaldo de 18 h puede ser literalmente "todos los respaldos están cayendo a NBD sin que nadie lo note".

🔍 **Ejercicio:** si mañana te muestran un job de respaldo de VM, preguntá: *¿por qué modo de transporte fue? ¿cuántos GB leyó y en cuánto tiempo?* Con eso ya estimás la velocidad real (GB/hora) y sabés si está en el camino rápido o no.

---

## Resumen de la clase

1. Un hipervisor (ESXi) aloja máquinas virtuales que son **archivos** (.vmdk) en un almacenamiento compartido (datastore/SAN), administradas por vCenter.
2. Un **snapshot** no congela el disco: desvía las escrituras nuevas a un archivo **delta** que crece mientras viva el snapshot.
3. Snapshots antiguos sin consolidar = rendimiento degradado + disco llenándose + consolidaciones lentas con pausas (stun).
4. **CBT** permite respaldar solo lo cambiado; sin él se lee todo el disco siempre.
5. Los datos viajan por **SAN** (rápido), **HotAdd** (medio) o **NBD** (lento), con caídas silenciosas al modo lento como trampa frecuente.

## Preguntas de auto-evaluación
1. ¿Qué pasa con el disco de una VM si un snapshot queda abierto durante una semana en una base muy activa?
2. ¿Por qué un respaldo de VM puede demorar 18 h aunque la VM solo cambió poco desde ayer?
3. ¿Qué es el stun y por qué puede afectar a un clúster de SQL Server?

🏦 **Ejemplo de contexto:** el incidente de ejemplo (un respaldo ejecutado al mediodía que puso en riesgo la estabilidad virtual) tiene como sospechosos principales, en este orden: consolidación de un snapshot grande, stun sobre un clúster, y/o quiesce fallando bajo carga. Todo esto se ve con: lista de snapshots de vCenter + eventos del día del incidente + detalle del job.
