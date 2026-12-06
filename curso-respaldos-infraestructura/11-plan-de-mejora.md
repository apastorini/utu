# Clase 11 — Plan de mejora: cómo proponerlo y decidirlo

## Objetivo
Convertir todo el curso en una **propuesta accionable**: el orden de las decisiones, cómo presentarlas en la reunión, qué condiciones exigir, y el roadmap con hitos verificables. Pensada para quien ocupa el rol de seguridad (RSI) en la organización.

---

## 1. El principio de diseño que ordena todo

> **La segmentación es un requisito de diseño, no una concesión.** La solución técnica se elige dentro de ese marco, no a pesar de él.

De este principio se deducen todas las decisiones en cascada:
1. Separar los dos trabajos (máquina y base) — reduce qué necesita conectarse.
2. Preferir la mínima conectividad — staging con push antes que agente bidireccional.
3. Cualquier conectividad nueva se **demuestra** (matriz + reglas + pruebas negativas).
4. La integridad de la cadena se audita — no se confía en "verde".

---

## 2. El roadmap por fases

### Fase 0 — Diagnóstico (sin cambios, cero riesgo, días)
Objetivo: reemplazar hipótesis por hechos.
- Pedir la evidencia de la clase 10 (9 ítems, 4 dueños).
- Confirmar: ¿AG? ¿quién es el dueño de la cadena? ¿qué corrió durante el incidente?
- Medir: duración real, GB leídos, modo de transporte, CBT, snapshots abiertos.
- **Entregable:** un documento de 2 páginas: hechos encontrados + hipótesis descartadas.

### Fase 1 — Optimización sin tocar diseño (semanas, bajo riesgo)
Objetivo: matar las 18 h con la arquitectura actual.
- Consolidar snapshots huérfanos (ventana coordinada).
- Verificar/habilitar CBT + Accelerator; un full con *forced rescan* para reconstruir mapa.
- Forzar transporte SAN/HotAdd y alertar si cae a NBD.
- Programar respaldos fuera de ventanas batch; **prohibir respaldos manuales fuera de ventana** sin autorización (lección clásica de los incidentes).
- **Entregable:** ventana de respaldo medida antes/después. Meta realista: de 18 h a pocas horas.

### Fase 2 — Separación de responsabilidades (la decisión clave)
Objetivo: un solo dueño de la cadena + cada respaldo con su propósito.
- Decidir el dueño de la cadena del sistema core (recomendado: los dumps/logs nativos del motor).
- La política VMware pasa a **COPY_ONLY** (o deja de tocar la base) — cambio coordinado con DBAs, con auditoría de cadena los días siguientes.
- Si corresponde por versión: evaluar T-SQL Snapshots (NBU 10.2+, cliente 10.2+, cuenta con sysadmin) como forma de tener copias de VM *consistentes* sin VSS.
- **Entregable:** 30 días de auditoría diaria verde + una restauración point-in-time de prueba.

### Fase 3 — Arquitectura de conectividad (con Redes/Infraestructura)
Objetivo: cumplir la restricción de segmentación con diseño demostrado.
- Pedir la **matriz de comunicaciones** de NetBackup (versión exacta).
- Evaluar en este orden: (a) staging con push desde producción; (b) media server intermedio con flujos mínimos; (c) nuevo segmento — solo si (a)/(b) no alcanzan, y con aislamiento demostrado.
- Reglas de firewall por flujo + pruebas negativas entre zonas + credenciales segregadas.
- **Entregable:** documento de arquitectura aprobado por Redes + Seguridad, con matriz y pruebas.

### Fase 4 — Operación y resiliencia (continua)
- Auditoría diaria automatizada (script de las 3 capas, reporte con dueño).
- Calendario de pruebas: smoke diario, restauración mensual a testing, point-in-time trimestral, escenario anual.
- Inmutabilidad de al menos una copia + duplicación a segunda ubicación (3-2-1).
- Definir RPO/RTO formales del sistema core y medir los reales en cada prueba.
- **Entregable:** reporte mensual de capacidad demostrada (no "creemos").

---

## 3. Cómo presentar las decisiones en la reunión

### Las cinco condiciones para aprobar cambios (tu marco como RSI)
1. Demostrar que el respaldo de la base es **consistente y recuperable** (restauración point-in-time probada).
2. Demostrar que el respaldo de VM **no afecta la estabilidad** (sin quiesce sobre la base; consolidaciones en ventana).
3. Presentar la **arquitectura con matriz de flujos** y reglas por flujo.
4. Verificar con **pruebas** que no hay movimiento lateral entre ambientes.
5. Demostrar que un compromiso del sistema de respaldos **no puede destruir todas las copias** (inmutabilidad + segregación).

### Frases preparadas (según el tono de la reunión)
- *Apertura:* "Propongo separar el respaldo de la máquina del respaldo de la base. Hoy una sola política intenta hacer dos trabajos y es la causa probable de los picos y de las 18 horas."
- *Sobre el quiesce:* "Probar sin quiesce sirve para SO y binarios, pero no asumamos que la base queda consistente: eso lo garantiza el dump nativo, y de eso tenemos que estar seguros con una restauración probada."
- *Sobre la red:* "No opongo un media server intermedio; pido la matriz de comunicaciones de la versión de NetBackup y reglas por flujo. Que el agente inicie la conexión no garantiza aislamiento por sí solo."
- *Sobre el nuevo segmento:* "No lo apruebo como primera opción. Antes: staging con push desde producción, que exige mínima conectividad. Si se necesita agente, media server segregado con aislamiento demostrado."
- *Cierre:* "Cinco condiciones: base recuperable probada, VM estable, matriz de flujos, sin movimiento lateral verificado, y copias que un compromiso no pueda destruir."

### Los datos que conviene llevar a la reunión (de la Fase 0)
- Duración y GB de los últimos jobs (¿leyó todo? ¿por qué transporte?).
- Lista de snapshots abiertos.
- Output de `msdb` (¿hay snapshot sin COPY_ONLY? ¿logs atrasados?).
- Eventos del día del incidente.

Con datos, la discusión deja de ser de opiniones.

---

## 4. Gestión de riesgos del propio plan

| Riesgo del plan | Mitigación |
|-----------------|------------|
| Cambiar la política y romper la cadena | Cambios solo con DBAs en ventana + auditoría intensiva posterior + full de control después de cualquier restauración |
| El media server termina siendo puente | Pruebas negativas formales antes de producción; revisar trimestralmente |
| La auditoría se arma y nadie la mira | Dueño asignado + reporte a un canal con personas concretas |
| "Ya lo probamos" sin registro | Exigir evidencia con fecha (la bitácora es el estándar) |
| Presión por rapidez tras un incidente | El roadmap ya está pre-acordado; en crisis se ejecuta, no se improvisa |

---

## Resumen de la clase

1. Principio rector: **segmentación como requisito de diseño**; todo lo demás se elige dentro de ese marco.
2. Cinco fases: diagnóstico → optimización → separación de responsabilidades → arquitectura de conectividad → operación/resiliencia.
3. La decisión clave es el **dueño de la cadena**; el resto (COPY_ONLY, T-SQL Snapshots, staging) se deduce de ahí.
4. En la reunión: cinco condiciones verificables + frases preparadas + datos de la Fase 0.
5. Cada fase tiene **entregable con evidencia**; nada se aprueba "por declarado".

## Preguntas de auto-evaluación
1. ¿Por qué la separación de responsabilidades (Fase 2) viene antes del diseño de red (Fase 3)?
2. ¿Qué entregable demuestra que la Fase 1 funcionó?
3. ¿Cuáles son las cinco condiciones de aprobación y quién las verifica?

🏦 **Ejemplo de contexto:** con este roadmap tenés la agenda de la próxima reunión y las siguientes: primero los datos (Fase 0), después la separación, y recién entonces la discusión de red con la matriz en la mano. Así la segmentación deja de ser un veto y pasa a ser el marco en que se diseña.
