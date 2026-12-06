# Resumen de evaluación — Grupo Diego Koci

**Asignatura:** TSI — Taller de Ciberseguridad Orientada al Desarrollo
**Fecha:** 04/11/2026

| Tarea | Repositorio | Nota (1-12) |
|---|---|---|
| **Blue Team** (SGSI web `sistema-rsi`) | [DieAndres/sistema-rsi](https://github.com/DieAndres/sistema-rsi) (branch `main`) | **8** |
| **Red Team** (ataque al gestor de contraseñas del grupo Varela) | [varelafervenza/tsi-obligatorio](https://github.com/varelafervenza/tsi-obligatorio/tree/RedTeam) (branch `RedTeam`) | **7** |
| **Promedio del grupo** | | **7,5** |

**Evaluación detallada:** ver [`evaluacion-blue-team.md`](evaluacion-blue-team.md) y [`evaluacion-red-team.md`](evaluacion-red-team.md).

## Síntesis

### Blue Team — 8
El sistema funcionalmente más completo y con mejor ingeniería de la cohorte: backend NestJS con 29 modelos y 20 migraciones, frontend de 19 páginas, **5 exportadores normativos reales** (MCU 5.0 con perfiles oficiales AGESIC, BCU, COBIT, SoA ISO, URCDP con registro real), KPIs configurables, ciclo de incidentes con enforcement real, **auditoría transaccional con rollback**, sesiones certificadas por el atacante, nginx con TLS + rate-limit diferenciado, Wazuh integrado con demo verificada, 32 suites de tests y `npm audit` bloqueante en pre-push. Honestidad normativa (SoA de 93 controles con estado real).
**Pendientes:** sin remediar la causa raíz IDOR 8.1 reportada por el atacante (UnitScopeGuard sigue sin tocar en `main`), sin ValidationPipe (mass assignment), sin Excel MCU (0 de 4 exigidos), bitácora excluida del repo, sin tag v1.0, sin video demo, backup/restauración no ejecutados, docs desfasados (declaran menos de lo que hay).

### Red Team — 7
Pentesting real sobre el gestor de contraseñas de otro grupo (tag v1.0 fijado en el alcance): **14 pruebas numeradas, 13 ejecutadas**, 4 hallazgos (acceso sin token a events/kpis CVSS 5.3, replay de evento firmado, TOTP abandonado sin confirmación, sesión sin vencimiento), todos **verificados contra el código del objetivo sin un solo error técnico**. Disciplina de límites excepcional, reproducibilidad sobresaliente (colecciones Postman + generador de firmas JWS + SHA256SUMS), y los dos entregables ISACA propios (incidentes y vulnerabilidades) completos — algo que faltó en otros grupos.
**Pendientes:** informe solo v0.3 preliminar (firmas "pendientes"), sin presentación ejecutiva, bitácora diaria vacía, CVSS faltante en 2 de 4 hallazgos, sin matriz RT-01..RT-12 ni tabla OWASP, y dos problemas de fondo: **14 de 54 hashes de evidencia no coinciden con sus SHA256SUMS** (contradice su propia nota de publicación) y **la primera campaña se ejecutó antes de la ventana 28/10** (ROE, aunque declarado honestamente).

## Observaciones para el docente

1. **Cadena de reciprocidad confirmada**: la cohorte completa se cruzó siguiendo el esquema blue/red. Diego Koci (blue: `sistema-rsi`) fue el blanco del Red Team de Rampoldi–Queirolo, y su Red Team atacó el gestor de contraseñas de Duarte–Morales–Varela (fijando el tag v1.0 como versión evaluada) — encontró la misma clase de debilidad "rutas sin token" que ese grupo ya había remediado en incidents/alerts pero que persistía en events/kpis.
2. **Distribución de commits en el Blue Team**: Diego Koci 59/73 commits (81%) y "DieAndres" 14/73 (19%) con divisiones de trabajo coherentes con el acuerdo interno (`decisiones_comunes_blue_team_rsi.md`): Koci → gestión/cumplimiento/exportadores; Andrés → plataforma/seguridad/Wazuh. La contribución está bien repartida por módulo. En el Red Team el trabajo es monotipada por el autor Git `DieAndres`, sin un "Diego Koci" formalizado en el entregable (nombres/firmas en blanco).
3. **Ambas entregas de este grupo comparten el mismo patrón**: núcleo sólido con evidencia verificada, cadencia formal incompleta en la fase final (tags Excels/bitácora/docs de cierre). El potencial de la nota es superior a la entregada a la fecha de corte.

## Contenido de esta carpeta
```
evaluaciones_2026/
├── grupo-koci/
│   ├── 00-RESUMEN-EVALUACION.md   ← este archivo
│   ├── evaluacion-blue-team.md    ← evaluación completa Blue Team (nota 8)
│   ├── evaluacion-red-team.md     ← evaluación completa Red Team (nota 7)
│   ├── sistema-rsi/               ← repo Blue Team clonado (branch main)
│   └── tsi-obligatorio/           ← repo con el Red Team (branch RedTeam)
├── grupo-duarte-morales-varela/   ← grupo 1 (ya evaluado)
└── grupo-rampoldi-queirolo/       ← grupo 2 (ya evaluado)
```

## Tablero final de la cohorte (3 grupos)

| Grupo | Blue | Red | Promedio |
|---|---|---|---|
| Duarte · Morales · Varela | 10 | 9 | 9,5 |
| Rampoldi · Queirolo | 8 | 10 | 9 |
| **Koci** | **8** | **7** | **7,5** |
