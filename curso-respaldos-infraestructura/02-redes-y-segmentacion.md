# Clase 02 — Redes y segmentación de ambientes

## Objetivo
Entender los conceptos de red necesarios para discutir la pregunta central de tu proyecto: **cómo hacer que la infraestructura de respaldos hable con los servidores productivos sin romper la segmentación de la red.**

---

## 1. Lo básico: direcciones IP y comunicación

### Qué es una IP
Cada equipo en una red tiene una **dirección IP**, como una dirección postal: `10.20.30.40`. Cuando un equipo quiere hablar con otro, envía paquetes hacia esa dirección.

### Qué es una subred
Los IPs se agrupan en **subredes**, bloques contiguos como `10.20.30.0/24` (que abarca `10.20.30.0` a `10.20.30.255`). Equipos dentro de la misma subred se hablan directamente. Entre subredes distintas, el tráfico pasa por **routers** o **firewalls** que deciden qué pasa y qué no.

### Qué es una VLAN
Una **VLAN (Virtual LAN)** es una forma de dividir físicamente una misma red en varias redes lógicas aisladas, sin tirar más cables. Es como si un edificio tuviera ascensores separados: todos usan el mismo pozo, pero cada ascensor solo para en sus pisos.

**Punto crítico que aparece siempre en los informes de seguridad:** *"tener VLANs distintas no garantiza aislamiento"*. Las VLANs separan el tráfico, pero el **aislamiento real** lo dan las reglas que deciden qué comunicación se permite **entre** VLANs. Si el firewall permite todo entre dos VLANs, la separación es cosmética.

---

## 2. Segmentación: el porqué

### Qué es segmentar
Segmentar = dividir la red en **zonas** con distintos niveles de confianza, y controlar estrictamente qué comunicación se permite entre ellas. El principio general: **cada zona solo habla con la que necesita, por los puertos que necesita, y nada más.**

### Zonas típicas en un banco

| Zona | Contiene | Confianza |
|------|----------|-----------|
| **Producción** | Los sistemas que atienden clientes: el sistema core y sus bases. | Alta: es lo más valioso. |
| **Testing / QA** | Ambientes de prueba, copias de producción para testear. | Media. |
| **Desarrollo** | Donde los desarrolladores experimentan. | Baja: acceso de mucha gente, equipos menos controlados. |
| **Gestión / administración** | vCenter, monitoreo, herramientas de administración. | Alta por acceso, pero es un "puente" a todo. |
| **Respaldos** | Servidores de respaldo, su almacenamiento. | El tema de este curso. |

### Por qué segmentar los respaldos
Dos razones:

1. **Superficie de ataque.** La infraestructura de respaldos es tentadora para un atacante: si llega ahí, puede **borrar o cifrar todas las copias** de toda la organización de una sola vez. Que la zona de respaldos tenga conectividad directa hacia decenas de servidores productivos le da exactamente ese poder.
2. **Movimiento lateral.** Si un atacante compromete una máquina de testing (zona de menor confianza), no debería poder llegar a producción. Cada conexión permitida entre zonas es un camino potencial. Menos caminos = menos movimiento lateral.

### Movimiento lateral
Término clave: la capacidad de un atacante de, habiendo comprometido una máquina de bajo valor, "caminar" hacia máquinas de más valor usando las conexiones de red existentes. La segmentación existe para **que no haya caminos**.

✅ **Punto clave:** cuando decís *"yo no quiero romper la segmentación"*, lo que decís en términos técnicos es: **no aceptar que la solución de respaldo cree caminos de comunicación nuevos entre zonas que hoy no se comunican.**

---

### Red de gestión y red de control (no confundir)
- **Red de gestión:** la red por la que se administra la plataforma (vCenter ↔ ESXi, APIs, SSH, interfaz web). Un atacante que la domina controla todas las VMs: es una zona sensible en sí misma.
- **Red out-of-band (OOB)** — a veces llamada "de control" o "consola": tarjetas dedicadas del hardware (iLO, iDRAC) que administran el servidor **aunque su sistema operativo esté muerto**: encender, apagar, ver consola, actualizar firmware. Es el último salvavidas.

### Precauciones sobre el almacenamiento: aislamiento en tres capas
En una SAN/NAS compartida, el aislamiento entre aplicaciones se construye apilando controles en piezas distintas. Una sola capa floja la derriba todo; un atacante busca la que quedó suelta.

| Capa | Controles | Dónde se aplica |
|------|-----------|-----------------|
| **Disco** | **Zoning** (en los switches de la SAN: qué servidor ve qué caja) y **LUN masking** (dentro de la caja: qué LUNs ve cada servidor). Resultado: el servidor de una aplicación no puede ni *ver* los discos de otra. | Redes / Storage |
| **Plataforma** | Datastores separados por aplicación (no mezclar el core con sistemas chicos), roles de vCenter con mínimos privilegios, y el backup host con acceso solo a los datastores que respalda | Infraestructura |
| **Red** | VLANs o reglas de firewall para el tráfico de storage, exports de NFS con allowlist (solo ciertos hosts), SMB por cuenta dedicada | Redes / Seguridad |

**ACL (Access Control List)**: el mecanismo genérico de "lista de quién puede qué" — reglas permitir/negar que aparecen en firewalls, routers, exports de NFS y permisos de archivos. El mismo concepto, aplicado en cada capa.

## 3. Firewalls y reglas

### Qué hace un firewall
Un **firewall** es el controlador de acceso entre zonas. Tiene **reglas** con la forma:

> "Permitir que **A** se comunique con **B**, por el **puerto X**, en dirección **hacia B**"

### Puertos
Un **puerto** es un "número de puerta" en la comunicación: cada servicio escucha en un puerto. Ejemplos que vas a ver seguido:

| Puerto | Servicio |
|--------|----------|
| 3389 | Escritorio remoto de Windows (RDP) |
| 1433 | SQL Server |
| 443 | HTTPS |
| 22 | SSH (Linux) |
| NetBackup | Sus propios puertos (13720, 13724, 13782... según versión y componente) |

### Quién "inicia" la conexión importa (y mucho)
Toda comunicación tiene una dirección de arranque: alguien **inicia** y alguien **recibe**. Por qué importa:

- Si la zona de respaldos puede **iniciar** conexiones hacia producción, significa que un compromiso de la zona de respaldos permite tocar directamente a los servidores productivos. Malo.
- Si los servidores productivos **inician** las conexiones hacia la zona de respaldos, el sentido es más seguro: desde producción solo se puede "empujar" datos hacia afuera, no entrar.

⚠️ **Trampa importante con NetBackup:** el deseo natural es "que solo los servidores productivos inicien la conexión". Pero NetBackup, según la versión y las funciones usadas, **necesita conexiones iniciadas desde ambos lados** (el servidor primario puede iniciar hacia los clientes para lanzar jobs, los clientes inician hacia el media server para enviar datos, etc.). **No se puede asumir; hay que pedir la matriz de comunicaciones oficial del fabricante para la versión exacta que se usa.** Esto es precisamente lo que se pidió en tu reunión.

### La matriz de comunicaciones
Un documento (del fabricante o construido por el equipo de redes) que lista **cada flujo**: origen, destino, puerto, protocolo, quién inicia, para qué sirve. Es la pieza que falta en casi toda discusión de "¿podemos permitir esto?". Sin matriz, cualquier decisión de abrir conexiones es una apuesta.

---

## 4. Patrones de arquitectura para respaldos sin romper la segmentación

Estos son los tres patrones que se discuten en tu caso (los desarrollamos a fondo en la clase 09). Acá solo el esqueleto conceptual:

### Patrón A: Agente en producción + media server en zona intermedia
El software de respaldo (agente) vive en los servidores productivos y **envía** los datos hacia un "media server" que está en una zona intermedia de respaldos. La zona intermedia tiene el almacenamiento final, o a su vez lo envía a otra zona.

- **Flujos necesarios:** producción → media server (datos), primary → producción (órdenes de job, o el cliente las trae él).
- **Riesgo a controlar:** el media server no puede ser un puente: nadie desde la zona de respaldos debe poder iniciar conexiones hacia producción más allá de lo estrictamente necesario, y jamás hacia otras zonas.

### Patrón B: Sin agente + zona de staging (push desde producción)
El motor de base de datos genera los respaldos **localmente** (dumps a disco local), y un mecanismo iniciado **desde producción** copia esos archivos hacia una zona de staging (estacionamiento). El sistema de respaldo trabaja sobre esos archivos, **sin entrar nunca a producción**.

- **Ventaja:** conectividad mínima y en el sentido más seguro.
- **Requisito:** garantizar integridad de los archivos transferidos y probar restaurar desde ahí.

### Patrón C: Backup a nivel de hipervisor (sin entrar al invitado)
El respaldo lee los discos de la VM desde el hipervisor (lo que vimos en clase 01). No requiere entrar al Windows del servidor productivo por red de producción... **pero sí requiere** que la infraestructura de respaldos hable con vCenter/ESXi, que es otra superficie sensible (vCenter controla todo el ambiente virtual).

🏦 **Ejemplo de contexto:** el conflicto típico en una organización es exactamente este: "necesidad de respaldar bases vía agente NetBackup" (Patrón A) contra "evitar que la infra de respaldos se comunique directamente con los servidores virtuales" (que apunta a Patrón B o a una variante muy controlada de A).

---

## 5. Cómo se "demuestra" que la segmentación no se rompió

No basta con declararlo. Se demuestra con:

1. **Matriz de flujos documentada**: qué conexiones nuevas crea la solución, quién inicia cada una, por qué puerto.
2. **Reglas de firewall mínimas**: cada regla con origen, destino, puerto y justificación. Si una regla es "permitir todo entre la zona de respaldos y producción", eso no es segmentación.
3. **Pruebas negativas**: intentar llegar desde la zona de respaldos hacia un servidor de otro ambiente y **ver que falla**. Un aislamiento que no se probó no existe.
4. **Credenciales separadas**: el sistema de respaldos no debe compartir cuentas ni privilegios con producción más allá de lo estrictamente necesario.
5. **Revisión de los "puentes" heredados**: vCenter, las herramientas de monitoreo... muchas veces ya son puentes entre zonas sin que nadie los haya pensado como tal.

---

## Resumen de la clase

1. Segmentar = dividir la red en zonas de confianza y permitir **solo los flujos necesarios** entre ellas.
2. VLANs distintas no es lo mismo que aislamiento: el aislamiento lo dan las reglas y las pruebas.
3. **Quién inicia una conexión** es el detalle de seguridad más importante al evaluar una solución de respaldos.
4. NetBackup puede necesitar flujos en varios sentidos: eso no se asume, se **pide la matriz**.
5. Tres patrones para respaldos segmentados: media server intermedio, staging con push, y backup por hipervisor. Cada uno con distinto nivel de conectividad exigida.

## Preguntas de auto-evaluación
1. ¿Por qué "tenemos VLANs separadas" no responde por sí solo la pregunta de si hay segmentación efectiva?
2. ¿Qué riesgo concreto existe si la zona de respaldos puede iniciar conexiones hacia producción?
3. ¿Qué tres cosas pide un auditor para aceptar que una nueva arquitectura de respaldos no rompe la segmentación?

🏦 **En tu contexto:** la conversación de la reunión planteaba "crear un nuevo segmento de red para agentes". La objeción correcta no es rechazar la idea, sino exigir: (a) la matriz de comunicaciones de NetBackup, (b) reglas mínimas por flujo, (c) pruebas negativas de que la nueva zona no alcanza testing/desarrollo, y (d) que no se convierta en un segundo "camino a todo" como muchas veces lo es la red de gestión.
