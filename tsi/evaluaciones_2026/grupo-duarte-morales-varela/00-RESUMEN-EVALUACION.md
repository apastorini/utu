# Resumen de evaluación — Grupo Horacio Duarte · Pablo Morales · Andrés Varela

**Asignatura:** TSI — Taller de Ciberseguridad Orientada al Desarrollo
**Fecha:** 04/11/2026

| Tarea | Repositorio | Nota (1-12) |
|---|---|---|
| **Blue Team** (sistema propio: gestor de contraseñas zero-knowledge + control central SIEM) | [varelafervenza/tsi-obligatorio](https://github.com/varelafervenza/tsi-obligatorio) | **10** |
| **Red Team** (ataque al sistema "FinSegura S.A." de otro grupo) | [fmq203/TSI-2026-Infra · branch `RedTeam`](https://github.com/fmq203/TSI-2026-Infra/tree/RedTeam/docs-red-team) | **9** |
| **Promedio del grupo** | | **9,5** |

**Evaluación detallada:** ver [`evaluacion-blue-team.md`](evaluacion-blue-team.md) y [`evaluacion-red-team.md`](evaluacion-red-team.md).

## Síntesis

### Blue Team — 10
Sistema completo y honesto: Argon2id + XChaCha20-Poly1305 probados, TOTP, eventos firmados RS-256 por agente, control central FastAPI con correlación, **Wazuh 4.14.8 real** con reglas custom, Grafana, backups con restauración probada, KPIs no maquillados (declaran MTTR 21 h 38 min y RNF incumplido en frío), documentación ISACA/MCU 5.0 completa con Excel realmente llenados, gitleaks en pre-commit y descubrimiento/remediación de una vulnerabilidad propia (V10) antes del tag `v1.0`.
**Pendientes:** RF-15 (buscador/filtros en UI), auto-creación de incidentes desde alertas (hoy es manual y el C4 lo describe mal), segundo canal de alertas, retención solo en arranque, contador de fuerza bruta no persistente, RACI desactualizado y fallback `changeme`.

### Red Team — 9
Pentesting del 25-31/10 sobre "FinSegura S.A." (otro grupo) con informe de 23 hallazgos + 3 observaciones, CVSS v3.1 argumentado, doble mapeo MITRE, MTTD/MTTR por ataque, bitácora diaria, deck de 16 slides y evidencia real verificable. Extras valiosos: AE-01 (Trivy/Semgrep), AE-02 (CVEs de dependencias) y H-25 (la defensa cae tras un redespliegue).
**Pendientes:** profundidad ofensiva (solo 4-6 de 12 objetivos ejecutados de verdad; sin hydra en RT-02, sin tráfico en RT-05/07/11), PoC ausente en los 2 Critical "por versión", sin registro de incidentes propio, sin gitleaks, y sesgo por atacar una copia propia del sistema (realm `lab` inexistente en su copia) no declarado explícitamente como limitación.

## Observación para el docente
- La verificación de autores confirma que los tres integrantes trabajaron en ambos lados (git: commits de Andres Varela, Pablo Morales y Horacio Duarte; bitácoras con autoría individual).
- En el Blue Team, el 15% de "desempeño Red Team (recibido)" refleja que otro grupo encontró la vulnerabilidad V10 (alertas/incidentes sin token), ya remediada antes del tag — el grupo no la ocultó.

## Contenido de esta carpeta
```
evaluaciones_2026/
└── grupo-duarte-morales-varela/
    ├── 00-RESUMEN-EVALUACION.md      ← este archivo
    ├── evaluacion-blue-team.md       ← evaluación completa Blue Team (nota 10)
    ├── evaluacion-red-team.md        ← evaluación completa Red Team (nota 9)
    ├── TSI-2026-Infra/               ← repo Red Team clonado (branch RedTeam)
    └── tsi-obligatorio/              ← repo Blue Team clonado (branch master)
```
