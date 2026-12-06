# Clase 08 — Recuperación y pruebas de restauración

## Objetivo
Un respaldo que **nunca se restauró** es una hipótesis, no una capacidad. Esta clase cubre cómo se recupera de verdad (VM, base granular, punto en el tiempo, recuperación rápida), qué verificaciones hacer después, y cómo organizar **pruebas** que demuestren capacidad.

---

## 1. RPO y RTO: los dos números que lo definen todo

| Concepto | Pregunta que responde | Ejemplo bancario |
|----------|----------------------|------------------|
| **RPO** (Recovery Point Objective) | ¿Cuántos datos estamos dispuestos a **perder**? | "Máximo 15 minutos de transacciones" → hay que respaldar logs cada ≤15 min |
| **RTO** (Recovery Time Objective) | ¿Cuánto tardamos en **volver a operar**? | "4 horas" → la restauración + validación no puede demorar más |

Reglas de oro:
- **El RPO efectivo es el que dan tus respaldos reales**, no el del documento. Si los logs fallan silenciosamente hace 3 días, tu RPO real es de días.
- **El RTO efectivo es el de la última prueba de restauración**, no el estimado. Restaurar una base de varios TB puede demorar muchas horas; si no se probó, se descubre en el desastre.
- Antes de diseñar la solución, hay que tener los dos números **aprobados por el negocio**. Sin ellos, cualquier arquitectura es un disparo al aire.

🏦 **Ejemplo de contexto:** un respaldo de 18 h tiene implicancia directa de RTO (restaurar es tan lento o más que respaldar) y la mezcla de cadenas amenaza el RPO (no se sabe hasta qué minuto se puede llegar). Primera pregunta formal a hacer: **¿cuál es el RPO/RTO requerido para el sistema core?**

---

## 2. Los cuatro tipos de recuperación (de más lento a más ágil)

### a) Recuperación completa de la VM
Se restaura la máquina entera (todos los `.vmdk`) desde la imagen de VMware. Para desastres totales. Lenta (todos los discos). No recupera la base "consistente" a menos que el snapshot haya sido application-consistent.

### b) Recuperación granular de base desde la imagen de VM
Si la política tiene Application Protection (o T-SQL Snapshots con `.bkm`), se puede **montar** la imagen de VM y extraer solo una base, restaurándola en el servidor. Con el `.bkm`, además se mantiene la cadena (NORECOVERY + logs → point-in-time). Mucho más ágil que restaurar la VM entera.

### c) Restauración nativa desde dumps (full + diff + logs)
El camino clásico: full + diferencial + logs aplicados en orden hasta el instante X. RTO depende del tamaño; el point-in-time es total. Es el estándar para la base productiva.

### d) Recuperación "ágil" / instant access
NetBackup permite **montar la imagen directamente** (Instant Access): la VM o la base se levantan **leyendo desde el MSDP** mientras se copian los datos de fondo. Con eso se puede tener la base **operando en minutos** (aunque degradada hasta terminar la copia) — es la herramienta para el RTO corto y para **extraer datos de emergencia** de una copia de hace horas.

> Esta es la "posibilidad de respaldo ágil/recuperación rápida" que conviene evaluar: no reemplaza a los dumps (la copia definitiva sigue tardando), pero **acorta el RTO drásticamente** y sirve para rescates puntuales.

---

## 3. La secuencia de restauración de una base (receta)

1. **Validar la cadena antes de empezar**: los `.trn` disponibles enlazan sin huecos (clase 04). Si hay hueco, se sabe **antes** de dejar la base a mitad de camino.
2. `RESTORE DATABASE` desde el full, **NORECOVERY**.
3. Diferencial (si aplica), **NORECOVERY**.
4. Logs en orden, **NORECOVERY**, hasta el último antes del instante objetivo.
5. Último log con **RECOVERY** (con `STOPAT` si corresponde).
6. **Validaciones post-restauración** (siguiente sección).
7. Si la base pertenece a un **AG**: restaurar fuera del grupo (quitarla del AG), y luego reintegrarla + resincronizar las secundarias (automatic seeding o full+log manual). Y tomar un full nuevo para re-fijar la cadena.

---

## 4. Validaciones post-restauración (la lista de salida)

Una base "abierta" no está lista. Checklist:

1. **DBCC CHECKDB**: integridad física (`PHYSICAL_ONLY` primero si es enorme).
2. **Usuarios huérfanos**: detectar y reparar con `ALTER USER ... WITH LOGIN` (los SIDs se desincronizaron al restaurar en otra instancia).
3. **Configuración**: MULTI_USER, propietario, Service Broker, Query Store en READ_WRITE.
4. **Estadísticas**: `sp_updatestats` (sin esto, consultas lentas el primer día).
5. **Conexión de la aplicación** y prueba funcional mínima (login, consulta crítica).
6. **Documentar el punto exacto** al que se llegó (LSN/hora) y qué transacciones quedaron fuera — eso es el **RPO real medido**.

---

## 5. Las pruebas: cómo se demuestra capacidad

### Tipos de prueba
| Prueba | Frecuencia | Qué demuestra |
|--------|-----------|---------------|
| **Smoke test** | Diaria/semanal (automática) | La copia es legible: `RESTORE VERIFYONLY` / restaurar a un entorno de test la última copia y abrir un SELECT crítico |
| **Restauración completa a test** | Mensual/trimestral | La cadena funciona; se mide RTO real |
| **Point-in-time** | Trimestral | Se puede llegar a un instante exacto; se mide RPO real |
| **Escenario de desastre** | Anual | VM completa + base + aplicación + usuarios, en un entorno limpio |

### El detalle que casi todos olvidan
- **Restaurar en otro servidor** implica: usuarios huérfanos, certificados **TDE** (clase 04), rutas de archivos distintas, versiones. Cada uno de esos detalles rompe la prueba si nunca se ensayó.
- **Registrar el resultado**: fecha, qué se restauró, tiempo insumido, RPO medido, problemas encontrados. Ese registro es la evidencia ante auditoría (y ante el directorio) de que la capacidad existe.

🏦 **Ejemplo de contexto:** en el caso de ejemplo se hizo una prueba de recuperación de VMs, bases y aplicaciones con "resultados funcionales" — es un buen punto de partida, pero no demuestra que **todos** los respaldos diarios sean consistentes ni que el point-in-time funcione. Propuesta concreta: convertir eso en un **calendario formal de pruebas** (mensual a test, trimestral point-in-time) con registro de RTO/RPO medidos.

---

## 6. Errores típicos en la fase de recuperación

1. Empezar a restaurar sin validar la cadena → base a mitad de camino sin poder avanzar.
2. Cerrar con RECOVERY antes de tiempo → no se pueden aplicar más logs.
3. Olvidar el tail-log (la cola del log si el servidor aún vive) → se pierde lo último.
4. No tener el certificado TDE en el destino → restauración imposible.
5. Restaurar la base **dentro del AG sin sacarla** → error Msg 3104.
6. No medir nada → "funcionó" sin saber RTO ni RPO reales.

---

## Resumen de la clase

1. **RPO/RTO aprobados por el negocio** son el punto de partida; el efectivo lo miden los respaldos reales y las pruebas.
2. Cuatro tipos de recuperación: VM completa, granular desde imagen, nativa por dumps, e **instant access** (ágil, para RTO cortos).
3. Restaurar = validar cadena → NORECOVERY encadenado → RECOVERY final → **checklist de validaciones**.
4. Las **pruebas periódicas** con registro de tiempos son la única evidencia real de capacidad.
5. Los detalles que rompen: usuarios huérfanos, TDE, AG, rutas. Se descubren ensayando, no leyendo.

## Preguntas de auto-evaluación
1. ¿Por qué el RPO "oficial" puede mentir? ¿Cómo se mide el RPO real?
2. ¿Qué aporta el Instant Access que un restore clásico no, y qué no puede reemplazar?
3. Restauraste la base en el servidor de contingencia y la aplicación no entra. ¿Cuáles son los tres sospechosos primeros?

🏦 **En tu contexto:** en la propuesta para la reunión, la sección de "verificación" debe incluir: smoke test automático diario, restauración mensual a testing, point-in-time trimestral, y medición formal de RTO/RPO. Es lo que convierte "creemos que funciona" en "lo demostramos el 15 de cada mes".
