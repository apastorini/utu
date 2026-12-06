# Resumen de evaluación — Grupo Renzo Rampoldi · Felipe Queirolo

**Asignatura:** TSI — Taller de Ciberseguridad Orientada al Desarrollo
**Fecha:** 04/11/2026

| Tarea | Repositorio | Nota (1-12) |
|---|---|---|
| **Blue Team** (infraestructura de defensa "FinSegura S.A.") | [fmq203/TSI-2026-Infra](https://github.com/fmq203/TSI-2026-Infra) (branch `main`, tag `v1.0`) | **8** |
| **Red Team** (ataque al sistema RSI del grupo DieAndres) | [DieAndres/sistema-rsi](https://github.com/DieAndres/sistema-rsi/tree/red-team) (branch `red-team`) | **10** |
| **Promedio del grupo** | | **9** |

**Evaluación detallada:** ver [`evaluacion-blue-team.md`](evaluacion-blue-team.md) y [`evaluacion-red-team.md`](evaluacion-red-team.md).

## Síntesis

### Blue Team — 8
Infraestructura de defensa **real y reproducible**: 4 VLANs con nftables policy drop, Suricata con 5 firmas propias, Wazuh 4.9 completo (manager+indexer+dashboard) con **2 cadenas SOAR demostradas con evidencia forense** (fuerza bruta SSH → firewall-drop en ~3 s; webshell detección por FIM → aislamiento en el mismo segundo preservando el canal 1514 al SIEM), Cowrie, Postfix, Keycloak+TOTP (demo). Excels MCU completados de verdad (47 controles, 22 activos, RACI de 16 procesos) y bitácora honesta con declaración de lagunas.
**Pendientes:** MFA no obligatorio (y realm `lab` no versionado en el repo), dashboard del SIEM sin login, 3er playbook y 2do canal de alerta sin cerrar, Wazo ausente (recorte solo en notas internas), honeypot sin alertar (el Red Team externo demostró 0 alertas), sin reglas de exfil DNS/DoS, backup+restauración no ejecutados, retención 90 días no configurada, docs `10` y `28` ausentes, tag v1.0 congelado 6 días tarde, ~55 commits de Felipe vs 3 de Renzo.

### Red Team — 10
El Red Team con mayor ejecución real de la cohorte: 12 hallazgos **todos con PoC ejecutado contra instancia viva** (IDOR/BAC 8.1, mass assignment con backdoor MFA, replay TOTP, enumeración por timing, DoS acotado, gitleaks), descartes probados (XSS por fuzzing, CRLF crudo, prisma), causa raíz única verificada (UnitScopeGuard por substring), los 7 entregables completos + extra (capa ATT&CK Navigator), reversión documentada y ética ejemplar.
**Pendientes:** la función Detectar del defensor se evaluó por auto-declaración sin ensayar su Wazuh real, evidencia textual narrativa (sin transcripts crudos), sin informe preliminar formal del 28/10, y carga desparejada (casi todo el trabajo registrado es de Felipe).

## Observaciones para el docente
1. **Integración entre grupos**: este sistema "FinSegura" fue el blanco del Red Team del grupo Duarte–Morales–Varela (informe con 23 hallazgos: 2 críticos, 11 altos). Ese informe sirve como prueba externa del desempeño real: el sistema defendió muy bien los ataques con firma (SSH, webshell, recon WAN) y falló en huecos sin regla (DNS, honeypot, DoS) y en la superficie de gestión (MFA, consolas sin login, secretos por defecto).
2. **Balance de carga en ambos trabajos**: en Blue Team (55 commits vs 3) y en Red Team (bitácora casi toda de FMQ) la contribución individual de Renzo Rampoldi no queda evidenciada. Vale revisarlo en la defensa oral si la cátedra pondera por integrante.

## Contenido de esta carpeta
```
evaluaciones_2026/
├── grupo-rampoldi-queirolo/
│   ├── 00-RESUMEN-EVALUACION.md        ← este archivo
│   ├── evaluacion-blue-team.md         ← evaluación completa Blue Team (nota 8)
│   ├── evaluacion-red-team.md          ← evaluación completa Red Team (nota 10)
│   ├── TSI-2026-Infra-blue/            ← repo Blue Team clonado (branch main)
│   └── sistema-rsi/                    ← repo con el Red Team (branch red-team)
└── grupo-duarte-morales-varela/        ← grupo anterior (ya evaluado)
```
