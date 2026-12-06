# Clase 13 — Tipos de red: DAS, NAS, SAN y todas las variantes

## Objetivo
Cuando se habla de respaldos aparecen nombres como SAN, NAS, DAS, FC, iSCSI, NFS, SMB... y casi siempre se usan como si fueran lo mismo. No lo son. Esta clase los explica todos desde cero, con su efecto directo sobre los respaldos (por qué un modo de transporte es rápido y otro lento, por qué "pasa por el firewall" importa).

Primero, para ordenar: "SAN/NAS/DAS" son **formas de conectar almacenamiento** (arquitecturas), y "FC/iSCSI/NFS/SMB" son los **protocolos/lenguajes** que viajan por esas arquitecturas. Vamos por partes.

---

## 1. DAS — Direct Attached Storage (almacenamiento directo)

**Qué es:** discos conectados **directamente** al servidor, sin red de por medio. Los discos internos del servidor, o una caja de discos enchufada por cable directo (SAS/USB).

```
[Servidor] ──cable directo──> [Discos]
```

**Analogía:** un disco externo enchufado a tu notebook.

| Ventaja | Desventaja |
|---------|-----------|
| Lo más simple y rápido por diseño (no hay red que atraviese) | Nadie más lo ve: si el servidor muere, los discos quedan atrapados |
| Barato | Difícil de compartir entre servidores (necesario para clusters) |

**En respaldos:** un destino de backup en DAS es rápido pero frágil: una sola caja que muere se lleva el origen y la copia. Contraria al 3-2-1.

---

## 2. NAS — Network Attached Storage (almacenamiento por red de archivos)

**Qué es:** una **caja dedicada de almacenamiento que se conecta a la red de datos común** (la LAN) y expone "carpetas compartidas" por red. El servidor la usa como si fuera un recurso compartido de red.

```
[Servidores] ──red LAN común──> [NAS: caja con discos y su propio sistema de archivos]
```

**Analogía:** una carpeta compartida en un equipo de la red, pero profesional: con discos propios, redundancia y gestor propio.

### Los protocolos del NAS

| Protocolo | Mundo | Detalle |
|-----------|------|---------|
| **NFS** | Linux/Unix y VMware | "Carpetas compartidas" estilo Unix. **Los datastores de VMware suelen ser NFS** — y eso importa para HotAdd (ver sección 5) |
| **SMB / CIFS** | Windows | El "compartir carpeta" clásico de Windows (los `\\servidor\carpeta`) |

| Ventaja | Desventaja |
|---------|-----------|
| Fácil de compartir: cualquier servidor con acceso a la red la usa | Comparte la **red de datos** con todo lo demás (usuarios, aplicaciones): sufre contención |
| Barata, maneja archivos y carpetas (ideal para staging) | No le da a los servidores "discos crudos": ve archivos |

**En respaldos:** el NAS es el candidato natural para una **zona de staging** (clase 09): una carpeta de red donde producción deposita dumps y el sistema de respaldos los levanta. También es un destino válido de backup, con la salvedad de que compite por el ancho de banda de la LAN.

---

## 3. SAN — Storage Area Network (red de almacenamiento dedicada)

**Qué es:** una **red separada, de alta velocidad, solo para discos**. No lleva usuarios ni tráfico de aplicaciones: lleva bloques de disco. Los servidores se conectan a la SAN y "ven" los discos como si fueran **discos locales propios** (aunque físicamente estén en cajas compartidas).

```
[Servidores] ──red dedicada de discos──> [Cajas de discos SAN]
```

**Analogía:** una autopista exclusiva para camiones de carga. Nada de tráfico liviano: solo discos, a full velocidad.

### La palabra clave: LUN

El **LUN** (Logical Unit Number) es la "porción de disco" que la SAN le asigna a un servidor. Desde el punto de vista del servidor, un LUN **es** un disco local. Ahí está la diferencia conceptual con NAS:

| | NAS | SAN |
|---|-----|-----|
| Qué entrega | **Archivos** (carpetas compartidas) | **Discos crudos** (bloques, como un disco interno) |
| Por qué red | La LAN común | Red dedicada de alta velocidad |
| Quién escribe el sistema de archivos | El NAS | El servidor cliente (por ej. ESXi con su VMFS) |
| Ideal para | Carpetas, staging, recursos compartidos | Bases de datos, discos de VM, cargas de alto rendimiento |

### Los protocolos de la SAN

| Protocolo | Qué es | Velocidad típica | Detalle |
|-----------|--------|------------------|---------|
| **Fibre Channel (FC)** | El clásico de los bancos: red de discos con cableado y tarjetas propias (no es la LAN) | 8/16/32 Gbps | El más rápido y el más caro; requiere hardware específico (switches FC, **HBA**) |
| **iSCSI** | Bloques de disco viajando por una red IP normal (puede usar la LAN o una VLAN dedicada) | 1/10/25 Gbps | Barato (usa switches Ethernet), necesita red bien aislada y dedicada para andar bien |
| **FCoE** | Fibre Channel encapsulado en Ethernet | — | Híbrido, en retirada |
| **NVMe-oF / FC-NVMe** | Lo más moderno: discos NVMe por red | Muy alta | Lo nuevo de las SAN |

### Piezas que vas a escuchar con las SAN

| Término | Qué es |
|---------|--------|
| **HBA** | La tarjeta del servidor que habla con la SAN (la "placa de red" del mundo discos) |
| **Multipath** | Varios caminos entre el servidor y la caja de discos (por si un cable/switch cae); el sistema elige el camino automáticamente |
| **Datastore VMFS** | El "disco" que ESXi arma sobre un LUN para alojar las VMs |

---

## 4. Las otras "redes" que conviven en un datacenter

Para completar el mapa, estas son las redes de una infraestructura virtualizada típica (cada una con su propósito, frecuentemente separadas por VLANs o por hardware):

| Red | Para qué | Nota para respaldos |
|-----|----------|---------------------|
| **Red de producción / servicios** | El tráfico de las aplicaciones y usuarios hacia las VMs | El tráfico de staging por aquí es lo más seguro (push desde producción) |
| **Red de gestión del hipervisor (management)** | vCenter ← → ESXi: administración, API | Por acá viaja el transporte **NBD** (el lento) y la API que pide snapshots |
| **Red de vMotion** | Migrar VMs vivas entre hosts | Solo interna del cluster |
| **Red de almacenamiento (SAN)** | Discos a alta velocidad | Habilita transporte **SAN** del respaldo (el rápido) |
| **Red de respaldos** | Si existe: dedicada a la infra de backup | La "zona intermedia" que se discute en tu caso |
| **Out-of-band / consola** | Administración de emergencia del hardware | No juega en respaldos, pero conviene saber que existe |

---

## 5. Por qué esto define los modos de transporte del respaldo (la conexión con la clase 01)

Ahora la pieza que une todo. Los tres modos de transporte de NetBackup dependen **directamente de qué tipo de red de almacenamiento hay**:

| Modo | Requiere | Velocidad | Falla a NBD cuando... |
|------|----------|-----------|----------------------|
| **SAN** | El backup host ve el **datastore por la SAN** (HBA + acceso al LUN/VMFS) | La más rápida: ni toca la red de datos | El backup host no tiene HBA, no ve el LUN, o permisos VMFS |
| **HotAdd** | El backup host puede "enchufar" los discos de la VM; en datastores **NFS** esto **no funciona** (solo en SAN/VMFS) | Media-alta | El datastore es NFS, o falta permiso/configuración |
| **NBD** | Solo red de gestión del hipervisor | La más lenta (y compite con la gestión) | Es el "modo de emergencia": siempre funciona, siempre es lento |

⚠️ **La trampa completa:** si el datastore es NFS, **ni SAN ni HotAdd están disponibles**: todos los respaldos de VM irán por NBD (o hay que leer por la red del NAS). Y si además el NAS/NFS está en la LAN de 10 GbE compartida con producción, el respaldo compite con los usuarios por el mismo cable. Ese detalle (¿datastore en NFS o en SAN?) es una de las preguntas más rentables de todo el diagnóstico.

🏦 **Ejemplo de contexto:**
- Preguntá cuál es el **tipo de datastore** de las VMs del sistema core: VMFS sobre SAN (Fibre Channel o iSCSI) o NFS. Si es NFS, eso ya explica mucho de la lentitud y fija las opciones de arquitectura.
- El enlace de 10 GbE que mencionás probablemente es la **LAN**: 10 Gbps ≈ 1,2 GB/s teóricos, ~0,8–1 GB/s reales. Un respaldo de 10 TB por ahí = ~3–4 horas mínimo **sin contención**. Las 18 h no se explican por "10 GbE es lento": se explican por CBT roto, NBD, snapshot huérfano o contención.
- Si el tráfico de respaldo **pasa por un firewall**, el firewall puede ser el cuello de botella real (muchos tienen puertos de inspección más lentos que el link). Eso se pregunta a Redes (B7 del pedido de evidencia).

---

## 6. Tabla resumen: qué elegir para cada cosa

| Necesidad | Mejor opción | Por qué |
|-----------|--------------|---------|
| Discos de la base productiva | SAN (bloques, alta velocidad) | Rendimiento y HotAdd/SAN para respaldos |
| Datastore de VMware | VMFS sobre SAN (ideal) | Habilita transporte rápido de respaldos |
| Zona de staging de dumps | NAS (NFS/SMB) o carpeta en red | Archivos simples, fácil de compartir, control de acceso |
| Destino final de respaldos | Dedup pool (MSDP) sobre SAN/NAS dedicada | Deduplicación + velocidad |
| Segunda copia (3-2-1) | Otro storage, idealmente inmutable, en otra ubicación | Independencia de fallas y de ataques |
| Redes separadas | Producción / gestión / almacenamiento / respaldos como zonas distintas | Segmentación (clase 02) |

---

## Resumen de la clase

1. **DAS** = discos directos (rápido, aislado, frágil). **NAS** = carpetas compartidas por la red común (NFS/SMB). **SAN** = red dedicada que entrega discos crudos (FC, iSCSI...) con LUNs.
2. NAS entrega **archivos**; SAN entrega **discos**. El sistema de archivos lo escribe uno u otro.
3. En un datacenter conviven varias redes (producción, gestión, vMotion, almacenamiento, respaldos); cada una con su propósito y su segmentación.
4. El **modo de transporte** del respaldo depende del tipo de datastore: **NFS ⇒ no hay SAN ni HotAdd ⇒ todo por NBD (lento)**. Es una pregunta de diagnóstico de primer orden.
5. 10 GbE da un piso físico (~3–4 h por cada 10 TB); ventanas de 18 h significan otros problemas encima.

## Preguntas de auto-evaluación
1. ¿Cuál es la diferencia entre lo que entrega un NAS y lo que entrega una SAN?
2. ¿Por qué un datastore NFS obliga (casi) a respaldar por NBD?
3. ¿Cuánto tiempo mínimo teórico lleva respaldar 10 TB por un enlace de 10 GbE, y qué significa que un respaldo tarde 18 h?

🏦 **Ejemplo de contexto:** agregá a la lista de preguntas de diagnóstico: *"¿Los datastores de las VMs del sistema core están en VMFS sobre SAN o en NFS? ¿Qué protocolo usa la SAN (Fibre Channel/iSCSI) y el backup host tiene acceso SAN a ese datastore?"* — La respuesta determina si el transporte rápido es siquiera posible y condiciona toda la arquitectura de respaldos.
