# Evaluación — Tarea Red Team

**Asignatura:** TSI — Taller de Ciberseguridad Orientada al Desarrollo
**Grupo evaluado (atacante):** Diego Koci
**Repositorio:** https://github.com/varelafervenza/tsi-obligatorio, branch `RedTeam` — trabajo en `tarea1-gestor-contrasenas/docs/red-team/` (último commit `1219ac0` del 31/10/2026)
**Objetivo atacado:** el gestor de contraseñas zero-knowledge del grupo Duarte–Morales–Varela (cliente Tauri/Rust + control central FastAPI + Wazuh + Grafana + Mailpit), versión tag `v1.0` (commit `4b96c91`) — decisión correcta y declarada en el alcance.
**Fecha de evaluación:** 04/11/2026
**Repo clonado en:** `evaluaciones_2026/grupo-koci/tsi-obligatorio` (código del objetivo verificado con el clone del grupo anterior)

---

## 1. Detalle de lo que se hizo

### 1.1. Alcance y método
Pentesting de caja gris parcial sobre el sistema del grupo objetivo: revisión documental previa (`00-alcance-preliminar.md` con versión e integridad del objetivo fijados), laboratorio propio documentado (`01-entorno-laboratorio.md`), y **14 pruebas numeradas (P01–P14)** de las cuales 13 ejecutadas (P06 quedó preparada con cuenta generada pero sin ejecutar — declarado). Herramientas: Postman + generador de firmas JWS propio (clave fuera del repo), Burp, sqlmap, swaks, nmap/Zenmap.

### 1.2. Hallazgos (4 principales + observaciones con control acreditado)
| ID | Hallazgo | Tipo | CVSS | Ejecución | Verificación contra código objetivo |
|---|---|---|---|---|---|
| **RT-H01** | `GET /api/events` y `/api/dashboard/kpis` responden **200 sin token** (`/api/users` y `/api/alerts` 401 como contraste) | A01 Broken Access Control | **5.3** (vector completo) | ✅ Postman 21/10 + Burp 28/10 | ✅ Confirmado: `events.py::listar_eventos` y `dashboard.py::obtener_kpis` no tienen `Depends(usuario_actual)` — **sigue vigente en el tag v1.0 del objetivo** |
| **RT-H02** | **Replay de evento firmado vigente** → duplicados de auditoría y notificaciones (IDS 51→52→53, 3 mails) | A04/A08 | 3.7 condicionada con análisis de sensibilidad (AC:L→5.3) | ✅ 21/10, con body reconstruido desde PostgreSQL y Mailpit filtrado | ✅ Confirmado: sin dedup ni índice único; JWS expira a las 4 h — la ficha es exacta en ambos extremos |
| **RT-H03** | Abandonar reconfiguración TOTP deja `totp_activo=0` → apertura de bóveda sin segundo factor | A07 | Sin valorar (pendiente) | ✅ 24/10, con capturas (reconoce que el paso final apoya en el relato del usuario) | ✅ Confirmado: `store.rs` línea 603 hace `UPDATE meta SET totp_secreto=?, totp_activo=0` antes de confirmar |
| **RT-H04** | Token opaco del panel **sin edad/vencimiento** (análisis estático) | A07 | Sin valorar | ⚠️ Solo análisis | ✅ Confirmado: `_emitir_token` guarda hash sin campo temporal |

**Observaciones con control acreditado (no hallazgo, bien tratado):** P01 (5 intentos de maestra en 32 s → alerta Wazuh 100101 nivel 10: control efectivo), P02 (integridad: evento alterado → `firma_valida=false` rechazado), P12 (errores de maestra/import/export/VAT marcados sin filtración), P13 (sqlmap sobre POST JSON → 401 en ambos intentos), P14 (SWAKS aceptado por Mailpit, red de laboratorio), P09 (timing login — hipótesis confirmada en código: el correo inexistente no ejecuta Argon2id; inconclusa empíricamente, declarado), P10 (maestra de 1 carácter rechazada en apertura pero permitida en creación — parcial), RT-05 (TLS ausente, documental, ya declarado por el objetivo como R05).

### 1.3. Entregables
- **Informe**: `informe-red-team.md` v0.3 preliminar con alcance, metodología, hallazgos, MITRE (T1110.001, T1565, T1213), estadísticas parciales, **evaluación de eficacia de controles por función MCU 5.0** (§7.1, con prudencia de no inventar madurez) y conclusiones. Contrasta con la documentación del Blue Team (09-Gestión-Accesos: "panel con 2 factores" queda demostrado que no cubre lecturas de la API).
- **Gestión de vulnerabilidades e incidentes propios (ISACA)**: `gestion-vulnerabilidades.md` (priorización, SLA, falsos positivos) y `registro-incidentes.md` (INC-2026-002..006 con S0–S3, trazabilidad bidireccional hallazgo↔incidente) — **entregables que varios otros grupos no hicieron**.
- **Reproducibilidad sobresaliente**: 2 colecciones Postman versionadas, generador de firmas JWS local con guía de vigencia fecha a fecha, script bash de reproducción aislada, y **SHA256SUMS por carpeta de evidencias** (17 carpetas).
- **Higiene de publicación**: `NOTA-PUBLICACION.md` + redacción de 3 JWS sensibles antes de publicar.
- **Faltantes**: presentación ejecutiva (no existe deck), **bitácora diaria vacía** (la planilla `04-bitacora-planilla.xlsx` del red-team solo tiene encabezados y 2 filas "Blue Team"), firmas/integrantes en blanco, matriz de cobertura RT-01..RT-12 no presentada (declara "cruce formal pendiente"), sin tabla OWASP Top 10 de la plantilla.

### 1.4. Cobertura de la letra
7/12 objetivos con al menos una prueba (RT-02, 03, 04, 05, 06, 10, 11); no abordados RT-01 (crack de bóveda), RT-07 (XSS al dashboard via eventos — factible con su propio generador JWS), RT-08 (evasión SIEM), RT-09 (colisión import/export), RT-12 (DoS, excluido razonablemente). El cruce que hubiese redondeado el informe — conectar su H01 con la V10 del objetivo (misma clase de debilidad, ya remediada por el grupo en incidents/alerts el 12/10) — no se hizo: el informe declara ese contraste como "cruce formal pendiente".

### 1.5. Cronología
Preparación 19/10; P01–P03 el 21–22/10 (UTC en evidencias, consistentes); P05 el 24/10; P08–P09 el 28/10; P10–P14 entre 29–31/10; informe al 31/10 (pre-entrega del 28/10 existe, v0.3 preliminar).

---

## 2. Fortalezas

1. **Cero hallazgos técnicamente errados**: los 6 principales contrastados contra el código del objetivo coinciden exactamente (envs sin token, replay sin dedup, `totp_activo=0`, token sin expiración, maestra que solo rechaza vacío, timing de Argon2). Es un análisis de código y de API, no de scanner.
2. **Honestidad de límites excepcional** (la mejor de los tres red teams evaluados): cada ficha distingue "ejecutado / parcial / por relato del usuario / no probado", y el alcance declara abiertamente incluso la desviación de su propio plan (pruebas desde Windows en vez de la VM preparada, y P01–P03 fuera de ventana).
3. **Causa raíz siempre en código con archivo y función**: calidad de nivel profesional y sin jerga inflada.
4. **Reproducibilidad re**al: colecciones Postman + generador JWS con claves fuera del repo + guía de vigencia — cualquiera puede rejugar los ataques.
5. **Registro de incidentes y gestión de vulnerabilidades propios completos y consistentes** (trazabilidad bidireccional), entregables que la letra exige y que otros grupos omitieron.
6. **Evaluación de eficacia de controles honesta**: acredita los controles que funcionaron (alertas de fuerza bruta, firma de eventos, rechazo sqlmap) en vez de inflar solo lo que falló.
7. **CVSS con justificación campo por campo y análisis de sensibilidad** (H02 explica cuánto cambia si un supuesto no probado fuera cierto).
8. **Higiene de publicación consciente**: redactó las firmas JWS antes de exponerlas.

---

## 3. Oportunidades de mejora

1. **Completar la entrega al 09/11**: falta la presentación ejecutiva (no existe deck), la aprobación de firmas/datos del informe ("integrantes pendientes", "versión evaluada pendiente"), y la matriz de cobertura RT-01..RT-12.
2. **Bitácora diaria vacía** (`04-bitacora-planilla.xlsx` del red-team sin una sola entrada): la letra la exige firmada a diario; hoy la trazabilidad temporal queda depositada en las fichas, no en la planilla.
3. **Fix del SHA256SUMS**: al redactar los 3 JWS no se regeneraron los 14 ficheros de `RT-P01/02/03/06`; el artefacto queda con hashes que contradicen su propia `NOTA-PUBLICACION.md` (la nota dice que recorren todos los archivos) y que la corregida quería ser una afirmación de integridad. Regenerar y anunciar la corrección.
4. **Valorar CVSS de H03, H04 y observaciones (P07, P10)** — hoy 2 de 6 debilidades están puntuadas.
5. **Cobertura de la letra**: matriz RT-01..RT-12 + tabla OWASP Top 10 y estadísticas por severidad que la plantilla pide.
6. **Cerrar P06** (bloqueo por intentos — cuenta estaba preparada) y el re-test completo de P04 con capturas de `/api/dashboard/kpis` y `/api/users/`.
7. **Cruzar explícitamente con la V10 del objetivo**: demostrar que la clase "rutas sin token" se corrigió en incidents/alerts pero persiste en events/kpis — argumento demoledor y legítimo que su propio material ya soporta.
8. **Cubrir RT-07** (XSS en dashboard vía campos de eventos) con su generador JWS: era el vector natural que ninguno de los dos grupos ejercitó.

## 4. Problemas serios
1. **Integridad de evidencia inconsistente (14 archivos)**: verificado con hashes — los JSON/JSONL de RT-P01/02/03 y RT-P06 **no coinciden** con sus SHA256SUMS.txt (40 sí, 14 no; todas las PNG coinciden). Causa probable: redaction posterior sin regenerar los sums. En un entregable de seguridad donde el hash ES la prueba, la afirmación de `NOTA-PUBLICACION.md` queda **falsa para esos 14 archivos**. Es corregible antes del 09/11 y es el único punto donde la exquisita honestidad del trabajo se resqubria.
2. **Violación de Rules of Engagement**: P01–P03 se ejecutaron el 21–22/10, **antes de la ventana 28/10–09/11** y sin horarios acordados (todo "pendiente" en el alcance). El propio trabajo lo declara en vez de rebautizar fechas — descuenta, pero la trasparencia amortigua.
3. **Entregable final a medio camino**: informe v0.3 preliminar con firmas "pendientes", sin deck, y con la mitad de los hallazgos sin CVSS a 4 días de la entrega.

---

## 5. Evaluación por criterios

| Criterio | Peso | Valoración | Aporte |
|---|---|---|---|
| Informe técnico según plantilla | 25% | Completo y honesto, pero v0.3 preliminar, sin matriz RT, sin tabla OWASP, sin firmas | 19 |
| Hallazgos con CVSS + repro | 20% | 4 hallazgos, 2 con CVSS; repro sobresaliente (Postman/JWS/SHA) | 14 |
| Mapa MITRE ATT&CK | 15% | Presente y prudente | 12 |
| Profundidad / ejecución real | 20% | 13/14 pruebas ejecutadas con evidencia; cobertura RT 7/12; RT-05 documental | 13 |
| Registro de incidentes propio | 10% | Completo (ISACA 04 + 10, trazabilidad) | 10 |
| Presentación + bitácora | 10% | Deck inexistente, bitácora vacía, firmas pendientes | 1 |
| **Total** | | | **69** |

**Ajuste por hallazgos de gestión**: −2 por la cadena de hashes contradictoria con la nota de publicación y por la ejecución fuera de ventana (ROE), aun cuando ambas se declararan.

## 6. Nota final

| | |
|---|---|
| **Nota Blue Team (1-12)** | **7 (Bueno con reservas)** |
| Escala auxiliar | 67/100 ajustado |
| Potencial | **9** si la entrega final del 09/11 completa deck, bitácora, CVSS de H03/H04, matriz RT-01..RT-12 y regenera los SHA256SUMS — todo el trabajo duro ya está hecho; lo pendiente es formalidad y las correcciones de integridad. |

**Síntesis:** Trabajo Red Team **real, técnicamente impecable en su contenido** (todo hallazgo verificado contra el código del objetivo; reproducibilidad y disciplina de límites destacadísimos) pero **formalmente inconcluso**: presentación ausente, bitácora vacía, CVSS incompleto, y una cadena de hash de evidencia que contradice su propia nota de integridad en 14 archivos. La transparencia con la que declara sus desvíos (incluida la ejecución fuera de ventana) es su mayor virtud y la razón por la que el descuento final es moderado.
