# Evaluación — Tarea Blue Team

**Asignatura:** TSI — Taller de Ciberseguridad Orientada al Desarrollo
**Grupo evaluado:** Horacio Duarte · Pablo Morales · Andrés Varela
**Repositorio:** https://github.com/varelafervenza/tsi-obligatorio (branch `master`, tag `v1.0` sobre `a0907d6`, último commit 14/10/2026)
**Fecha de evaluación:** 04/11/2026
**Referencia revisada:** repo clonado completo en `evaluaciones_2026/grupo-duarte-morales-varela/tsi-obligatorio`

---

## 1. Detalle de lo que se hizo

El grupo construyó un **gestor de contraseñas zero-knowledge con control central tipo SIEM/mini-SOAR**, funcional de punta a punta, con las siguientes piezas verificadas en el código:

### 1.1. Cliente de escritorio (`cliente-gestor/` — Tauri 2, Rust + React/TS)
- **Bóveda SQLite cifrada** con **Argon2id** en perfil OWASP interactivo (19 MiB, 2 iteraciones, salt 16 B — `crypto/kdf.rs`) y **XChaCha20-Poly1305** AEAD con nonce nuevo por secreto (`crypto/cipher.rs`), con tests unitarios (ida y vuelta, byte alterado, otra clave/salt, maestra vacía).
- **TOTP local** RFC 6238 (`auth/totp.rs`), **generador** de contraseñas con modo aleatorio y passphrase XKCD + modo "cumplir regex" (`generator/mod.rs`, `generator/regex_policy.rs`).
- **Políticas por sistema**: plantilla, regex, historial de N contraseñas (rechazo de reuso), días de validez, categorías y vencimiento con evento al central (`vault/store.rs`, `commands.rs`).
- **Anti fuerza bruta**: delay adaptativo exponencial (1/2/4/8 s según intentos — `vault/commands.rs`) combinado con Argon2id memory-hard.
- **Export/import cifrado** con contraseña de transporte; el import con contraseña incorrecta es rechazado (test incluido).
- **Agente de eventos firmados**: par de claves **RSA por agente**, firma **JWS RS-256** con expiración de 4 h, cola local `cola-eventos.jsonl` para modo offline con reintento al reconectar (evidencia `00-cola-eventos-reintento.txt`).
- CI en GitHub Actions (tests + release con instalador).

### 1.2. Control central (`control-central/` — FastAPI + PostgreSQL 16)
- Recepción de eventos con verificación JWS **por clave pública de cada agente** (no HMAC global), con invariante explícito contra la confusión RS256↔HS256 (`app/core/security.py`, test con token HS256 forjado que es rechazado).
- **Correlación local** (`app/siem/reglas.py`): fuerza bruta = 5 intentos/2 min por agente, borrado masivo = 5/2 min, cambio de maestra inmediato, con deduplicación por ventana.
- Notificaciones **SMTP sin secretos en el cuerpo** + aviso MFA adicional (`app/notify/mailer.py`).
- **Usuarios del panel con RBAC** (admin/auditor/rsi), **hash elegible Argon2id/bcrypt** y **TOTP con enrol­l/confirm** (`app/api/users.py`, `app/core/mfa.py`).
- Incidentes con ciclo abierto/en_analisis/resuelto, severidades S0–S3 y trazabilidad (`app/api/incidents.py`).
- **KPIs** MTTD/MTTR/cobertura/falsos positivos/uptime y panel de funcionamiento (agentes, correo, BD) (`app/api/dashboard.py`).
- **Retención de 90 días** de eventos con preservación de los vinculados a incidentes/alertas (`app/db/retention.py`).

### 1.3. SIEM e infraestructura
- **Wazuh 4.14.8** real (manager + agente en el compose) con reglas custom 100100–100120 (`infra/wazuh/local_rules.xml`), agente leyendo `audit-events.jsonl`, alertas en `alerts.json` consumidas por la API. Decisión documentada y acordada con la cátedra de no desplegar indexer/UI de Wazuh.
- Grafana 11.2 provisionado (datasource + dashboard JSON), PostgreSQL sin exponer al host (riesgo tratado en registro de riesgos), TheHive como perfil opcional.
- **Operación**: backup `pg_dump` con SHA-256 (`backup_bd.sh`), **restauración probada con datos** (29 eventos/4 alertas/1 incidente/1 usuario, hash verificado — `06-restauracion-bd-con-datos.txt`), simulación CU-01/02/03 (`simular_casos_uso.py`), escaneo nuclei, bandit 0 issues, pip-audit/npm-audit antes/después, **gitleaks en pre-commit**.

### 1.4. Documentación
- Los 12 documentos ISACA completados y reales (01 Política, 02 Activos con 14 activos A01–A14, 03 Riesgos con CVSS, 04 Incidentes, 06 Continuidad, 07 Monitoreo/SIEM, 09 Accesos, 10 Vulnerabilidades con V01–V10, 11 SoA con 93 controles —73 aplican/20 N.A.—, 12 Notificación, 98 Glosario, 99 Bitácora de ~2.050 líneas con 79+ entradas diarias firmadas).
- Arquitectura **4+1** (5 vistas) y **C4** (niveles 1–3) actualizadas al despliegue real.
- **Excels MCU 5.0 completados, no plantillas**: 47 controles con aplicabilidad/justificación/evidencia, 14 activos, RACI, bitácora-planilla con 80 entradas (regenerados por script `actualizar_excels_mcu.py`).
- Informe Blue Team (28) firmado por RSI (Andrés Varela, 12/10), guía de pruebas C-01–C-15, evidencias con logs crudos, `00-pendientes-entrega.md` con historial de cierres commit a commit, tag `v1.0` con **hash SHA-256 verificado por script**.

### 1.5. Cobertura de RF (letra propia de la Tarea 1, RF-01..RF-17)
- **12 RF cumplen plenamente y son demostrables en vivo** (RF-01, 02, 03, 04, 05, 06, 08, 09, 12, 14, 16, 17).
- **4 cumplen parcialmente**, en general con decisión documentada y acordada: RF-07 (Mailu no desplegado, Mailpit de laboratorio), RF-10 (Wazuh sin indexer/UI), RF-11 (WebAuthn/Windows Hello fuera de la entrega, acordado con cátedra y eliminado del código correctamente), RF-13 (el incidente **no se auto-crea** desde la alerta; se crea manual con token).
- **RF-15 es la brecha real**: las políticas soportan categoría/vencimiento/favoritos a nivel de modelo, pero **no hay buscador/filtros demostrados en la UI** del cliente.
- Ningún RF quedó sin implementar.

---

## 2. Fortalezas

1. **Criptografía bien elegida y bien probada**: Argon2id perfil OWASP, AEAD por secreto, RS-256 con identidad por agente; todo con tests unitarios de manipulación. Nivel por encima de lo esperado en un obligatorio.
2. **Vulnerabilidad real propia descubierta y remediada antes del tag (V10)**: los endpoints de incidentes/alertas estuvieron sin autenticación; lo documentaron con la explicación del ataque posible y agregaron 7 tests de 401.
3. **Invariante de seguridad documentado en el código**: fijar `algorithms=["RS256"]` con comentario extenso sobre la confusión de algoritmos, más test que rechaza un token HS256 forjado. Práctica profesional genuina.
4. **Honestidad de las métricas**: informan MTTR de 21 h 38 min tal cual (creación manual del incidente), apertura de bóveda en frío de 2,63 s fuera de su propio RNF-02 (< 2 s) sin redondearlo, y la tasa de falsos positivos calculada sobre datos reales ("no se inventó"). Esto es exactamente lo que se espera de un equipo Blue Team.
5. **Detección redundante en dos capas** (reglas en la API + reglas Wazuh con umbrales iguales) y conteo unificado de falsos positivos.
6. **Higiene de secretos impecable**: sin `.env` ni claves commiteadas, gitleaks en pre-commit, cuerpo de mails sin secretos, PostgreSQL/Wazuh sin publicar al host.
7. **Documentación y MCU 5.0 realmente completados**: los Excel fueron llenados (se verificó el contenido), la bitácora es diaria y declara fallos, y hay firmas RSI en la documentación formal.
8. **Trazabilidad de auditoría sobresaliente**: tag `v1.0` con verificación de hash por script, historial de cierres commit a commit, mover el trabajo a estado verificable.

---

## 3. Oportunidades de mejora

1. **Cerrar RF-15**: implementar y demostrar el buscador con filtro por categoría, sistema, vencimiento y favoritos en el cliente. Es el único RF propio sin cierre y no aparece en riesgos aceptados.
2. **Auto-incidente desde alerta**: `reglas.py` crea `Alert` pero nunca `Incident`. Que un borrado masivo no abra un incidente automáticamente es la brecha de mayor impacto en la cadena detección→respuesta; además el C4 describe ese flujo como automático cuando en el código no lo es (drift doc→código a corregir).
3. **Segundo canal de alertas**: hoy solo hay correo (Mailpit). Un webhook simple hubiera cerrado la crítica de "quién mira el correo a las 3 AM" que el Red Team les planteó.
4. **Retención solo en arranque**: la purga de eventos > 90 días corre en el lifespan de FastAPI; falta tarea periódica (cron/scheduler) para entornos de larga vida.
5. **Persistir el contador de intentos fallidos**: el delay adaptativo vive en memoria; un reinicio lo resetea. Persistirlo en el store haría el control robusto.
6. **RACI desactualizado**: `03-matriz-raci-mcu5.xlsx` quedó con 8 filas y referencias "pendiente" ya cerradas, mientras los otros 3 Excel sí se regeneraron. Inconsistencia detectable en auditoría.
7. **Horas/responsables "N/D" en la bitácora temprana**: la letra pide que cada miembro firme sus entradas; la planilla pierde valor como evidencia de carga real de trabajo — corregir en la próxima entrega.
8. **Quitar el fallback `changeme`** en el compose y en `config.py`: si el evaluador no copia `.env.example`, el sistema corre con credenciales conocidas. Mejor fallar el arranque sin `.env`.
9. **RNF-02 en frío**: 2,63 s > 2 s en apertura en frío. Con optimización del KDF o tolerancia documentada del docente, cerrarlo explícitamente.

---

## 4. Evaluación por criterios (letra: consigna 15% / RF demostrables 30% / documentación 20% / demo detección→respuesta 10% / desempeño Red Team 15% / presentación+bitácora 10%)

| Criterio | Peso | Valoración | Aporte |
|---|---|---|---|
| Consigna propia (escenario + casos de uso) | 15% | Definida en bitácora 15/09, cumplida; arquitectura 4+1 y C4 completas | 14 |
| RF implementados y demostrables | 30% | 12/17 plenos demostrables, 4 parciales con acuerdo documentado, RF-15 débil | 24 |
| Documentación (plantillas + Excel MCU) | 20% | 12+ docs reales, Excel completados (RACI algo desactualizada) | 18 |
| Demo detección→respuesta automatizada | 10% | Detección sólida (doble capa + Wazuh); respuesta solo manual, MTTR 21 h | 6 |
| Desempeño Red Team (recibido) | 15% | V10 (alertas/incidentes sin token) fue explotable hasta el 12/10; lo remediaron antes del tag | 12 |
| Presentación + bitácora | 10% | Defensa con video en Drive, bitácora diaria con fallos; horas "N/D" en entradas tempranas | 9 |
| **Total (sobre 100)** | | | **83** |

## 5. Nota final

| | |
|---|---|
| **Nota Blue Team (1-12)** | **10 (Sobresaliente)** |
| Escala auxiliar | 83/100 |

**Síntesis:** Entrega seria, honesta y técnicamente por encima del nivel esperado de un obligatorio: criptografía correcta, SIEM real, ciclo de vulnerabilidad gestionado (incluida una vulnerabilidad propia descubierta y corregida) y documentación de auditoría completada de verdad. Los tres puntos débiles reales son la **respuesta (sin automatización de incidentes y MTTR de 21 h)**, el **RF-15 incompleto** y el RNF-02 en frío — los dos primeros bien delimitados por el propio equipo, lo que facilita la discusión en defensa.
