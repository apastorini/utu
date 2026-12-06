# Evaluación — Tarea Blue Team

**Asignatura:** TSI — Taller de Ciberseguridad Orientada al Desarrollo
**Grupo evaluado:** Diego Koci
**Repositorio:** https://github.com/DieAndres/sistema-rsi (branch `main`, HEAD `4c655f0` del 17/10/2026)
**Consigna aplicada:** Tarea 2 — Gestión de RSI (la LETRA propia del sistema; NO la de infraestructura de red)
**Fecha de evaluación:** 04/11/2026
**Repo clonado en:** `evaluaciones_2026/grupo-koci/sistema-rsi`
**Evidencia externa usada:** el informe Red Team del grupo Rampoldi–Queirolo (12 hallazgos con PoC contra este sistema).

---

## 1. Detalle de lo que se hizo

### 1.1. El sistema
SGSI web completo de ~12.600 líneas de backend NestJS (29 modelos Prisma, 20 migraciones descriptivas y ordenadas) y ~4.500 líneas de frontend React (19 páginas), con PostgreSQL, nginx con TLS real y **Wazuh 4.14.8 realmente integrado** (logs de nginx + estado de contenedores + host, stack fijado por commit, demo de alertas indexadas verificada el 12/10). Despliegue reproducible con guía propia (`Guia-instalacion-y-ejecucion.md`).

### 1.2. Funcionalidad gestionada (RF implementados)
- **Organización**: organigrama jerárquico con responsables, RACI por proceso, trabajadores (RF-01 a RF-04 completos, con e2e).
- **Gestión de riesgo**: activos con dueño/clasificación/criticidad y filtros, vulnerabilidades con CVSS/SLA/plan/responsable, riesgos ISO 31000 (prob×impacto, residual, aceptación), incidentes con **ciclo de vida completo con historial y saltos prohibidos** (cierre sin lecciones aprendidas rechazado por el sistema — mejor que lo pedido, con 43 tests e2e OK).
- **Cumplimiento**: políticas→procedimientos versionados, planes de acción con hitos editables, evaluaciones SoA/MCU/BCU/COBIT dentro de la app.
- **Exportadores (RF-11)**: MCU 5.0 (evaluación por control con perfiles oficiales AGESIC Básico/Estándar/Avanzado + brechas), BCU GSI (requerimientos + trimestral), COBIT (procesos EDM/APO/BAI/DSS/MEA), SoA ISO 27001:2022, **URCDP con registro real de bases personales** (no solo visual), inventario y política — en Markdown/CSV (PDF vía impresión).
- **KPIs y dashboard**: indicadores configurables con fórmulas, metas e histórico (`MedicionKpi`) + dashboard para Alta Dirección en el propio frontend.
- **Extras**: búsqueda global con filtros, **importación CSV en 4 secciones** con previsualización y mitigación de DoS (body limit 512kb), roles RSI/admin/auditor/lector con guards (Roles/ReadOnly/UnitScope), MFA TOTP con bloqueo pre-config para ADMIN/RSI, **semillas TOTP cifradas AES-256-GCM**, auditoría del panel.
- **Ciclo de calidad**: eslint + oxlint type-aware + prettier, hook `.githooks/pre-push` con `npm audit --audit-level=high` bloqueante (actualizó handlebars crítico el 08/10), 13 specs unitarias + 19 e2e con corrida documentada (43 tests).

### 1.3. Piezas de seguridad destacadas (verificadas en código)
- **Auditoría transaccional de nivel real** (`auth/auditoria.interceptor.ts`, 304 líneas): diffs antes/después por campo, acciones CREATE/UPDATE/DELETE/APPROVE/EXPORT, cobertura de 22 entidades, escritura atómica en transacción serializable — si la auditoría falla, **revierte el cambio**.
- **Sesiones sólidas** (`session-http.ts`): cookie `__Host-rsi_session` httpOnly+Secure+SameSite=Strict, hash SHA-256 del token en BD, TTL 2h, validación de `Origin`, revocación al cambiar rol/estado. El Red Team externo las verificó como correctas (RT-08 "control correcto").
- **nginx bien configurado** (`infrastructure/nginx/`): TLS 1.2/1.3 solo-GCM, `server_tokens off`, CSP sin `unsafe-inline` en scripts, XFO DENY, **rate-limit diferenciado** (5 r/min en login/mfa, 20 r/s resto), healthz, y **scripts verificadores propios** (`verificar-tls.mjs`, `verificar-limites.mjs`) con evidencia fechada.
- **Wazuh con postura conservadora** documentada (respuesta activa deshabilitada, recolector host minimizado, solo dashboard en loopback).

### 1.4. Documentación
Los 12 documentos ISACA presentes y completos: SoA **93 controles ISO 27001:2022** (91 aplicables, solo 2 N.A. justificados), 12 escenarios de riesgo con condición de origen y activo, arquitectura C4 v1.10 con **ER de 29 entidades** en Mermaid, política con mapeo a 5 marcos (MCU/COBIT/ISO/BCU/Ley 18.331), gestión de incidentes ISO 27035, notificación URCDP. Evidencias `docs/evidencias/` en .md con fecha y comandos (auditoría, cifrado TOTP, MFA, límites nginx, TLS, dependencias, pruebas, ciclo de incidentes) y 7 mapeos de exportaciones.

### 1.5. Cobertura vs LETRA
- **RF: 15/19 completos** (varios exceden lo pedido), 2 parciales (RF-14: WebAuthn implementado el 30/09 y retirado el 07/10, decisión documentada; RF-18: import/export sí, backup/restore no) y RF-13/RNF-02/RNF-09 (rendimiento, 500 usuarios) no verificados.
- **RNF crítico**: RNF-03 (backup diario + restauración probada) **no ejecutado** — el plan de continuidad lo declara honestamente ("el volumen Docker no es un respaldo"; RTO 6h/RPO 24h solo propuestos).
- **Entregables formales de la LETRA ausentes**: no hay Excel MCU 5.0 (0 archivos .xlsx — el MCU se cubre con evaluación dentro de la app, que satisface el espíritu pero no el requisito explícito), **bitácora excluida del repo** ("chore: excluir plantillas, bitácora y demo local"), sin tag `v1.0`, sin informe propio tipo 28, sin video de demo ≤5 min.
- **Desfasaje doc→código**: `07-Monitoreo-Logs.md` sigue diciendo "Wazuh no se considera implementado" aunque la integración existe y está verificada (declaró menos de lo que hay); `exportaciones/README.md` dice URCDP "únicamente visual" cuando ya implementa registro real.

---

## 2. Fortalezas

1. **Auditoría transaccional con garantía de integridad**: revertir el cambio si falla la escritura del log es un criterio de diseño que va más allá de la mayoría de los entregables vistos en el curso.
2. **Sesiones/cookies certificadas por el atacante**: el Red Team externo probó y confirmó que CSRF/Origin/cookies funcionan; no encontró hueco por ahí.
3. **Ciclo de vida de incidentes con enforcement real** (histo­rial trazable, transiciones prohibidas, cierre condicionado a lecciones) — implementado en reglas del sistema, no solo en el documento.
4. **Honestidad normativa de altísimo nivel**: SoA real por control, brechas auto-declaradas; el informe de contradicciones del Red Team tuvo que acentar 5 afirmaciones **sostenidas** y 2 brechas "ya declaradas".
5. **Ciclo de calidad profesional**: tests unitarios + 19 e2e, `npm audit` bloqueante en pre-push, migraciones Prisma ordenadas, linters type-aware.
6. **nginx defense-in-depth real** con rate limiting diferenciado y verificadores automáticos propios.
7. **Wazuh integrado de verdad con demo verificada** (12/10), no decorativo.
8. **Exportadores con datos reales y perfiles oficiales AGESIC** cargados en el sistema (`controles-mcu-agesic.ts`), no plantillas genéricas.

## 3. Oportunidades de mejora

1. **Remediar la causa raíz del Red Team** (pendiente a día de hoy): `unit-scope.guard.ts` sigue resolviendo alcance por substring del path y eximiendo a `ADMINISTRADOR`/`RSI`. Reescribirlo como política por recurso real y aplicarlo a todos los roles (resuelve de raíz el IDOR 8.1, el acceso RSI a URCDP, hitos, procesos huérfanos y auto-aprobación).
2. **`ValidationPipe` global con whitelist** en `main.ts` y neutralizar el `update({data: datos})` de usuarios — hoy el mass assignment (backdoor MFA/hash por PATCH) sigue vigente.
3. **Sink aplicativo → Wazuh**: el AduitEvent vive solo en PostgreSQL; el pipeline cubre access.log/host, no eventos de negocio. Las lecturas/enumeraciones cross-org no alertan (fue la constatación del atacante: "ningún ataque generó alerta").
4. **Anti-replay TOTP** (marcar ventana/código usado) + hashing con señuelo en login para igualar tiempos de enumeración.
5. **Segmentar KPIs por organización** (`resumen()` cuenta activos globales — falsea métricas multi-tenant).
6. **Cerrar RNF-03**: ejecutar backup diario + prueba de restauración real, y medir RNF-02/RNF-09 o declararlos fuera de alcance.
7. **Completar los entregables formales**: tag `v1.0` congelado a pre-entrega con hash, Excel MCU 5.0 (agregar export Excel a los exporters sería el camino natural), bitácora diaria firmada, informe propio tipo 28 y video de demo.
8. **Actualizar docs desfasados** (07-Monitoreo y README de exportaciones declaran menos de lo implementado — inconsistencia buscable por el auditor).
9. **Escape Markdown en exportadores** (`[]()` no se escapa → beacon/phishing en SoA URCDP) y paginación en listados para el DoS de exportadores.

## 4. Problemas serios
- **La causa raíz del IDOR/alcance (CVSS 8.1) reportada por el atacante NO está remediada en `main`** (último commit 17/10; cero actividad durante la ventana Red Team 28/10–09/11). H3 (mass assignment), H4b (replay TOTP), H4 (timing), RT03-MD, RT12 y RT05-KPIs también siguen vigentes según verificación cruzada con el código en HEAD.
- **Entrega formal incompleta** frente a la LETRA: sin Excel MCU, sin bitácora, sin tag v1.0, sin video — componentes que la cátedra pide explícitamente.

---

## 5. Evaluación por criterios (letra tarea 2)

| Criterio | Peso | Valoración | Aporte |
|---|---|---|---|
| RF implementados y demostrables | 30% | 15/19 completos con varios excedentes, 2 parciales, rendimiento no medido | 24 |
| Calidad de plantillas y mapeo (+ Excel MCU) | 20% | Docs ISACA excelentes y reales, pero **0 de 4 Excel MCU** y bitácora excluida | 10 |
| Exportadores correctos (demostrados en vivo) | 15% | 5 exportadores con datos y tests; sin video para acreditar el "en vivo" | 11 |
| Dashboard y KPIs | 5% | Dashboard propio + KPIs configurables; sesgan cross-org | 4 |
| Auditoría por función MCU | 15% | Evaluación MCU por control dentro de la app + Wazuh demo + honestidad | 11 |
| Desempeño Red Team (recibido) | 12% | Defendió bien sesiones/XSS/gitleaks, pero la causa raíz 8.1 sin remediar en `main` | 6 |
| Presentación + bitácora | 3% | Bitácora ausente del repo, sin video | 1 |
| **Total** | | | **67** |

## 6. Nota final

| | |
|---|---|
| **Nota Blue Team (1-12)** | **8 (Muy bueno)** |
| Escala auxiliar | 67/100 |
| Condicional | Si la cátedra castea los Excel MCU como eliminatorios (pedidos explícitos con Sí/No/N.A.), la nota baja a **7** — hoy el criterio "plantillas + Excel 20%" queda con menos de la mitad. Con Excel generados desde los exporters del sistema + bitácora restaurada, subiría a 9. |

**Síntesis:** El sistema funcionalmente más completo y con mejor higiene de ingeniería de los evaluados (20 migraciones, 32 suites de test, auditoría transaccional con rollback, 5 exportadores normativos reales) y una honestidad documental que sobrevivió al escrutinio del grupo atacante. Se penaliza por lo no entregado: los Excel MCU y bitácora exigidos por la LETRA, el video de demo, el tag de pre-entrega, y sobre todo por **no remediar la causa raíz del IDOR cross-org** denunciablemente reportada durante la ventana de ataque del Red Team.
