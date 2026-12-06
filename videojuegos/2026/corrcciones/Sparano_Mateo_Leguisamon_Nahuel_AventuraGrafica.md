# Corrección — La Isla Olvidada (aventura gráfica point-and-click)

| | |
|---|---|
| **Materia** | Taller de Videojuegos 2D · 2026 |
| **Integrantes** | Mateo Sparano · Nahuel Leguisamon |
| **Repo** | https://github.com/Nahuellx7/AventuraGrafica (31 commits del 21-oct al 13-nov, con merges de ramas entre ambos) |
| **Fecha de corrección** | 13/11/2026 |

> Point-and-click en una isla misteriosa: reactivar el faro abandonado. Verbos (Mirar/Usar/Hablar/Agarrar), inventario de 5 slots con combinación por NPCs, 10 locaciones conectadas, diálogos ramificados (Bruno el farero, el herrero que forja llaves), 2 puzles (luces del faro en secuencia + código de 4 dígitos del búnker), sistema de vidas con corazones y transiciones con estado conservado.

---

## Verificación práctica realizada

- ✅ **Ejecutado** (`python -m aventuraGrafica.main`): corre estable.
- ✅ **4.174 líneas** con arquitectura organizada: `GameScene` repartida en mixins de entrada/interacciones/renderizado, `PuzzleManager` aparte, y 10 escenas de locación delegadas.
- ✅ **demo.mp4: 1:00 (60 s)** — ⚠️ **20 s por encima del máximo de 40 s** de la consigna.
- ⚠️ Sin `requirements.txt` (el README indica `pip install pygame`, sin versión).

---

## Cumplimiento de requisitos comunes de la consigna

| Requisito | Estado | Observación |
|---|---|---|
| Pantalla de inicio con "Comenzar Juego" | ✅ | Menú con música propia y volumen |
| Pantalla de Game Over + volver al menú | ✅ | `GameOverScene(Scene)` con sistema de corazones |
| Pantalla de Victoria + volver al menú | ✅ | `VictoryScene(Scene)` al resolver el búnker |
| **Uso del motor del curso (herencia)** | ✅ | `AventuraGrafica(Game)`, `GameScene(Scene)`, menú/GO/victoria como `Scene`; usa `engine/audio`, `dialogue_manager`, `hotspot`, `inventory`, `ui` del curso. Las 10 locaciones son clases puras delegadas (no `Scene`) — decisión razonable, conviene declararla |
| Sonido al interactuar con botones/interfaz | ✅ | Sonidos de pasos, puertas (abrir/cerrar), música por escena (aldea, bosque, playa, menú) coordinada con la escena |
| README con instalación y ejecución paso a paso | ✅ | Venv por OS, pip, comando exacto, controles, F1 de depuración |
| Documento de diseño | ⚠️ | **No hay documento de diseño aparte**: el README describe mecánicas y arquitectura (patrones de diseño, componentes) pero no las **decisiones de jugabilidad** (por qué vidas, por qué 5 slots, por qué la luna como escena oculta, balance de los puzles) |
| Lista de assets y origen/licencia | ❌ | **No existe**: 4 MP3 de música y ~30 PNG sin declarar origen ni licencia (¿compuestos por código, IA, descargados?). La consigna la exige |
| Video 15–40 s | ❌ | 60 s (máximo 40) |
| Tecnología Python + Pygame | ✅ | Pygame puro |

## Mínimos de la opción asignada (aventura gráfica)

| Requisito | Estado |
|---|---|
| Verbos de acción | ✅ Mirar/Usar/Hablar/Agarrar (teclas 1–4 + interfaz) |
| Inventario con combinación | ✅ 5 slots con límite, combinación mediante NPCs (herrero forja llaves) |
| ≥ 3 escenarios conectados con zona navegable | ✅ 10 locaciones con polígonos caminables y hotspots |
| Diálogos con opciones múltiples | ✅ Bruno y el herrero con árboles ramificados |
| ≥ 2 puzles | ✅ 2 (secuencia de luces del faro + código del búnker) |
| FSM + hotspots | ✅ FSM (`EstadoJuego`) + hotspots del motor con F1 de depuración |

---

## Fortalezas

1. **Trabajo en pareja visible en el historial**: commits de ambos integrantes con merges de ramas (`sounds-puertas`, `nuevo_puzzle`) — la colaboración queda registrada en el git, no solo en el README. Y se ve el reparto: Nahuel (hotspots, interfaz, audio, estructura) y Mateo (escenas, sprites, puzzles, música).
2. **Arquitectura con criterio**: `GameScene` dividida en tres mixins (`game_scene_input/interactions/rendering`) + `game_scene_config` con el estado compartido; escenas de locación con hotspots y polígonos como constantes de clase. README documenta los patrones (composición, delegación, SRP) — lo menos común en el curso.
3. **Contenido de aventura generoso**: 10 locaciones con arte propio (variantes "alt" de escenas por estado, cielo animado, niebla, luna como secreto), 2 NPCs con diálogos útiles a la progresión (no decorativos), vidas y game over con corazones (le suma tensión a un género que normalmente no pierde).
4. **Puzles encadenados**: la secuencia de luces del faro revela el código del búnker — el segundo puzle se alimenta del primero, no son dos acertijos aislados.
5. **Estado conservado entre escenas** (transiciones fluidas) y `F1` de depuración de hotspots — cuidado con la experiencia de corrección.

## Correcciones / Faltantes

1. ❌ **Video 60 s** → recortar a ≤ 40 s.
2. ❌ **Lista de assets con origen/licencia**: crear un `ASSETS.md` declarando de dónde salen los 4 MP3 y los sprites (si son generados por IA o de packs libres, nombrar la fuente y la licencia).
3. ❌ **Documento de diseño**: separar en un `DISENO.md` las decisiones de jugabilidad que hoy viven dispersas en el README.
4. ⚠️ **`requirements.txt`**: crearlo con `pygame==2.6.1` (el README dice "Python 3.8+" pero el código usa Pygame 2.x moderno).
5. Detalle: las escenas de locación no heredan de `Scene` del motor (son delegadas por `GameScene`); agregar una línea en el README de por qué esa elección, para que no parezca un olvido del requisito de herencia.

---

## PUNTAJE: 8 / 12

Justificación: juego completo y bien organizado con herencia real del motor, trabajo en pareja demostrable en el historial, más contenido que el promedio de la opción (10 locaciones, 2 NPCs útiles, puzles encadenados) y README de instalación impecable. Bajan puntos: el **video fuera de rango (60 s)**, la **ausencia total de la lista de assets** (la única de la tabla en rojo absoluto), el **documento de diseño** sin separar y sin decisiones de jugabilidad, y el `requirements.txt` inexistente. **Entregando video ≤ 40 s + ASSETS.md + DISENO.md, llega a 10; con los dos requisitos documentales y el video en rango, el trabajo sostiene la nota.**

---

## Dos preguntas para la defensa

1. **Composición y mixins (arquitectura elegida):** `GameScene` hereda de tres mixins y **compone** 10 escenas de locación que son clases puras, no `Scene` del motor. ¿Por qué delegar en clases puras en vez de que cada locación sea una escena registrada del motor — qué problema de estado resuelve esa decisión? ¿Dónde vive el estado compartido entre locaciones (`game_scene_config`) y qué pasaría si dos mixins definieran un método con el mismo nombre — qué regla de resolución (MRO) aplicaría y por qué no les pasó?

2. **Puzles encadenados:** la secuencia de luces del faro revela el código del búnker. ¿Dónde vive el resultado del primer puzle (`PuzzleManager`) y qué pasa si el jugador llega al búnker **sin resolver el faro** — está bloqueado con mensaje, o puede adivinar el código por fuerza bruta (¿hay límite de intentos)? Y de diseño: ¿por qué el herrero "forja" la llave en vez de darla — qué función de progresión cumple ese paso intermedio en el camino al faro?
