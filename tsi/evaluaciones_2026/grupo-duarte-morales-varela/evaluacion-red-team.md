# Evaluación — Tarea Red Team

**Asignatura:** TSI — Taller de Ciberseguridad Orientada al Desarrollo
**Grupo evaluado (atacante):** Horacio Duarte · Pablo Morales · Andrés Varela
**Repositorio:** https://github.com/fmq203/TSI-2026-Infra, branch `RedTeam`, carpeta `docs-red-team/` (último commit `7bfc509` del 31/10/2026)
**Objetivo atacado:** sistema Blue Team "FinSegura S.A." construido por otro grupo (fmq203/Renzo Rampoldi en el mismo repo): firewall nftables, Suricata en DMZ, Wazuh 4.9.0 (SIEM+SOAR), Cowrie, DVWA, Keycloak 26.0. El blanco se desplegó como copia propia (VirtualBox + Vagrant) y se atacó desde una VM Kali (VLAN Usuarios 10.10.30.100 y, desde 28/10, VLAN WAN 203.0.113.100).
**Ventana de ataques:** 25/10 – 31/10/2026 (pre-entrega 28/10 con commit preliminar `0fa5179`)
**Fecha de evaluación:** 04/11/2026
**Repo clonado en:** `evaluaciones_2026/grupo-duarte-morales-varela/TSI-2026-Infra`

---

## 1. Detalle de lo que se hizo

### 1.1. Entregables principales
- **Informe técnico** `docs-red-team/informe-red-team.md` v1.1 (31/10): **23 hallazgos + 3 observaciones** (2 Critical / 11 High / 8 Medium / 1 Low / 1 Info), con **CVSS v3.1 argumentado por vector** (justifican `AV:A` para consolas no publicadas a WAN, `AV:N` para repo/puerto 2222), PoC/repro por hallazgo, mapeo **MITRE ATT&CK** en dos niveles (columna por hallazgo + tabla táctica→técnica→qué pasó), y una sección de eficacia de controles con **MTTD/MTTR por ataque**.
- **Informe de evidencias** `informe-evidencias-redteam.md` (564 líneas): una sección por RT-01..RT-12 + AE-01/AE-02 con comandos, horas y asociación con cada hallazgo.
- **Bitácora diaria** `bitacora.md` (11 entradas datadas con autoría por integrante: Andres, Horacio, Pablo; incluye tabla de migración de nomenclatura vieja→nueva y deduplicación H-22→H-05).
- **Índice de evidencias** `evidencias/index.md` (mapa hallazgo↔carpeta).
- **Presentación ejecutiva** `Evaluacion-Red-Team.pptx` (16 diapositivas con notas del orador, slide "PARA SER JUSTOS" con lo que la defensa sí hizo, y 6 mitigaciones priorizadas).
- **Evidencias reales** en `evidencias/RT-01..RT-12` y `AE-01/AE-02` (capturas + logs .txt).

### 1.2. Cobertura de los objetivos RT-01..RT-12

| Objetivo | Estado | Evidencia |
|---|---|---|
| RT-01 Recon evadiendo NIDS | ✅ Ejecutado | Recon desde Usuarios no llega al sensor (H-01/H-02); NULL/FIN desde WAN → Suricata SID 1000002/1000003 → Wazuh 100100 nivel 10. 6 capturas reales verificadas (nmap 7.99, 28/10) |
| RT-02 Fuerza bruta SSH | ✅ Ejecutado — el control del Blue Team funcionó | Regla 5763 → active response `firewall-drop` → mail: MTTD ~3 s, MTTR ~3 s, mail +15 s; con `iptables -L` y Maildir |
| RT-03 Webshell/inyección web (DVWA) | ✅ Ejecutado — el control funcionó | FIM regla 100200 → `isolate-webapp` en el mismo segundo → mail +14 s |
| RT-04 Honeypot (Cowrie) | ✅ Ejecutado | SSH aceptado por Cowrie en :2222 sin alerta (regla 100110 en cero) — H-07 |
| RT-05 Exfiltración DNS/TLS | ⚠️ Cerrado por análisis | No hay firma ni espejo DNS (H-xx); **sin tráfico de prueba real** y la parte TLS ni se menciona |
| RT-06 Credenciales robadas vs consolas | ✅ Con acceso real | `admin/changeme` en realm `master`, auditoría de Keycloak apagada (0 eventos vía SQL directo a Postgres) — captura auténtica verificada; declaran que no probaron credencial "robada" |
| RT-07 Evasión de SIEM | ⚠️ Cerrado por análisis | Solo lectura de `local_rules.xml` + argumento apoyado en RT-04; sin inyección de logs |
| RT-08 Wazo | ✅ Cerrado por ausencia | `docker ps` + ping 100% loss; recorte habilitado por docente el 05/10 |
| RT-09 Bypass MFA | ✅ Cerrado | Realm `lab` no existe en la copia desplegada ("Page not found" + selector solo `master`) |
| RT-10 Compromiso consola SIEM | ✅ Con acceso real | Dashboard Wazuh `/app/home` **sin login**, 2 agentes, 234 eventos, vista MITRE |
| RT-11 DoS acotado | ⚠️ Cerrado por análisis | Solo lectura de `local.rules`; sin tráfico enviado |
| RT-12 OSINT del repositorio | ✅ Ejecutado | `git log --all` + secretos de arranque en `.env.example`/README (H-24) |

**Balance: 12/12 objetivos cubiertos nominalmente, pero solo 4/12 con ejecución ofensiva real** (RT-01, 02, 03, 04, más accesos reales en RT-06 y RT-10). RT-05, RT-07 y RT-11 son cierres analíticos/redaccionales.

### 1.3. Extras que la letra no exigía
- **AE-01 — Análisis estático/supply chain**: Trivy 0.76.1 + Semgrep 1.182.1 (H-10 contenedor root, H-11 tag `:latest`, H-12 expansiones en compose) con salida JSON+TXT completa.
- **AE-02 — Auditoría de dependencias y avisos públicos**: CVE-2025-24016 (9.9, corregido de 9.0 a 9.9 al contrastar con el CNA), CVE-2026-41424/GHSA-gj9h (8.2), CVE-2025-64483, Keycloak 26.0: CVE-2026-18963 (9.1), CVE-2026-7507, CVE-2026-4634, más Debian Stretch EOL.
- **H-25 (transversal y valioso)**: la detección de la defensa **cae tras un redespliegue** (agentes desenrolados, `set -e` de `entrypoint.sh` tumba la app) — fragilidad operacional fuera de la letra, hallazgo genuino de DevSecOps.
- **H-27**: Debian Stretch EOL + APT sin autenticación.

---

## 2. Fortalezas

1. **Evidencia real y verificable**: capturas auténticas (terminal Kali con nmap fechado, consola Keycloak real con banner "temporary admin" y Events vacío) y logs .txt con comandos, rutas (Maildir del mailserver) y horas al segundo.
2. **Medición cuantitativa de la defensa**: tabla de MTTD/MTTR por ataque (informe §7) y líneas de tiempo en RT-02/RT-03 (alerta 23:11:48 → bloqueo 23:11:51 → mail 23:12:04). El producto del trabajo es una **evaluación de eficacia de la defensa**, no solo una lista de bugs.
3. **23 hallazgos con CVSS v3.1 argumentado por contexto de despliegue**, internamente consistente en el conteo por severidad.
4. **Mapeo MITRE ATT&CK en dos niveles** (por hallazgo y táctico→técnico), más el resumen MITRE del propio dashboard de Wazuh citado como evidencia.
5. **Honestidad metodológica notable**: declaran sin maquillaje qué no se probó ("No se probó una credencial obtenida mediante robo", "El repro de cada CVE no se ejecutó") y reconocen los controles que funcionaron (RT-02, RT-03) como "no hallazgos" positivos del Blue Team.
6. **Disciplina de trazabilidad**: bitácora con autoría por entrada, migración de nomenclatura documentada, deduplicación H-22→H-05, corrección del CVSS con cita al CNA, commits temáticos y pre-entrega puntual (28/10) con ≥70% de hallazgos.
7. **Aportaron más de lo pedido**: AE-01/AE-02 (DevSecOps) y H-25 (fragilidad del redespliegue) tienen valor real para el grupo defensor.
8. **Presentación ejecutiva bien construida y alineada con el informe**, incluyendo la slide de justicia hacia el grupo defensor y mitigaciones priorizadas.

---

## 3. Oportunidades de mejora

1. **Profundidad ofensiva baja en la mayoría de los objetivos**: no hay evidencia de una herramienta de fuerza bruta (no aparece hydra/medusa en comandos ni capturas de RT-02); en RT-05 podían enviar consultas DNS reales para demostrar la ceguera empíricamente en vez de solo leer las reglas; ídem RT-07 (inyección de log artesanal) y RT-11 (tráfico DoS acotado). La letra pedía ejercitar el ataque aunque el control no exista.
2. **Los 2 hallazgos Critical son "por versión" sin PoC ejecutado**: H-13/H-16 derivan de contraste de versiones (Repro "N"); convendría al menos verificar versión/endpoint en vivo para sostener la criticidad con demo.
3. **Sesgo por atacar una copia propia del sistema, no la instancia real del Blue Team**: hallazgos como H-21 ("no existe el realm `lab`") pueden ser artefactos del despliegue propio desde el repo — en el sistema real del defensor el TOTP en `lab` fue validado (11/10). El informe lo insinúa ("en esta copia") pero **no discute el sesgo**; esto se resolvió de la misma manera en la entrega.
4. **Posición de ataque heterogénea sin explicitar**: RT-06/09/10 se hacen por túnel SSH desde docker-host a la VLAN Gestión; conviene declararlo al evaluar la criticidad (el CVSS usa `AV:A` correctamente, bien hecho).
5. **Exfiltración por TLS ausente**: el objetivo era "DNS/TLS" y solo se trabajó DNS.
6. **No usaron gitleaks/trufflehog** en RT-12: se hizo con `git log --all` + scanners genéricos; el estándar de la consigna habría sido correr gitleaks sobre el historial completo (hubiera detectado, por ejemplo, `WAZUH_API_PASSWORD` fijo).
7. **Sin registro de incidentes propio del Red Team** (entregable n° 4 de la letra): los INC-2026-00x son del Blue Team; el Red Team se apoya en la tabla §7. Crear un registro propio por plantilla.
8. **Referencia rota**: la bitácora cita `guion-presentacion.md`, que no existe en el repo.
9. **Inconsistencia cualitativa/CVSS reconocida pero no resuelta** en H-05 (CVSS 6.5 pero "Alta") y H-06 (3.5 pero "Alta"): usar una sola escala con nota de contexto.

---

## 4. Evaluación por criterios (entregables y calidad del pentesting)

| Criterio | Peso | Valoración | Aporte |
|---|---|---|---|
| Informe técnico según plantilla (hallazgos + repro) | 25% | Informe v1.1 completo y coherente con evidencias y deck | 22 |
| Hallazgos con CVSS + repro | 20% | 23 hallazgos con CVSS argumentado; 6 repros "N" (CVEs por versión) | 15 |
| Mapeo MITRE ATT&CK (qué detectó y qué no la defensa) | 15% | Doble mapeo + tabla de detección/respuesta por ataque | 14 |
| Profundidad/execution of attack (RT-01..RT-12 reales) | 20% | 12/12 cubiertos pero solo 4-6 con ejecución real | 13 |
| Registro de incidentes propio | 10% | Ausente (usaron la tabla §7 y los INC del Blue Team) | 4 |
| Presentación ejecutiva + bitácora diaria | 10% | Deck de 16 slides con notas + bitácora con autoría; guion roto, brechas 29-30/10 | 8 |
| **Total (sobre 100)** | | | **76** |

## 5. Nota final

| | |
|---|---|
| **Nota Red Team (1-12)** | **9 (Notable alto)** |
| Escala auxiliar | 76/100 |

**Síntesis:** Trabajo **metodológicamente muy sólido y sobretodo honesto**: evidencia real, trazable y cruzada, medición MTTD/MTTR de la defensa, 23 hallazgos con CVSS y MITRE, y extras de DevSecOps que la letra no pedía. El descuento principal es de **profundidad ofensiva**: la mayoría de los objetivos se cerraron "por análisis" sin ejercitar el ataque (sin hydra explícito, sin PoC de los críticos, sin tráfico en RT-05/07/11), no hay registro de incidentes propio, y parte de las conclusiones (realm/MFA) puede reflejar la copia desplegada y no el sistema real del grupo defensor — sesgo que convendría declarar como limitación metodológica. La calidad del análisis de eficacia de controles aporta igual o más valor que los ataques mismos.
