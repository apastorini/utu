# Curso: Respaldos de infraestructura y bases de datos — de cero a profesional

**Contexto:** curso de formación general de cero sobre respaldos de infraestructura y bases de datos. Usa como hilo conductor un caso de ejemplo típico de una organización (un sistema core sobre SQL Server 2022 y VMware, respaldado con Veritas NetBackup).

**Cómo usarlo:**
- Las clases se leen **en orden**: cada una apoya en la anterior.
- Cada clase termina con: *Resumen*, *Preguntas de auto-evaluación* y un recuadro **"En tu contexto (caso de ejemplo)"**.
- No se asume conocimiento previo: si algo ya lo sabés, saltealo y volvé a la siguiente.

## Índice de clases

| # | Clase | Qué vas a aprender |
|---|-------|--------------------|
| 01 | [Fundamentos de virtualización](01-fundamentos-virtualizacion.md) | Qué es un hipervisor, una VM, un snapshot, un delta, CBT, los modos de transporte |
| 02 | [Redes y segmentación de ambientes](02-redes-y-segmentacion.md) | IPs, VLANs, firewalls, zonas, flujos, por qué la segmentación importa y cómo no romperla |
| 03 | [SQL Server: fundamentos](03-sql-server-fundamentos.md) | Qué es una base de datos relacional, instancias, archivos .mdf/.ldf, transacciones, el log |
| 04 | [SQL Server: el arte de respaldar](04-sql-server-respaldos.md) | Full, diferencial, log, LSN, cadena, COPY_ONLY, point-in-time, integridad, Always On |
| 05 | [Veritas NetBackup: arquitectura](05-netbackup-arquitectura.md) | Primary, media server, agente, MSDP, dedup, Accelerator, políticas, Status codes |
| 06 | [Backup de VM vs. backup de base](06-backup-vm-vs-backup-bd.md) | Quiesce, VSS, crash vs. application consistent, T-SQL Snapshots, convivencia de cadenas |
| 07 | [Caso práctico de ejemplo](07-caso-practico-ejemplo.md) | Todo aplicado en un caso ficticio: la ventana de 18 horas, un incidente de ejemplo, la mezcla de respaldos, la segmentación |
| 08 | [Recuperación y pruebas de restauración](08-recuperacion-y-pruebas.md) | RPO/RTO, restauración granular, instant access, usuarios huérfanos, TDE, pruebas |
| 09 | [Seguridad en los respaldos](09-seguridad-en-respaldos.md) | Ransomware, 3-2-1, inmutabilidad, media server intermedio, staging sin agente, privilegios |
| 10 | [Monitoreo y auditoría diaria](10-monitoreo-y-auditoria.md) | Qué vigilar, errores silenciosos, scripts, qué logs pedir y a quién |
| 11 | [Plan de mejora: cómo proponerlo](11-plan-de-mejora.md) | Cómo armar la propuesta, la reunión, las decisiones, el roadmap |
| 13 | [Tipos de red: DAS, NAS, SAN y variantes](13-tipos-de-red-almacenamiento.md) | Arquitecturas y protocolos de almacenamiento, y cómo definen los modos de transporte de los respaldos |

## Glosario rápido

Ver [12-GLOSARIO.md](12-GLOSARIO.md) para buscar cualquier término al vuelo.

## Convenciones

- 🏦 **En tu contexto (caso de ejemplo)**: cómo aplica cada concepto a un caso típico de una organización.
- ✅ **Punto clave**: lo mínimo que tenés que retener de la clase.
- 🔍 **Ejercicio**: algo que podés hacer o pensar para fijar el concepto.
