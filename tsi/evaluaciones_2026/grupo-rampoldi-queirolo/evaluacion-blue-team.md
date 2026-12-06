# Evaluación — Tarea Blue Team

**Asignatura:** TSI — Taller de Ciberseguridad Orientada al Desarrollo
**Grupo evaluado:** Renzo Rampoldi · Felipe Queirolo
**Repositorio:** https://github.com/fmq203/TSI-2026-Infra (branch `main`, tag `v1.0` en `ebd5d40` del 13/10/2026)
**Fecha de evaluación:** 04/11/2026
**Repo clonado en:** `evaluaciones_2026/grupo-rampoldi-queirolo/TSI-2026-Infra-blue`
**Evidencia externa usada:** el informe Red Team del grupo Duarte–Morales–Varela (branch `RedTeam` del mismo repo, v1.1 del 31/10) que atacó este sistema en vivo.

---

## 1. Detalle de lo que se hizo

### 1.1. Escenario y consigna propia (RF-01)
"FinSegura S.A.", fintech de préstamos online (~40 empleados) con datos personales/financieros de clientes como activo crítico (`docs/40-consigna-propia.md`). Definieron los 5 casos de uso mínimos con medidas por caso: CU-01 reconocimiento, CU-02 fuerza bruta SSH, CU-03 webshell, CU-04 credenciales robadas, CU-05 exfiltración DNS.

### 1.2. Arquitectura e infraestructura implementada
- **Segmentación real**: 4 VLANs macvlan (10 Servidores `10.10.10.0/24`, 20 DMZ `10.10.20.0/24`, 30 Usuarios `10.10.30.0/24`, 90 Gestión `10.10.90.0/24`) creadas por `infra/create-networks.sh` y documentadas en `docker-compose.networks.yml`.
- **FW/router**: VM Linux con **nftables** (`vagrant/provision-router.sh`) con `policy drop` inter-VLAN que implementa los flujos permitidos/vetados de la consigna. Despliegue desde cero con `vagrant up` + `provision-docker-host.sh`, o `make up` con orden de dependencias correcto (`infra/Makefile`).
- **NIDS**: Suricata 8.0 con **5 firmas propias** (SIDs 1000001–1000005: SYN threshold por origen, NULL, FIN, XMAS, ICMP sweep) en `infra/nids/rules/local.rules`.
- **SIEM completo**: Wazuh 4.9.0 **manager + indexer + dashboard** (`infra/siem-hids/docker-compose.yml`) con `configure-manager.sh` idempotente (ingesta de `eve.json` de Suricata y `cowrie.json`, reglas custom 100100/100110/100200, 2 Active Response, mail nivel ≥10, validación con `wazuh-analysisd -t`).
- **SOAR (2 de 3 playbooks solicitados)**: active response `firewall-drop` (fuerza bruta SSH, reglas 5712/5763) e `isolate-webapp` (webshell por FIM, regla 100200) — este último **borra la ruta default del nginx pero preserva el canal TCP 1514 al manager**, es decir el host aislado sigue reportando al SIEM (captura `10_wazuh_1514_preservado.png`). Detalle técnico poco común.
- **Blancos con agentes**: DVWA+MySQL con agente Wazuh embebido y FIM realtime en `/var/www/html` (`infra/targets/web-victim/`), host SSH con contraseña débil intencional + agente + `NET_ADMIN` para el firewall-drop (`ssh-victim/`), con enrolamiento automático en `entrypoint.sh`.
- **Alertas por email**: docker-mailserver (Postfix) a `soc@lab.local`, con fix real de `mynetworks` persistido en `infra/mail/config/postfix-main.cf`.
- **Honeypot**: Cowrie en la DMZ (10.10.20.30) con regla 100110 en Wazuh.
- **Identidad/MFA**: Keycloak 26 + PostgreSQL 16, TOTP validado el 11/10 sobre el realm `lab` (en el entorno Proxmox propio).
- **Dashboards**: Threat Hunting del Wazuh usado en las evidencias (CU-01/02/03).

### 1.3. Cadena detección→respuesta→notificación demostrada (el punto más fuerte)
Evidencia real en `docs/evidencias/` con timestamps JSON:
- **CU-01** (reconocimiento): ping/nmap DMZ → Suricata SID 1000001 → Wazuh regla 100100 (INC-2026-001 con ciclo completo).
- **CU-02** (fuerza bruta SSH): regla 5712 → `firewall-drop` → iptables DROP → mail. MTTD ≈ 13 s, MTTR ≈ 0 s, mail +24 s.
- **CU-03** (webshell): FIM regla 100200 → `isolate-webapp` el mismo segundo → mail +15 s, con re-enrolamiento documentado y cierre del incidente.

### 1.4. Documentación y gestión (plantillas)
| Entregable | Estado |
|---|---|
| `00-arquitectura.md` + `40-consigna-propia.md` | ✅ Completos pero en v0.1 "BORRADOR", sin aprobación docente formal |
| `01-politica-seguridad` | ✅ v0.1, aprobación pendiente |
| `02-registro-activos` (doc) | ➖ Sustituido por el Excel |
| `03-analisis-riesgos` | ✅ 13 riesgos con evidencia, matriz 5×5 y plan de tratamiento T01–T13 |
| `09-gestion-accesos` | ✅ Política de factores y Argon2 definidas; MFA no convertido en obligatorio |
| `07-monitoreo-logs` | ✅ 8 fuentes de log declaradas, honestas ("3 de 8 verificadas") |
| `10-gestion-vulnerabilidades` | ❌ **Falta** |
| `06-plan-continuidad` | ✅ Diseño bueno (RTO/RPO) pero **sin ejecutar backups ni prueba de restauración** |
| `04-gestion-incidentes` | ✅ El mejor doc: INC-2026-001..004 con ciclo D→C→E→R→L y lecciones sinceras |
| `11-soa-plan-tratamiento` | ✅ SoA ISO 27001:2022: 93 controles (68 aplican / 25 N/A justificados) + brecha MCU |
| `12-notificacion-incidentes` | ✅ Criterios BCU/URCDP + ejercicio de escritorio|
| **Repos + tag** | ✅ Tag `v1.0` existe pero **fechado 13/10 22:47** (la pre-entrega del 07/10 se congeló 6 días tarde) |
| **Evidencias** | ✅ 17 PNG + 6 TXT reales con fecha de captura; **falta el video demo ≤ 8 min** |
| `28-informe-blue-team.md` | ❌ **Falta** |

**Excels MCU 5.0 (verificados con openpyxl — completados, no plantillas):** `01-controles`: 47 controles (11 Implementado / 26 Parcial / 9 Pendiente / 1 N.A.) con evidencia y "cómo se demuestra"; `02-registro-activos`: 22 activos A01–A22 con dueño/clasificación/criticidad; `03-raci`: 16 procesos + hoja de roles; `04-bitácora`: 17 entradas datadas. La bitácora `.md` incluye una sección ejemplar de **declaración de lagunas** ("H1 y H2 vencieron sin entregables", carga diferida 01–06/10).

### 1.5. Cobertura RF-01..RF-17
- **Pleno (4):** RF-05 SIEM, RF-11 incidentes, RF-16 correlación manual, RF-17 los 3 ataques simulados documentados.
- **Parcial (10):** RF-01 (borrador sin aprobar), RF-02 (diagrama vía SPAN sin resolver), RF-03 (sin ruleset público, solo ve tráfico dirigido a sí mismo), RF-04 (agentes solo en 2 blancos), RF-06 (2 de 3 playbooks), RF-07 (solo email), RF-09 (Cowrie desplegado pero **sin verificar detección** — el Red Team demostró 0 alertas), RF-10 (dashboard sin login), RF-12 (TOTP demo pero no obligatorio, WebAuthn por HTTPS pendiente, realm `lab` **no versionado en el repo**), RF-13 (plan sin ejecutar).
- **Ausente (3):** RF-08 (Wazo — recorte formalizado en `brain/decisions.md`, no existe `infra/wazo/`), RF-14 (sin doc `10` ni `28`), RF-15 (retención 90 días definida pero "No configurado" textual).
- **RNF-04 (TLS 1.2+ / MFA obligatorio): incumplido** — Keycloak por HTTP, dashboard del SIEM sin autenticación (quitada a propósito el 05/10), indexer sin plugin de seguridad; lo declaran como riesgo R09.

---

## 2. Fortalezas

1. **Las dos cadenas SOAR mejor demostradas del lote de grupos evaluados**: CU-02 y CU-03 con evidencia forense (alerts.json, `iptables -L`, mails completos, re-enrolamiento) y cronometraje real; el Red Team externo lo corroboró midiendo MTTD/MTTR ~3 s.
2. **Aislamiento SOAR inteligente**: el host aislado sigue enviando eventos al SIEM por el canal Wazuh preservado.
3. **Segmentación que contuvo demonadamente el ataque**: en RT-01 Parte A del Red Team, la `policy drop` de nftables impidió que el reconocimiento desde la VLAN Usuarios llegara al sensor — defensa en profundidad real.
4. **Honestidad de auditoría**: declaran lagunas, cargas diferidas, "días sin registro", check boxes vacíos donde no se ejecutó. Documes de gestión confiables, no de humo.
5. **Excels MCU completados de verdad** (47 controles, 22 activos, RACI de 16 procesos) con hoja Resumen por función.
6. **Reproducibilidad sobresaliente**: el grupo atacante pudo desplegar el sistema desde cero con `vagrant up` y trabajar sobre una copia fiel — eso habla bien de la calidad del despliegue reproducible (RNF-06).
7. **Gestión de incidentes con ciclo completo** y lecciones aprendidas con causa raíz técnica (checksums de NICs virtuales, Filebeat vs OpenSearch 2.x, `mynetworks` de Postfix).
8. **Reglas propias bien diseñadas** (umbral por origen, cobertura NULL/FIN/XMAS/sweep) que el Red Team confirmó activas desde la WAN.

## 3. Oportunidades de mejora

1. **Convertir el MFA en real**: MFA obligatorio para admins en Keycloak (la opción B ya estaba recomendada en `09-gestion-accesos.md` §1.1 y nunca se ejecutó), obligatoriedad en el dashboard de Wazuh, y **versionar el realm `lab`** (JSON + `--import-realm`) para que el MFA exista en cualquier despliegue.
2. **Secretos de arranque**: `admin/changeme`, `Prueba123` y copia `.env.example`→`.env` en el README; el Red Team entró al realm `master` con auditoría deshabilitada (sin rastro). Correr gitleaks y rotar todo (erken sus propios planes T02/T13).
3. **Cierre del stack exigido por la letra**: 3er playbook SOAR, segundo canal de alertas, Wazo o su recorte formalizado **en la documentación formal** (hoy solo está en `brain/decisions.md`).
4. **Visibilidad del NIDS**: resolver el mirroring/SPAN declarado sin resolver; agregar reglas de exfiltración DNS (CU-05 quedó sin detección) y umbral DoS; dar nivel ≥10 al login **aceptado** de Cowrie (hoy el honeypot no alerta nada).
5. **Operar el plan de continuidad**: ejecutar y registrar backup + restauración, y la retención de 90 días (política ILM del indexer).
6. **Ruleset público de Suricata** (`suricata-update`/ET) además de las 5 firmas propias.
7. **Entregar los docs faltantes** (`10-gestion-vulnerabilidades.md` y `28-informe-blue-team.md`) y el video demo.
8. **Planificación**: el proyecto arrancó el 01/10 (H1/H2 vencidos de septiembre); el tag v1.0 se congeló el 13/10 en vez del 07/10 y dos evidencias definitivas se cerraron de madrugada el día de la defensa. Permitió seguir, pero es gestión de fechas a corregir.
9. **Carga de trabajo**: ~55 commits del 01-13/10 son de fmq203 (Felipe) y solo 3 de Renzo Rampoldi; la firma diaria de bitácora por ambos quedó incumplida (el propio repo lo registra: "aviso a Renzo pendiente"). Observación importante si la cátedra pondera contribución individual.

## 4. Problemas serios (verificados, compartidos con el informe del atacante)
- **Consola del SIEM sin login** (composición cuyo entrypoint borra la config de seguridad) y **Identidad/MFA sin aplicarse en el despliegue** — principales debilidades explotadas (H-05, H-21 de CVSS 8.1).
- **CVEs por versión sin parchear** (Wazuh 4.9.0 crítico CVE-2025-24016; Keycloak 26 crítico) y **fragilidad del redespliegue** (agentes desenrolados al re-crear contenedores — H-25).

---

## 5. Evaluación por criterios

| Criterio | Peso | Valoración | Aporte |
|---|---|---|---|
| Consigna propia | 15% | Buena (escenario + 5 CU + medidas) pero quedó borrador sin aprobar y venció H1 | 11 |
| RF implementados y demostrables | 30% | 4 plenos, 10 parciales, 3 ausentes; lo demostrado funciona muy bien | 19 |
| Documentación (plantillas + MCU) | 20% | 12/14 entregables, Excels completos; faltan docs 10 y 28, video, tag tardío | 15 |
| Demo detección→respuesta automatizada | 10% | Demostrada de punta a punta e impoluta | 10 |
| Desempeño Red Team (recibido) | 15% | Excelente en lo previsto por reglas (SSH, webshell, recon WAN); débil en huecos (DNS, honeypot, DoS) y en superficie de gestión (MFA, consolas, secretos): ~7 Altos explotados de 11 | 8 |
| Presentación + bitácora | 10% | Bitácora honesta pero con lagunas y firma individual incompleta; sin video | 6 |
| **Total** | | | **69** |

## 6. Nota final

| | |
|---|---|
| **Nota Blue Team (1-12)** | **8 (Muy bueno)** |
| Escala auxiliar | 69/100 |

**Síntesis:** Un sistema de defensa **real y operativo** con las mejores cadenas de detección→respuesta→notificación de la cohorte y una honestidad documental que da confianza; el costo se pagó en el **cierre del alcance** (MFA no obligatorio, consola sin login, Wazo/3er playbook/2do canal/retención/backup-restauración sin cerrar, docs 10 y 28 ausentes) y en la **planificación** (arranque tardío, tag congelado 6 días tarde, carga muy desequilibrada entre sus dos integrantes). Nada de esto invalida el trabajo técnico: es el sistema contra el cual el Red Team externo sí encontró defensa verdadera en los ataques con reglas ensayadas.上帝亿次