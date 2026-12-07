# Clase 12 — Glosario completo

Búsqueda rápida de términos. Ordenados por tema. Cada entrada: definición corta + referencia a la clase donde se explica a fondo.

---

## Virtualización (Clase 01)

| Término | Definición |
|---------|-----------|
| **Hipervisor** | Software que corre sobre el hardware físico y aloja máquinas virtuales, repartiendo CPU/RAM/disco entre ellas. |
| **ESXi** | El hipervisor de VMware. Corre directo en el servidor físico; se administra por red. |
| **Host / anfitrión** | El servidor físico que ejecuta el hipervisor y aloja las VMs. |
| **vCenter** | Consola central que administra múltiples ESXi: encender/apagar VMs, snapshots, eventos. |
| **vSphere** | Conjunto de productos VMware (ESXi + vCenter). |
| **VM / máquina virtual** | "Computadora dentro de una computadora": SO + memoria + discos que en realidad son archivos. |
| **Guest / invitado** | El SO que corre dentro de la VM (ej.: Windows Server con SQL Server). |
| **VMware Tools** | Software dentro de cada VM que conecta invitado e hipervisor; incluye el mecanismo de quiesce. |
| **.vmdk** | Archivo que representa el disco virtual de una VM. |
| **Datastore** | Depósito de almacenamiento compartido donde viven los `.vmdk`. |
| **SAN** | Red de almacenamiento de alta velocidad; los servidores ven discos como locales. |
| **Snapshot** | "Foto" del disco de la VM en un instante; las escrituras nuevas se desvían a un delta. |
| **Delta (-delta.vmdk / -sesparse.vmdk)** | Archivo donde van los cambios después de un snapshot; crece mientras el snapshot viva. |
| **Consolidación** | Fusionar el delta de vuelta al disco base; demora horas si el delta es grande. |
| **Stun** | Pausa breve de la VM al final de una consolidación (1-10 s); puede disparar failovers de clúster. |
| **Snapshot huérfano** | Snapshot que quedó abierto por un fallo; degrada rendimiento y llena el disco. |
| **CBT (Change Block Tracking)** | VMware anota qué bloques cambiaron (`-ctk.vmdk`); permite respaldar solo lo cambiado. |
| **ctkEnabled** | Parámetro de configuración de la VM que activa/desactiva CBT. |
| **Forced rescan** | Full que releelo todo y reconstruye el mapa de CBT; control de calidad periódico. |
| **Transporte SAN / HotAdd / NBD** | Caminos para leer los discos: por la red de almacenamiento / enchufando discos a la VM de respaldo / por la red de VMware (el más lento). Con datastore **NFS, SAN y HotAdd no están disponibles**. *(Clases 01 y 13)* |
| **DAS (Direct Attached Storage)** | Discos conectados directamente al servidor, sin red. Rápido pero aislado y frágil. *(Clase 13)* |
| **NAS (Network Attached Storage)** | Caja de almacenamiento en la red común que expone **carpetas compartidas** (NFS/SMB). Ideal para staging. *(Clase 13)* |
| **SAN (Storage Area Network)** | Red dedicada de alta velocidad que entrega **discos crudos** (LUNs) vía Fibre Channel o iSCSI. *(Clase 13)* |
| **LUN** | La porción de disco que una SAN asigna a un servidor; para el servidor es un "disco local". *(Clase 13)* |
| **HBA** | Tarjeta del servidor que habla con la SAN (la "placa de red" del mundo discos). *(Clase 13)* |
| **Multipath** | Varios caminos entre servidor y caja de discos, por tolerancia a fallas. *(Clase 13)* |
| **VMFS** | Sistema de archivos de ESXi sobre discos SAN, para alojar datastores de VMs. *(Clase 13)* |
| **iSCSI / Fibre Channel** | Protocolos de la SAN: bloques de disco por red IP normal / red dedicada de discos. *(Clase 13)* |

## Redes y segmentación (Clase 02)

| Término | Definición |
|---------|-----------|
| **IP** | Dirección de un equipo en la red. |
| **Subred** | Bloque contiguo de IPs; equipos dentro se hablan directo. |
| **VLAN** | División lógica de la red en redes aisladas. No equivale a aislamiento: eso lo dan las reglas. |
| **Firewall** | Controlador de tráfico entre zonas; opera con reglas origen→destino→puerto. |
| **Puerto** | "Número de puerta" de cada servicio (3389 RDP, 1433 SQL, 443 HTTPS...). |
| **Segmentación** | División en zonas de confianza con flujos mínimos permitidos entre ellas. |
| **Movimiento lateral** | Avance de un atacante de una zona comprometida hacia otras usando conexiones existentes. |
| **Matriz de comunicaciones** | Documento con cada flujo: origen, destino, puerto, quién inicia, para qué. |
| **Zona de staging** | Área intermedia donde se depositan archivos de respaldo para su procesamiento posterior. |
| **Prueba negativa** | Verificar que algo **no** funciona (ej.: desde respaldos no se llega a testing). |
| **Media server intermedio** | Servidor de respaldo en una zona separada que recibe datos de producción sin ser puente hacia otras zonas. |
| **Red de gestión** | Red de administración de la plataforma (vCenter ↔ ESXi, APIs, SSH); quien la domina controla todas las VMs. *(Clases 02 y 13)* |
| **OOB / out-of-band** | Red de control de hardware (iLO/iDRAC): administra el servidor aunque su sistema operativo esté muerto. *(Clase 02)* |

## SQL Server: fundamentos (Clase 03)

| Término | Definición |
|---------|-----------|
| **Instancia** | Un SQL Server corriendo en un servidor Windows; puede haber varias por servidor. |
| **Base de sistema** | master, msdb (historial de respaldos), model, tempdb. |
| **.mdf / .ndf** | Archivos de datos de la base (principal / secundarios). |
| **.ldf** | Archivo del log de transacciones; uno por base. |
| **Transacción** | Grupo de operaciones todo-o-nada (ACID). |
| **ACID** | Atomicidad, Consistencia, Aislamiento, Durabilidad. |
| **COMMIT** | Confirmación de una transacción; se garantiza escribiendo primero al log. |
| **Write-ahead logging** | Escribir primero al log y después a los datos; garantiza durabilidad. |
| **Checkpoint** | Vaciar a disco (.mdf) las páginas modificadas que estaban en memoria. |
| **Buffer pool** | Memoria RAM donde SQL Server mantiene páginas de datos calientes. |
| **IOPS** | Operaciones de disco por segundo; los respaldos compiten por ellas. |
| **Modo de recuperación (SIMPLE/FULL)** | Política de reciclado del log; FULL exige respaldar el log para poder recuperar point-in-time. |
| **Truncar el log** | Liberar el espacio interno del .ldf (solo cuando lo respaldado ya está seguro). |
| **log_reuse_wait_desc** | Columna de sys.databases que indica por qué el log no se recicla (`LOG_BACKUP` = atraso). |

## SQL Server: respaldos y clúster (Clase 04)

| Término | Definición |
|---------|-----------|
| **Full** | Copia completa de la base; línea de base. |
| **Diferencial** | Copia de lo cambiado desde el último full. |
| **Log backup (.trn)** | Copia del diario de transacciones; habilita point-in-time. |
| **LSN** | Número de secuencia de cada registro del log. |
| **Cadena LSN** | Continuidad first_lsn→last_lsn entre respaldos; si se rompe, no se puede pasar de ese punto. |
| **Msg 4305 / Msg 3035** | Errores clásicos de cadena rota / diferencial sin base. |
| **COPY_ONLY** | Respaldo al margen: no resetea el punto base ni trunca el log. |
| **NORECOVERY / RECOVERY** | Estados de la restauración: "sigo aceptando piezas" / "cierro y abro". |
| **STOPAT** | Recuperar hasta un instante exacto. |
| **Point-in-time recovery** | Recuperación a cualquier momento dado encadenando full+logs. |
| **Recovery fork / bifurcación** | Nueva "vida" de la base tras una restauración; exige full nuevo. |
| **DBCC CHECKDB** | Chequeo de integridad física/lógica de la base. |
| **Usuarios huérfanos** | Usuarios de la base sin login asociado tras restaurar en otra instancia (SIDs desincronizados). |
| **TDE** | Cifrado transparente de la base; exige restaurar el certificado en el destino. |
| **Always On (AG)** | Clúster de SQL Server con bases replicadas entre nodos en tiempo real. |
| **Primaria / secundaria** | Rol de cada base en el AG: se escribe / copia sincronizada. |
| **Failover** | Cambio de roles tras una caída o decisión operativa. |
| **fn_hadr_backup_is_preferred_replica** | Función que indica en qué nodo conviene respaldar según el AG. |

## NetBackup (Clase 05)

| Término | Definición |
|---------|-----------|
| **Primary server** | Cerebro: catálogo, políticas, programación. |
| **Media server** | Músculo: mueve datos al storage. La pieza clave del diseño intermedio. |
| **Cliente / agente** | Software en el servidor a respaldar que habla el idioma de la aplicación. |
| **Catálogo** | Base de datos interna de NetBackup: qué se respaldó, dónde, cuándo expira. |
| **Política** | Receta: qué, cuándo, cómo, con qué retención. Tipos: VMware, MS-SQL-Server, Standard. |
| **Intelligent Policy (OIP)** | Política que consulta dinámicamente al AG/motor qué nodo respaldar. |
| **MSDP** | Almacenamiento de NetBackup con deduplicación. |
| **Deduplicación** | Guardar cada bloque una sola vez. |
| **Accelerator** | Usa CBT para fulls que leen solo lo cambiado, sintetizando el full en el MSDP. |
| **Application Protection** | Opción de la política VMware para respaldar bases dentro de la VM. |
| **Status 0 / 1 / otros** | Éxito / éxito parcial (⚠️ inconsistencia posible) / fallo. |
| **bpdbjobs / bpimagelist / bpbkar / bpfis** | CLI de jobs / catálogo / proceso de lectura / proceso de snapshots. |
| **VERBOSE = 5** | Nivel máximo de detalle en logs para diagnóstico. |

## Consistencia y convivencia (Clase 06)

| Término | Definición |
|---------|-----------|
| **Quiesce** | Poner en reposo el sistema antes del snapshot: flush + freeze + foto + thaw. |
| **VSS** | Servicio de Windows que coordina el quiesce con los "escritores" de cada aplicación. |
| **SQLWriter** | VSS writer de SQL Server. |
| **Crash-consistent** | Copia "como si se cortara la luz": no garantiza consistencia lógica de la base. |
| **Application-consistent** | Copia con la base ordenada (quiesce o snapshot de aplicación exitoso). |
| **VSS_E_FLUSH_WRITES_TIMEOUT** | Error típico: el quiesce venció por carga. |
| **pre-freeze / post-thaw** | Scripts de VMware Tools en Linux que se ejecutan antes/después de la foto del snapshot (el equivalente de VSS en Linux). *(Clase 06)* |
| **T-SQL Snapshot** | Mecanismo de SQL 2022: el motor se suspende (`SUSPEND_FOR_SNAPSHOT_BACKUP`) y el snapshot sale consistente sin VSS. |
| **.bkm** | Archivo de metadatos del T-SQL Snapshot: estructura, LSNs; habilita restauración granular con cadena. |
| **METADATA_ONLY** | Comando asociado al .bkm (RESTORE/BACKUP ... WITH METADATA_ONLY). |
| **USEVSSCOPYBACKUP** | Clave de registro que fuerza modo COPY_ONLY para VSS en la VM. |
| **Dueño de la cadena** | El único sistema autorizado a truncar logs y llevar la secuencia; el resto trabaja en COPY_ONLY. |

## Recuperación (Clase 08)

| Término | Definición |
|---------|-----------|
| **RPO** | Máxima pérdida de datos tolerada (minutos); la define la frecuencia real de logs. |
| **RTO** | Tiempo máximo para volver a operar; lo demuestran las pruebas. |
| **Smoke test** | Prueba ligera y frecuente de que la copia es legible/restaurable. |
| **Instant Access** | Montar la imagen desde el MSDP y operar mientras se copia de fondo; recupera en minutos. |
| **Tail-log backup** | Respaldo de la cola del log (últimas transacciones) antes de una restauración. |
| **Msg 3104** | Error al restaurar una base que sigue unida a un AG. |
| **Automatic seeding** | El AG re-sincroniza la secundaria por sí solo tras reintegrar una base. |

## Seguridad (Clase 09)

| Término | Definición |
|---------|-----------|
| **3-2-1** | 3 copias, 2 medios, 1 fuera. |
| **Inmutabilidad / WORM** | Storage que impide borrar/modificar copias por un período, incluso al admin. |
| **IRE (Isolated Recovery Environment)** | Arquitectura de Veritas: zona aislada + inmutabilidad + verificación, orientada a ransomware. |
| **Air gap (lógico)** | Sin conectividad desde la zona de respaldos hacia producción/otros ambientes. |
| **Mínimo privilegio** | Cada cuenta con solo los permisos estrictamente necesarios. |
| **Duplicación de imágenes** | Copia de las imágenes de respaldo a un segundo destino (parte del 3-2-1). |
| **Rotación de archivos** | Ciclo "guardar lo nuevo, borrar lo viejo" en una zona de staging; nunca borrar lo que aún no fue respaldado. *(Clase 09)* |
