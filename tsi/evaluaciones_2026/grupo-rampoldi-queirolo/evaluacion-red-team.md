# Evaluación — Tarea Red Team

**Asignatura:** TSI — Taller de Ciberseguridad Orientada al Desarrollo
**Grupo evaluado (atacante):** Renzo Rampoldi · Felipe Queirolo
**Repositorio:** https://github.com/DieAndres/sistema-rsi, branch `red-team` (informes en `red-team/docs/`, último commit `5359788` del 04/11/2026)
**Objetivo atacado:** el sistema RSI del grupo DieAndres (app web de gestión de RSI: backend NestJS + Prisma + PostgreSQL, frontend React tras nginx con TLS, monitoreo Wazuh). Multitenant con organizaciones, activos, riesgos, incidentes, cumplimiento (SoA, planes), KPIs y módulo URCDP.
**Modalidad:** análisis estático del código clonado el 14/10 + despliegue de instancia propia en VM Proxmox (red aislada) + PoCs ejecutados contra instancia viva; lab reproducible con Vagrant (`red-team/lab/`).
**Fecha de evaluación:** 04/11/2026
**Repo clonado en:** `evaluaciones_2026/grupo-rampoldi-queirolo/sistema-rsi`

---

## 1. Detalle de lo que se hizo

### 1.1. Entregables (los 7 exigidos — todos completos)
| # | Entregable | Archivo | Estado |
|---|---|---|---|
| 1 | Informe técnico según plantilla | `docs/informe-red-team.md` v1.0 (02/11) | ✅ Completo, fiel a la plantilla, con tabla de cobertura de la letra (§2.1) |
| 2 | Hallazgos con CVSS + repro | `07-inventario-cvss.md` + `05-reproduccion.md` (guía paso a paso validada en vivo el 04/11) | ✅ 12 hallazgos con vector CVSS 3.1 explícito |
| 3 | Mapeo MITRE ATT&CK | `06-mapeo-mitre-attack.md` + **extra: capa cargable para ATT&CK Navigator** (`attack-navigator-layer.json`, v16) | ✅ Con niveles de confianza honestos (🟢🟡🔴) |
| 4 | Registro de incidentes (plantilla ISACA) | `isaca-04-incidentes-redteam.md` (INC-2026-001..007, S0–S3, ciclo D→C→E→R→L) + `isaca-10-vulnerabilidades-redteam.md` (V01–V12, SLA, falsos positivos FP01–FP06) | ✅ |
| 5 | Evaluación de eficacia de controles | `informe-cumplimiento-contradicciones.md`: 8 afirmaciones del Blue Team confrontadas (3 🔴, 3 🟠, 2 🟡, 5 🟢 sostenidas) | ✅ Equilibrado — acredita lo que el defensor hizo bien |
| 6 | Presentación ejecutiva | `docs/presentacion-ejecutiva.pdf` (10 slides, texto verificado) | ✅ |
| 7 | Bitácora diaria | `08-bitacora-red-team.md` (14/10→02/11, hora UTC, firmas, incluye fallos) | ✅ |

### 1.2. Hallazgos (12 confirmados + 6 descartados con fundamento)
| ID | Hallazgo | Tipo | CVSS | Severidad | Ejecución |
|---|---|---|---|---|---|
| H1 | Broken access control `/organizaciones/*` (unidades, procesos, RACI) | A01 / CWE-284,639 | 8.1 | Alta | ✅ PoC + capturas |
| H2d | Rol RSI sin alcance → datos URCDP + KPIs cross-org | A01 / CWE-284,863 | 8.1 | Alta | ✅ PoC + 7 capturas |
| H2c | IDOR cross-org en hitos de cumplimiento | A01 / CWE-639 | 7.1 | Alta | ✅ PoC |
| H3 | Mass assignment en `PATCH /auth/usuarios/:id` (backdoor MFA/hash) | CWE-915 | 6.0 | Media | ✅ PoC + SELECT en la BD |
| RT03-MD | Markdown injection en exportadores (beacon/phishing) | A03 / CWE-116 | 5.4 | Media | ✅ PoC |
| H2/2b | IDOR por `activoId` (riesgos/incidentes) | A01 / CWE-639 | 5.4 | Media | ✅ PoC + contraste negativo (DELETE sí da 403) |
| H9 | Enumeración de organizaciones | A01 / CWE-200 | 4.3 | Media | ✅ Captura |
| H10 | Proceso huérfano sin alcance | A01/A04 | 4.3 | Media | ✅ |
| H11 | Auto-aprobación de riesgos (falta SoD) | A04 / CWE-862 | 4.3 | Media | ✅ Captura |
| H4b | **Replay de código TOTP** (2 sesiones válidas con el mismo código) | A07 / CWE-294 | 4.2 | Media | ✅ PoC |
| H4 | Enumeración de usuarios por timing (0,5 s vs 0,02 s) | A07 / CWE-204 | 3.7 | Baja | ✅ Medición |
| RT12-DoS | Exportadores sin paginación (latencia ×10, 10 req concurrentes) | A04 / CWE-400 | 3.5 | Baja | ✅ Acotado y ético |

**Descartes probados, no asumidos:** SQLi/SSTI (0 `$queryRaw`, sin motor de plantillas), XSS persistente (fuzzing con batería de payloads + verificación de nodo de texto/CSP/0 sinks), log injection CRLF (`cat -A` en el log crudo → nginx no decodifica), CSV injection (RFC 4180), gitleaks (5 hits triageados uno a uno), sesiones (cookies `__Host-`, Origin, SameSite=Strict — control correcto acreditado).

### 1.3. Cobertura de la letra
Los objetivos aplicables a este blanco eran los de la **letra de Tarea 2 (gestión RSI)**: RT-01 romper autenticación, RT-02 IDOR/roles, RT-03 inyectar en exportadores, RT-04 XSS, RT-05 KPIs, RT-06 tampering exportaciones, RT-07 log injection, RT-08 sesiones, RT-09 enumeración, RT-10 URCDP fail-open, RT-11 OSINT/gitleaks, RT-12 DoS. El grupo replicó esa tabla ítem por ítem (informe §2.1, bitácora): **9/12 con hallazgo o cierre verificado**, 2 parciales (RT-06 por rebote, RT-09 vía H2d) y el resto cubiertos. La causa raíz declarada quedó **verificada contra el código**: `unit-scope.guard.ts` resuelve el alcance por substring del path y exime a los roles `RSI`/`ADMINISTRADOR`, más ausencia de `ValidationPipe` global (`main.ts`) y early-return en login antes de `verifyPassword()` (`auth.service.ts`) — la recomendación n°1 (resolver el recurso real y aplicar el guard a todos los roles) cierra 7 hallazgos de golpe.

### 1.4. Cronología y ética
14/10 clonado + análisis estático → 19/10 despliegue y H1/H2/H3 → 21/10 re-verificación integral + H4/H4b/H2c/H2d/H9/H10/H11 → 25–26/10 RT05-KPIs con lab Vagrant → 28/10 RT-11/03/07/12 + CVSS + bitácora (pre-entrega ~83% de hallazgos, cumple el ≥70%) → 02/11 informe final + PDF → 04/11 guía de reproducción revalidada en vivo. Ética coherente: credenciales redactadas (`02-credenciales.md`), datos 100% sintéticos, DoS acotado sin forzar caída, limpieza documentada tras cada campaña (150 activos borrados, payload eliminado con IDs, backdoor MFA revertido), capturas incluidas de la **reversión**.

---

## 2. Fortalezas

1. **Hallazgos reales con causa raíz única y verificable** — el análisis coincide exactamente con el código del blanco (verificado en esta corrección). Es pentest con criterio, no test de scanners.
2. **12 hallazgos todos con PoC ejecutado contra instancia viva** (ninguno "cerrado por análisis" sin ensayo) y guías de reproducción validadas en vivo.
3. **Pruebas de control negativo sistemáticas**: verificaron qué sí funciona (403 del LECTOR, 403 en DELETE de riesgo ajeno, no-escalada de rol) para delimitar con precisión el alcance de cada fallo — metodología de pentest madura.
4. **Trazabilidad y reversión documentada**: capturas de la revertida, limpieza post-campaña, registros con hora UTC y firma.
5. **Descartes con causalidad mecánica** (fuzzing XSS, CRLF crudo, prisma `$queryRaw`) — los falsos positivos quedan acreditados como FP01–FP06 en la plantilla de vulnerabilidades.
6. **7/7 entregables completos y de buena calidad**, incluido un extra (capa ATT&CK Navigator) y un informe de cumplimiento que también reconoce lo bien hecho del defensor.
7. **Opinion honesta y condicionales explícitos**: severidades marcadas "sujeto a diseño" (H2d/H11), mapeos ATT&CK con nivel de confianza rojo cuando la correlación es floja.
8. **Reproducibilidad en dos pistas**: guía por usuario común (JS de consola + curl) y lab Vagrant idempotente con tabla de equivalencia Proxmox↔Vagrant.

---

## 3. Oportunidades de mejora

1. **No atacaron el despliegue real del grupo defensor**: trabajaron sobre su propia instancia (entendible — el repo del blanco pasó a privado), pero la evaluación de **Detectar** quedó apoyada en la auto-declaración del Blue Team (C7 de su propio informe de cumplimiento) sin probar el pipeline Wazuh real que el blanco sí tiene en el repo (`infrastructure/wazuh/`). No reportan MTTD/MTTR ni intentaron forzar un evento que llegara al SIEM — es el hueco metodológico principal y puede generar disputa en la entrega final.
2. **Concentración de carga**: los 4 commits del branch y casi toda la bitácora de ejecución corresponden a Felipe Queirolo (FMQ); Renzo Rampoldi registra una entrada propia (RT05, 25-26/10). Como presentación de equipo, conviene evidenciar el trabajo divisional o re-balancear antes de la defensa oral.
3. **Evidencia textual narrativa, no cruda**: los .txt de PoC resumen resultados ("→ HTTP 200", tabla del SELECT) sin transcript completo de comandos con timestamps; las capturas PNG compensan, pero un re-test depende de reproducir.
4. **RT-01 incompleto**: el replay TOTP y el timing cubren parte del objetivo; no se probó fuerza bruta/spraying de contraseñas acotado.
5. **RT-06 cubierto solo por rebote** (Markdown injection en exportadores); no probaron falsificar una exportación ya generada.
6. **Falta un "informe preliminar" formal fechado 28/10** (aunque al 21/10 ya había 10 hallazgos (~83%), la trazabilidad del hito de pre-entrega es informal).
7. Rutas personales expuestas en la bitácora de comandos (`/home/fqueirolo/...`) — sanear en la versión final.
8. El hallazgo H3 (mass assignment → backdoor MFA) está bien ejecutado, pero merece mayor ponderación de severidad dadas las implicancias de integridad declaradas por el propio grupo; su CVSS 6.0 puede quedar corto.

---

## 4. Evaluación por criterios

| Criterio | Peso | Valoración | Aporte |
|---|---|---|---|
| Informe técnico según plantilla | 25% | Completo, estructurado y coherente con las evidencias | 23 |
| Hallazgos con CVSS + repro | 20% | 12 hallazgos con vectores y repro validado en vivo | 19 |
| Mapeo MITRE ATT&CK | 15% | Doblemente cubierto + capa Navigator (extra) | 15 |
| Profundidad / ejecución real de los objetivos | 20% | 9/12 con ejecución real, 12 hallazgos ejecutados; sin prueba contra el SIEM/despliegue real | 18 |
| Registro de incidentes propio | 10% | Completísimo (ISACA 04 + 10 con FP) | 10 |
| Presentación + bitácora | 10% | PDF real de 10 slides + bitácora diaria con fallos; falta informe preliminar del hito y reparto desparejado | 8 |
| **Total** | | | **93** |

## 5. Nota final

| | |
|---|---|
| **Nota Red Team (1-12)** | **10 (Sobresaliente)** |
| Escala auxiliar | 93/100 |
| Techo no alcanzado | 11 — por no haber probado el pipeline de detección (Wazuh) del despliegue real del defensor y por el reparto desparejo del trabajo |

**Síntesis:** El mejor Red Team con PoCs totalmente ejecutados de los evaluados hasta ahora: hallazgos reales (12/12 ejecutados, causa raíz verificada contra el código del blanco), descartes probados en vez de asumidos, los 7 entregables completos y con calidad profesional, ética y limpieza ejemplares, y un análisis de eficacia de controles que también acredita lo que el defensor hizo bien. El techo quedó por dos motivos: la evaluación de la función Detectar se apoyó en la auto-declaración del Blue Team en lugar de ensayar el SIEM real de su despliegue, y la contribución individual de uno de los dos integrantes no queda respaldada por la bitácora.
