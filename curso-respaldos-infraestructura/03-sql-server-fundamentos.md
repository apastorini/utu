# Clase 03 — SQL Server: fundamentos

## Objetivo
Entender qué es una base de datos relacional, cómo funciona SQL Server por dentro (instancias, archivos, memoria, transacciones) y, sobre todo, **cómo funciona el log de transacciones**, porque ahí vive el 80% de la lógica de los respaldos que discutimos.

---

## 1. Qué es una base de datos relacional

Es un sistema que guarda datos en **tablas** (filas y columnas) y garantiza reglas de consistencia entre ellas. Ejemplo bancario: una tabla `Cuentas` y una tabla `Movimientos`. Cuando se transfiere dinero de la cuenta A a la B, se debe debitar A **y** acreditar B. No puede ocurrir una cosa sin la otra.

Ese sistema (el motor) se llama **DBMS** (Database Management System) o SGBD. SQL Server es uno de ellos (de Microsoft); otros son Oracle, PostgreSQL, MySQL... y SAP ASE (ex-Sybase), que es de donde vino la confusión de nombres que hubo en tu reunión.

### SQL
El lenguaje con el que se le habla al motor: `SELECT`, `INSERT`, `UPDATE`... No necesitás programar en SQL para este curso, solo saber que **todas las operaciones sobre la base pasan por el motor**, que es quien decide qué se escribe en disco y cuándo.

---

## 2. Cómo se organiza SQL Server

### Instancia
Una **instancia** es "un SQL Server corriendo" en un servidor Windows. Un servidor Windows puede tener una instancia (la default, `MSSQLSERVER`) o varias con nombres (`SERVIDOR\CONTABILIDAD`). Todo lo demás (bases, seguridad, configuración) vive dentro de una instancia.

### Bases de datos de sistema
Toda instancia trae bases internas: `master` (catálogo del servidor), `msdb` (historial de respaldos y jobs — **esta la vas a usar mucho para auditar**), `model` y `tempdb` (trabajo temporal). Cuando audites, las excluyes y miras las bases "de usuario": las del sistema de negocio, etc.

### Los archivos de una base
Cada base de datos vive en archivos de disco:

| Archivo | Contenido | Extensión |
|---------|-----------|-----------|
| **Datos** | Las tablas, índices, el contenido real. Puede haber varios. | `.mdf` (principal), `.ndf` (secundarios) |
| **Log de transacciones** | El diario de todo lo que ocurre. **Uno por base.** | `.ldf` |

🏦 **Ejemplo de contexto:** la base del sistema core tiene su `.mdf` (o varios `.mdf`+`.ndf`) y su `.ldf`, todos dentro de discos de la VM (`.vmdk`, clase 01). Por eso un snapshot de la VM "agarra" tanto los datos como el log — y por ahí viene el problema de consistencia (clase 06).

---

## 3. Transacciones: la unidad de todo

### Qué es
Una **transacción** es un grupo de operaciones que debe completarse **todo o nada**. "Debitar A y acreditar B" es una transacción: si la segunda parte falla, la primera se deshace.

Las propiedades que garantiza un motor se resumen en **ACID**:
- **Atomicidad**: todo o nada.
- **Consistencia**: la base nunca queda en un estado inválido.
- **Aislamiento**: las transacciones en curso no se pisan entre sí.
- **Durabilidad**: si el motor dice "confirmada" (COMMIT), sobrevive a un corte de luz.

### COMMIT: el instante clave
Cuando la aplicación confirma una transacción, el motor hace algo fundamental: **primero escribe la transacción en el log de transacciones (el .ldf)**, y recién ahí le dice al cliente "listo, confirmada". Los datos de las tablas (.mdf) se actualizan *cuando el motor quiera*, posiblemente minutos después.

Esto se llama **write-ahead logging** (escribir primero el diario). ¿Por qué? Porque si el servidor explota justo después del COMMIT, con el log basta para rehacer lo prometido. **El log es la garantía de durabilidad.** Memorizá esto: es la razón de casi todo el diseño de respaldos.

Analogía: el log es el "libro de novedades del mostrador" — anotás rápido la operación (es barato: agregar al final de un archivo) y después, con calma, actualizás el archivo maestro (caro: páginas dispersas, índices). Si se corta la luz a mitad del archivo maestro, el libro te dice exactamente hasta dónde llegaste.

---

## 4. El log de transacciones: el protagonista

### Qué es y cómo funciona
El `.ldf` es un archivo circular que va anotando cada transacción, en orden, con su número de secuencia. Mientras una transacción no esté "respaldada de forma segura", el motor **no puede borrarla del log**.

### Cuándo se puede "reciclar" el espacio del log
El motor puede reutilizar el espacio del log (lo que se llama **truncar**, aunque no borra el archivo, solo libera el espacio interno) cuando:
- La transacción fue confirmada, **y**
- Ya existe una **copia de seguridad del log** que la protege (o la base está en modo de recuperación SIMPLE, ver abajo).

### Modos de recuperación
Cada base tiene un modo de recuperación que define esa política:

| Modo | Qué significa |
|------|---------------|
| **SIMPLE** | El log se recicla en cada checkpoint. No se puede recuperar a un punto del tiempo: solo al último respaldo completo. Para sistemas "desechables". |
| **FULL** | El log solo se recicla cuando se respalda. Permite recuperación point-in-time. **Es el modo de cualquier sistema bancario.** |
| **BULK_LOGGED** | Variante de FULL con menos logging en operaciones masivas; raramente conviene discutirla acá. |

### La trampa clásica que ya adelantamos
Si una base está en **FULL** y **nadie respalda su log**, el log **no se recicla nunca**: el `.ldf` crece y crece hasta llenar el disco. Y cuando el disco se llena, **producción se detiene** (la base no acepta más escrituras).

🏦 **Ejemplo de contexto:** si en la auditoría aparece un `.ldf` de decenas de gigas con `log_reuse_wait_desc = LOG_BACKUP`, significa que la cadena de respaldos de logs está fallando o atrasada. No es un detalle: es una bomba de tiempo de disponibilidad.

### Checkpoint
Periódicamente el motor hace un **checkpoint**: escribe a disco (.mdf) todas las páginas modificadas que tenía en memoria. Es el proceso que "vacía" la memoria hacia los archivos de datos. Los snapshots y los quiesces aprovechan el checkpoint para dejar el disco en un estado limpio (lo verás en la clase 06).

---

## 5. Memoria y disco: por qué "demora tanto"

### El buffer pool
SQL Server mantiene en RAM el **buffer pool**: las páginas de datos más usadas. Las escrituras a las tablas suelen quedarse primero en RAM. El rendimiento de una base depende mucho de cuánto vive en memoria vs. cuánto va a disco.

### Por qué esto importa para los respaldos
Cuando algo (un quiesce, un snapshot de VM, un VSS) le pide al motor "dejá todo consistente y en disco", el motor tiene que **vaciar el buffer pool a disco** (checkpoint). Cuanta más RAM tiene el servidor y más carga hay, más demora ese vaciado y más se siente. Un servidor con 128 GB de RAM y alta carga puede demorar decenas de segundos en vaciar — y ahí es cuando los mecanismos de congelamiento se quedan sin tiempo (clase 06).

### IOPS
Se llama **IOPS** (operaciones de I/O por segundo) a la velocidad de lectura/escritura del disco. Los respaldos compiten por IOPS con la carga normal. Un respaldo que lee todo el disco, o una consolidación de snapshot, "roba" IOPS a SQL Server y todo se pone lento. Por eso los picos de consumo "que no ocurren siempre": solo se sienten cuando varias cosas pesadas coinciden.

---

## Resumen de la clase

1. Una base relacional guarda datos en tablas y garantiza que las transacciones sean **todo o nada** (ACID).
2. Cada base vive en archivos: **datos (.mdf/.ndf)** y **log de transacciones (.ldf)**.
3. El motor escribe cada transacción **primero al log** (write-ahead): el log es la garantía de durabilidad.
4. En modo **FULL**, el log solo se recicla cuando se respalda. Sin respaldos de log, el `.ldf` crece hasta frenar producción.
5. El **buffer pool** y los **checkpoints** explican por qué los mecanismos de congelamiento (quiesce/snapshot) pueden demorar y fallar bajo carga.

## Preguntas de auto-evaluación
1. ¿Por qué el motor escribe primero al log y después a los archivos de datos?
2. ¿Qué le pasa a una base en modo FULL si nadie respalda su log durante una semana?
3. ¿Por qué un respaldo que vacía el buffer pool pega más fuerte en un servidor grande con mucha carga que en uno chico?

🏦 **Ejemplo de contexto:** con un motor como SQL Server 2022 en producción, estas piezas (modo FULL, cadena de logs, `.ldf` creciente) son las que hay que verificar primero en la auditoría. La base `msdb` te va a contar la historia completa de quién respaldó qué y cuándo.
