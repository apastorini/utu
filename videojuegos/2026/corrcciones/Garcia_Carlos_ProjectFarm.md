# Corrección — MARS & ME (granja marciana, estilo Harvest Moon / Stardew)

| | |
|---|---|
| **Materia** | Taller de Videojuegos 2D · 2026 |
| **Integrante** | Carlos García (proyecto individual) |
| **Repo** | https://github.com/charliexover/TV2D2026-ProjectFarm (14 commits, del 2026-09-27 al 2026-11-05) |
| **Fecha de corrección** | 07/11/2026 |

> El juego es "MARS & ME": granja en Marte — el protagonista reconstruye la base para pagar la operación de su mascota. Mecánicas de cultivo, oxígeno, reciclaje, expediciones, árbol de habilidades, NPCs con diálogos, partidas con slots de guardado y un ending narrativo.

---

## Verificación práctica realizada

- ⚠️ **Ejecutado con problema de arranque**: `python main.py` desde la carpeta del paquete falla por imports (`ModuleNotFoundError: No module named 'projectFarm'`); desde la raíz con `python -m projectFarm.main` funciona. **Es una trampa de instalación que el README no documenta.**
- ⚠️ **Sin `requirements.txt`**: el juego necesita además **pytmx** y **pyscroll** (agregados en octubre) y sin instalarlas no arranca — pude hacerlo funcionar instalándolas a mano. El build `.exe` de Google Drive funciona, pero la **consigna pide documentar cómo instalar y ejecutar el código fuente** — eso no está.
- ✅ Con pytmx + pyscroll instalados: corre estable (probado 15 s, sin errores).
- ⚠️ **Video**: no hay video en el repo; hay un **trailer en YouTube: 1:55 (115 s)** — la consigna pide **15–40 s**. Excede por ~3× el máximo.

---

## Cumplimiento de requisitos comunes de la consigna

| Requisito | Estado | Observación |
|---|---|---|
| Pantalla de inicio con "Comenzar Juego" | ✅ | `TitleScene` con parallax animado del jugador |
| Pantalla de Game Over + volver al menú | ❌ | **No existe condición de derrota**: si el oxígeno llega a 0 queda en 0 y no ocurre nada (`game_scene.py` líns 752–755). Sin Game Over, ni pantalla de derrota |
| Pantalla de Victoria + volver al menú | ✅ | `EndingScene` con música propia y fundido animado (Happy Ending) |
| **Uso del motor del curso (herencia)** | ❌ | **No usa el motor de clase**: `engine/` es un mini-motor propio (`GameLoop` de 31 líneas) y las escenas (`GameScene`, `HomeScene`, `CaveScene`...) y los objetos (`Jugador`, `Rover`, `Parcela`) **no heredan de ninguna clase base**. La consigna exige heredar de las clases del motor realizado en clase |
| Sonido al interactuar con botones/interfaz | ✅ | Efectos por acción (plantar, comprar, vender, PC) y música por situación |
| README con instalación y ejecución paso a paso | ❌ | El README cubre el **build .exe** de Google Drive, pero **no cómo correr el código fuente** (sin `pip install pygame pytmx pyscroll` no arranca) |
| Documento de diseño | ⚠️ | **No hay documento de diseño**. El README cuenta la evolución (gifs) y decisiones de arte/nivel/música, pero no las mecánicas ni decisiones de jugabilidad |
| Lista de assets y origen/licencia | ✅ | Bien documentada en el README: pixel art a mano en LibreSprite, música con OFFBEAT (libre), sonidos grabados propios y editados con AudioMass, mapas en Tiled || Video 15–40 s | ❌ | Trailer 115 s (máximo 40) |
| Tecnología Python + Pygame | ✅ | Pygame + pytmx + pyscroll (Tiled) |

---

## Fortalezas

1. **Alcance de mecánicas muy grande**: cultivo con parcelas, oxígeno con tormenta de arena y zona segura, reciclaje de chatarra, expediciones al Data Center, árbol de habilidades, sistema de mails de misiones, NPCs con diálogo, tienda de mejoras (traje antitormenta, regadera mejorada), **slots de guardado** en AppData y ending con la historia. Es el más ambicioso en sistemas de los cuatro revisados.
2. **Arte con proceso visible**: sprites hechos a mano píxel por píxel en LibreSprite con paleta inspirada en fotos reales de Marte (hay evidencia en `screenshots/`); mapas con editor Tiled (`.tmx` versionados).
3. **Audio con fuente declarada y honesta**: grabaciones propias de objetos cotidianos limpiadas en AudioMass, música hecha en OFFBEAT — todo libre y documentado.
4. **Historial de git saludable**: prototipo temprano del loop (1-oct), entregas incrementales cada semana hasta 5-nov; se ve el rework de oxígeno y añades de mecánicas.
5. **Nombre y narrativa propios** ("Mars & Me" → "Marley & Me") — identidad y humor consistentes.

## Correcciones / Faltantes

1. ❌ **Migrar al motor del curso** (o declarar el motor propio con evaluación del docente): las escenas no heredan de las clases del motor de clase — es un requisito explícito.
2. ❌ **No hay Game Over**: si el diseño es "no se puede perder", deciselo como decisión con el docente — pero la consigna exige una pantalla de Game Over. Sugerencia mínima: si el oxígeno llega a 0 fuera de la base, se desmaya → `GameOverScene` con volver al menú (es fácil de implementar con la infraestructura actual, reto: la función ya tiene el `if`).
3. ❌ **Video de 40 s máximo**: producir un corte de 15–40 s (el material de 115 s permite; hay que recortarlo).
4. ❌ **README sin pasos de instalación del código fuente**: agregar venv + `pip install -r requirements.txt`.
5. ❌ **`requirements.txt`**: crearlo con `pygame`, `pytmx`, `pyscroll` — 3 líneas, el juego no correría en otra computadora sin esto.
6. ⚠️ **Documento de diseño**: dedicar una página a mecánicas y decisiones (por qué el oxígeno solo se gasta con movimiento, diseño de tormentas, papel del árbol de habilidades, misiones del mail...).
7. Detalle: `main.py` falla si se corre como script desde su carpeta; agregar un `README` con la línea exacta `python -m projectFarm.main` o hacer imports relativos.

---

## PUNTAJE: 6 / 12

Justificación: el proyecto es ambicioso en mecánicas y el arte/audio/proceso están bien trabajados; pero incumple simultáneamente tres requisitos duros de la consigna (**motor del curso**, **Game Over/derrota**, **video de 40 s**) y le falta la documentación de instalación (`requirements.txt` + pasos). La calidad de sistemas merece un desarrollo importante, pero la nota refleja los cuatro entregables en rojo. **Alcanza 9 si entrega: requirements.txt + README de instalación + video ≤ 40 s + pantalla de Game Over; y 10–11 si además usa (o justifica) el motor del curso.**

---

## Dos preguntas para la defensa

1. **Rendering y mapa (pytmx + pyscroll):** tenés mapa de Tiled, cámara libre y entidades que caminan por el mapa. ¿En qué orden dibujás el suelo, el jugador y los muros para que al caminar *detrás* de una pared se le dibuje todo correcto (sin taparlo)? Explicá el Y-sorting: cuál es la clave de ordenamiento y cómo la computás con la cámara (`camera.to_map`). Y concretamente: ¿qué hace el objeto `Ending` en la capa `Salida` del `.tmx` — cómo decide el código que Tano terminó la partida?

2. **Diseño de la condición de derrota:** el oxígeno se consume solo con movimiento, hay zona segura y tormentas con multiplicador — pero si llega a 0 el jugador *no pasa nada*: queda quieto con el auriculo en 0. ¿Cuál era el plan de diseño en este punto? Si por ejemplo el diseño dice "no hay derrota", ¿qué la sostenía del ritmo o la tensión, y qué alternativa propondrías con la infraestructura ya armada? (El ejercicio real de diseño: perder casi no tiene costo en Stardew, pero sí consecuencia de recursos — ¿cómo sería en Mars & Me?)
