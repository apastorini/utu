# Corrección — Varado en Kepler (aventura gráfica espacial 16 bits)

| | |
|---|---|
| **Materia** | Taller de Videojuegos 2D · 2026 |
| **Integrante** | Alan Pibeti (proyecto individual) |
| **Repo** | https://github.com/alanpibeti2/varado-en-kepler-2 (1 commit, 2026-11-13: "Varado en Kepler: juego completo") |
| **Fecha de corrección** | 13/11/2026 |

> Point-and-click estilo Monkey Island en pixel art 16 bits: la cápsula se estrella en un planeta rojo y hay que reactivar un robot minero, conseguir un cristal en una cueva oscura y hacer despegar un cohete abandonado. Verbos (Mirar/Coger/Usar/Hablar), mochila con combinación de ítems, 3+ escenarios conectados, diálogos con opciones, FSM, polígono caminable por ray casting, intro con video y final con video.

---

## Verificación práctica realizada

- ✅ **Ejecutado** (`python jugar.py` con pygame 2.6.1): corre estable.
- ✅ **7.613 líneas** con separación limpia motor/juego (`engine/` genérico de 15 clases, `kepler/` de contenido; regla explícita: *"engine/ nunca importa nada de kepler/"*).
- ⚠️ Sin `requirements.txt` (el README dice pygame-ce; corre igual con pygame 2.6.1).
- ❌ **No hay video de la entrega en el repo** (hay un video del final del juego como asset, pero no el video de 15–40 s).

---

## Cumplimiento de requisitos comunes de la consigna

| Requisito | Estado | Observación |
|---|---|---|
| Pantalla de inicio con "Comenzar Juego" | ✅ | Menú con música propia |
| Pantalla de Game Over + volver al menú | ✅ | `estados/game_over.py` (también hay estado de "llegada errónea") |
| Pantalla de Victoria + volver al menú | ✅ | `estados/final.py` con video de cierre (`video_final.ogg`) |
| Uso del motor del curso (herencia) | ❌ | **Motor propio genérico** (`Estado`, `Juego`, `Escena`, `Actor`, `Inventario`, `Dialogo`, `ZonaCaminable`, `HojaSprites`...). Buena arquitectura y FSM real, pero no son las clases del motor de clase ni hay documento que lo justifique |
| Sonido al interactuar con botones/interfaz | ⚠️ | Música por escena y voces por personaje; no se verifican efectos de clic en botones de menú/verbos declarados |
| README con instalación y ejecución paso a paso | ⚠️ | Instalación en 2 líneas + controles completos + solución + tabla de dónde cumple cada requisito — pero **sin `requirements.txt`** y menciona pygame-ce |
| Documento de diseño | ❌ | **No existe** un doc de diseño (decisiones de jugabilidad/mecánicas). El README describe estructura y solución, no decisiones |
| Lista de assets y origen/licencia | ❌ | **Problema serio**: la carpeta de sonidos incluye **música con copyright sin autorización ni declaración** — "Cornfield Chase – Hans Zimmer" (banda sonora de *Interstellar*), tema de batalla de **Pokémon ORAS** (Nintendo), "Green Alien Singing Pompeii", y archivos sin origen declarado. `LEEME.txt` explica dónde suena cada uno, pero no de dónde salió ni su licencia. Redistribuir estos MP3 en un repo público **no es permitido** por sus derechos |
| Video 15–40 s | ❌ | Ausente |
| Tecnología Python + Pygame | ✅ | Pygame/pygame-ce con resolución pixelada 320×200 escalada |

## Mínimos de la opción asignada (aventura gráfica)

| Requisito | Estado |
|---|---|
| Verbos de acción | ✅ Mirar/Coger/Usar/Hablar con verbo activo |
| Inventario con combinación | ✅ Mochila con recetas (batería + cable, linterna) |
| ≥ 3 escenarios conectados navegables | ✅ Choque ↔ Cueva ↔ Plataforma (y playa/mercado/boletería adicionales), flechas de borde |
| Diálogos con opciones múltiples | ✅ Robot R-7 con árbol ramificado (pistas y código de la consola) |
| ≥ 2 puzles | ✅ 3 (robot, compuerta/linterna, consola AZUL-3) |
| FSM + polígonos de navegación | ✅ Estados MENU/JUGANDO/INVENTARIO/DIÁLOGO/FINAL + `ZonaCaminable` por ray casting |

---

## Fortalezas

1. **Arquitectura de motor propia realmente bien separada**: FSM de estados pura, navegación por polígono con ray casting (el requisito técnico más exigente de la opción, resuelto de verdad), hoja de sprites PNG+JSON con pipeline de regeneración (`python -m kepler.generar_hoja`) y fallback: *si se borra `assets/`, el juego vuelve a dibujar todo con código*. Ese plan B de arte es una idea de ingeniería excelente.
2. **El juego está terminado**: intro con choque sincronizado a la música, 5+ escenarios (incluso un mercado con boletería), diálogos con pistas (el código 4-7-1 de la cueva), voces por personaje en bucle, final con video, y solución completa documentada en el README.
3. **Escalado de pixel art correcto** (320×200 escalado) y texturas de piso repetibles de 16×16 — cuidó el estilo 16 bits de verdad.
4. **README pragmático**: controles, solución, tabla "requisito → dónde está", y cómo retocar/regenerar assets. Facilita la corrección.

## Correcciones / Faltantes

1. ❌ **Copyright de la música — lo más urgente**: sacar los MP3 de Hans Zimmer y Pokémon del repo (no pueden redistribuirse), reemplazar por música libre (CC0: OpenGameArt, FreePD, Kevin MacLeod con atribución) y **documentar origen y licencia de cada sonido**. Como está, el repo público está en falta.
2. ❌ **Video 15–40 s**: grabar y publicar.
3. ❌ **Documento de diseño**: escribir las decisiones (por qué 320×200, por qué FSM, diseño de los 3 puzles y de la progresión robot → cueva → cohete).
4. ⚠️ **Motor**: declarar el motor propio ante el docente o migrar a las clases del motor de clase (la FSM de `Estado` es mapeable casi 1:1 a `Scene`).
5. ⚠️ **`requirements.txt`**: agregarlo (`pygame==2.6.1` — y aclarar que pygame-ce es opcional).
6. ⚠️ **Git**: un solo commit "juego completo" no deja evidencia del proceso ni de la entrega parcial de octubre. Para futuras entregas: commits incrementales.
7. Detalle: `Green Alien Singing Pompeii.mp4` vive en `assets/sonidos/` pero es un video — moverlo o reutilizarlo como el video de cierre.

---

## PUNTAJE: 6 / 12

Justificación: el juego está completo y jugable, con el requisito técnico más difícil de la opción (polígono caminable + FSM) resuelto de verdad y un plan B de arte por código notable; pero incumple en simultáneo los entregables formales: **video ausente**, **documento de diseño ausente**, **motor del curso sin usar ni declarar**, **sin `requirements.txt`**, un solo commit sin historial y, sobre todo, **música con copyright redistribuida sin licencia** en un repo público — exactamente lo que la consigna pide documentar y lo que en un repo real sería removido por DMCA. **Entregando video + doc de diseño + assets libres/licenciados se llega a 9; con el motor del curso, a 10.**

---

## Dos preguntas para la defensa

1. **FSM y coexistencia de estados:** el README declara estados MENU/JUGANDO/INVENTARIO/DIÁLOGO/FINAL, pero en el juego podés abrir la mochila mientras suena el diálogo, y el mundo "se pausa" cuando el robot habla. ¿Es una **pila de estados** o hay un estado activo con capas superpuestas? ¿Qué pasa si el jugador abre la mochila en el mismo frame en que un diálogo abre una página — quién recibe el clic, y cómo evitaste que una acción de inventario dispare la misma casilla del mundo debajo?

2. **Navegación por ray casting (y el click):** `ZonaCaminable` decide si un punto del piso es caminable. ¿Cómo maneja un polígono **cóncavo** — cuando la línea recta del actor al destino cruza una pared, ¿el actor recorta el rumbo, da la vuelta o se clava? ¿Y si el jugador clickea fuera del polígono, a qué punto va el astronauta y por qué elegiste esa política (punto más cercano, ignorar el clic, mensaje)?

**Pregunta de contingencia (assets):** en la defensa conviene que Alan explique cómo resolvería el tema de la música con copyright: qué reemplazo libre elegiría para cada escena, cómo documentaría la licencia de cada archivo y por qué la redistribución de un track de Hans Zimmer en un repo público no es aceptable aunque "no lo use comercialmente".
