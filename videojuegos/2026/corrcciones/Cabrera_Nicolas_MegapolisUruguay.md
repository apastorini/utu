# Corrección — Rugido de Megapolis (city builder "Megapolis Uruguay")

| | |
|---|---|
| **Materia** | Taller de Videojuegos 2D · 2026 |
| **Integrante** | Nicolás Cabrera (proyecto individual) |
| **Repo** | https://github.com/NicolasCB-7472/MegapolisUruguay (31 commits, del 2026-09-27 al 2026-11-06) |
| **Fecha de corrección** | 07/11/2026 |

> City builder 2D con lobby navegable (zoom/enfoque por edificio), ciudad con cuadrícula, construcciones con progreso, ciclo día/noche, economía, rutas comerciales en mapa mundi, árbol de tecnologías, chat integrado de YouTube Live, perfil y partidas guardadas localmente.

---

## Verificación práctica realizada

- ✅ **Ejecutado** tras instalar `requirements.txt` (pygame, opencv-python, numpy, matplotlib, pandas): corre estable.
- ✅ **Suite de tests propia ejecutada: `python -m pytest -q` → 248 passed en 50 s** (headless con drivers dummy de SDL). El entregable con la ingeniería de prueba más grande de todos los revisados.
- ✅ `requirements.txt` + `requirements-dev.txt` para tests + README con instalación por OS.
- ⚠️ **Video `assets/trailer/GameTrailer_Megapolis.mp4`: 1:05 (65 s)** — la consigna pide **15–40 s**; se pasa por 25 s.

---

## Cumplimiento de requisitos comunes de la consigna

| Requisito | Estado | Observación |
|---|---|---|
| Pantalla de inicio con "Comenzar Juego" | ✅ | Intro con videos + lobby con menú principal y navegación con cámara |
| Pantalla de Game Over + volver al menú | ⚠️ | **Pantalla de Derrota implementada** (`defeat.py`, con "Reintentar"/"Ir a la ciudad" y música propia, probable con F8), pero **el juego no tiene condición de derrota real**: "El tutorial no tiene una condición de derrota definida" (lo dice `GAME_DESIGN.md`) || Pantalla de Victoria + volver al menú | ✅ | Al completar las 7 misiones (5 tiendotas, 2 granjotas, 1 pozote, 1 mercado, 1 cabaña, 2 puertos, 1 mina); probable con F9 |
| Uso del motor del curso (herencia) | ⚠️ | **Motor propio estructurado en espejo del curso** (no es el `engine/` de clase): `Scene` como Protocol, `SceneManager`, `AssetManager`, `AudioManager`, `GameObject` base propio (con `TrackingMatrix` de casillas), cámara, partículas, guardado. Arquitectura impecable, pero no es el motor del curso |
| Sonido al interactuar con botones/interfaz | ✅ | Sistema de audio por escena (`scene_sounds.py`, volumen por escena, playlists día/noche, efectos por edificio); grabaciones originales conservadas en el repo |
| README con instalación y ejecución paso a paso | ✅ | Venv con activación en PowerShell y bash, formas de correr (incluso por escena), controles detallados, cómo correr los tests |
| Documento de diseño | ⚠️ | `GAME_DESIGN.md` bueno pero **corto**: tabla de edificios, economía y misiones; faltan las **decisiones de jugabilidad** (por qué no hay derrota, por qué la cámara con enfoque, el ciclo día/noche, etc.) que la consigna pide |
| Lista de assets y origen/licencia | ⚠️ | Los sonidos con origen declarado (grabaciones propias .m4a); **falta la lista completa por asset** (fondos, música, imágenes) y sus licencias |
| Video 15–40 s | ❌ | 65 s (máximo 40) |
| Tecnología Python + Pygame | ✅ | Pygame + opencv (videos de intro) + matplotlib/pandas para gráficas |

---

## Fortalezas

1. **Ingeniería de prueba de nivel profesional: 248 tests headless pasando** — nadie más de los entregables se acerca. Además `TREE.md` documenta la estructura completa del repo y `FUTURE.md` la hoja de ruta.
2. **Alcance extremo de mecánicas**: economía con recursos/riqueza/población y gráficas en vivo, construcciones que reservan casilla y avanzan por puntos, rutas comerciales que siguen avanzando aunque el mapa esté cerrado (con liquidación cancelada si faltan recursos), tecnologías investigables en paralelo con reemplazo por familia, ciclo día/noche que ralentiza las obras de noche, persistencia con perfil y slots de guardado.
3. **Función fuera de curso: integración real de YouTube Live** — leer el chat de un directo dentro del juego, con `YOUTUBE.md` que documenta la API completa (ID del chat, cuotas, OAuth, riesgo de clave embebida). Es material de CV.
4. **Motor propio espejo del curso**: capa a capa (asset manager, audio, cámara, SceneManager, GameObject con matriz de seguimiento). Idioma tecnológico limpio y coherente para un city builder.
5. **Historial de git impecable**: 31 commits descriptivos, una mecánica por commit, desde el 27/sep hasta la entrega final el 6-nov.

## Correcciones / Faltantes

1. ❌ **Video excede el máximo (65 s)**: recortar a ≤ 40 s.
2. ⚠️ **No hay condición de derrota real**: la pantalla existe y funciona (F8), pero ninguna jugabilidad puede llevar allí al jugador. La consigna la pide "cuando el jugador pierda". Sugerencia: riqueza negativa sostenida o incumplir el costo de una ruta → derrota. (Que el doc lo declare honesto — pero es un requisito pendiente.)
3. ⚠️ **Motor**: es propio, inspirado en el de clase. Declarar al docente la sustitución — o migrar las escenas para heredar del motor de clase si es requisito duro.
4. ⚠️ **`GAME_DESIGN.md` incompleto**: agregar el capítulo de decisiones: por qué no habrá derrota, cómo se balancea la economía, rol de la música en el ciclo, tutorial, etc.
5. ⚠️ **Lista de assets completa con licencias** (fondos, música, imágenes del lobby — solo los sonidos tienen origen hoy).
6. Detalle: post-victoria el sandbox sigue — dar cierre formal (estrellas/fin del mensaje) para que la victoria se sienta un fin.

---

## PUNTAJE: 9 / 12

Justificación: nivel de ingeniería sobresaliente (arquitectura, 248 tests, alcance, proceso documentado, integración real de una API externa), y la mayoría de los entregables están (README completo, requirements, doc de diseño básico). Baja puntos: el **video fuera de rango (65 s)**, la **derrota sin condición jugable**, el **motor propio en vez del del curso sin declaración formal**, y la **lista de assets incompleta**. **Entregando video ≤ 40 s + condición de derrota real, el trabajo llega a 11.**

---

## Dos preguntas para la defensa

1. **`TrackingMatrix` y objetos (arquitectura del city builder):** todas las entidades del city field viven en una matriz de celdas (`GameObject` con `row`/`col` + `object_id`). ¿Qué pasa si dos procesos — el loader del nivel, una construcción y una demolición — modifican la matriz en el mismo frame? ¿Quién garantiza la integridad y cómo se restaura exactamente al cargar una partida guardada (construcciones a medio hacer con tiempo restante, tecnología en desarrollo — ¿qué guarda exactamente el `SaveStore`?

2. **Economía sin derrota:** la pantalla de derrota existe, pero la economía regala 1.000 de cada recurso y paga 1.000 al comenzar cada día — es muy difícil que la ciudad quede "en rojo". Explicá cómo harías que una ruta incumplida genere tensión real sin ser injusta, qué parámetros de la economía tocarías primero, y si el sandbox sin derrota es una decisión consciente — ¿para qué sirve, entonces, el botón "Reintentar" que ya está en la pantalla de derrota?
