# Corrección — Vida Prestada (RPG táctico isométrico postapocalíptico)

| | |
|---|---|
| **Materia** | Taller de Videojuegos 2D · 2026 |
| **Integrante** | Mauricio Aguerrido (proyecto individual) |
| **Repo** | https://github.com/mauricio-uy/tecnoinf-dpv2d → `proyectos/tarea-practica/` (443 commits, 48 PRs, del 14-ago al 12-nov) |
| **Fecha de corrección** | 13/11/2026 |

> RPG isométrico estilo *Wasteland*: Vera, Teo y Nico cruzan 5 zonas (bosque, ruinas, depósito, calle, laboratorio) explorando en tiempo real y pasando a combate por turnos al ser detectados. Cada personaje tiene combate y puzle propio; victoria al descubrir la verdad del Proyecto Continuidad y salir con los tres vivos; derrota si muere cualquiera, con 8 puntos de control. El arte es un pipeline único en el curso: modelos 3D en Blender (bases CC0 de Quaternius) renderizados a sprites de 8 direcciones.

---

## Verificación práctica realizada

- ✅ **Ejecutado** (`python main.py` con `requirements.txt`): corre estable.
- ✅ **Suite propia ejecutada: 823 tests passed en 3:39** — el suite de pruebas más grande de todos los entregables del curso (por lejos). 64 archivos de tests por tema, con docstrings y formateo con ruff.
- ✅ `requirements.txt` + instalación paso a paso + controles completos.
- ⚠️ **Video `video-demo.mp4`: 19:45 (1.185 s, 304 MB)** — es una demo completa, no el clip de la consigna que pide **15–40 s**. Excede ~30× el máximo.

---

## Cumplimiento de requisitos comunes de la consigna

| Requisito | Estado | Observación |
|---|---|---|
| Pantalla de inicio con "Comenzar Juego" | ✅ | Menú con Opciones (resolución y volumen) |
| Pantalla de Game Over + volver al menú | ✅ | Derrota con reintento desde puntos de control |
| Pantalla de Victoria + volver al menú | ✅ | Al leer los informes y salir con los tres vivos |
| **Uso del motor del curso (herencia)** | ✅ | **Sí, y con la integración más seria del curso**: extrae el motor de clase a `recursos/engine`, lo refactoriza y parametriza en un PR dedicado (#20), documenta contratos y corrige bugs del motor (timeline, parallax, cámara, colisiones). Las escenas/objetos del juego heredan de `Scene`, `GameObject`, `ParticleSystem` del motor |
| Sonido al interactuar con botones/interfaz | ✅ | Sonidos de interfaz y de juego sintetizados por código (`tools/sound/make_sounds.py`), volumen configurable |
| README con instalación y ejecución paso a paso | ✅ | Clonar → pip → ejecutar, con nota explícita de que el juego usa el motor que vive dos carpetas más arriba |
| Documento de diseño | ✅ | `docs/diseño.md` compacto y completo: historia con giro final que se anticipa mecánicamente, reglas, tabla de personajes, mapa, y **checklist autodeclarado de requisitos**. Complementado con `docs/desarrollo/arte.md` |
| Lista de assets y origen/licencia | ✅ | `docs/assets.md`: Quaternius (CC0 1.0, con URL), fuente de pygame, arte propio declarado por carpeta (Blender + ImageGen con SHA-256 en `data/environment_tiles.json`), sonidos sintetizados sin muestras de terceros. Completa y honesta |
| Video 15–40 s | ❌ | 19:45 (la consigna pide 15–40 s) |
| Tecnología Python + Pygame | ✅ | Pygame sobre el motor de clase, 13.287 líneas de `src/` |

## Extras del repo (más allá de la tarea)

- **443 commits con conventional commits y 48 PRs** — el historial más profesional del curso: cada mecánica un commit ("Agrega los informes del laboratorio...", "Reemplaza los íconos del inventario por renders de Blender").
- **Pipeline de arte único**: personajes modelados en Blender sobre bases CC0 (ropa, armas y animaciones propias), exportados como sprites de 8 direcciones, con versiones v1–v5 documentadas y aprobadas en commits ("Aprueba el aspecto v5 de Teo").
- **Actividad 10 con redes**: batalla naval con servidor TCP y cliente sobre el motor del curso, ambientada con sprites CC0 de Kenney.
- Diarios/notas de historia repartidas por el mapa, inventario con arrastrar y soltar y descarte, menú de pausa con navegación por teclado, señalización visual de estados de objetos.

---

## Fortalezas

1. **Diseño narrativo-mecánico integrado (lo mejor del proyecto)**: los enemigos evitan las zonas contaminadas y los protagonistas las cruzan sin daño — **el mundo ya está contando la revelación final** (son IA en cuerpos humanos) antes de que el texto la diga. Eso es diseño de juego, no solo guion.
2. **Sistemas tácticos con profundidad real**: exploración A* sin diagonales, detección por visión de 6 casillas que pasa a combate por turnos, PA por acción (mover 1, atacar 3, ítem 2), daño = ataque − defensa con mínimo 1, roles complementarios (Vera hackea, Teo remueve escombros, Nico detecta trampas), IA de enemigos reforzados por sector con grupos que pelean juntos y botín por etapas con mejora garantizada.
3. **Rigor de ingeniería**: 823 tests pasando, refactor de complejidad con PR propio (partir funciones en métodos de un paso), datos validados en JSON, versión de `main.py` única y ruff en src y tests. El checklist del doc de diseño está hecho y verificable.
4. **Proceso de desarrollo ejemplar**: el único entregable del curso con historial de trabajo real visible (branch → PR → merge), todo en español, con las decisiones registradas en el momento correcto ("Registra las decisiones técnicas: motor importado, código en inglés y GitHub").
5. **Honestidad del alcance**: equipo de 1 persona declarado en el doc; el balance y las 19 misiones están jugados y ajustados con reiteración documentada.

## Correcciones / Faltantes

1. ❌ **Video 19:45** → recortar un corte de **15–40 s** para la entrega (el material de 19:45 sobra: 30 s de exploración + 1 combate + la revelación alcanzan). El clip de 19:45 puede convivir como "gameplay completo" además del trailer corto.
2. ⚠️ **Ruta relativa del motor** (`recursos/engine`, dos carpetas más arriba): el juego solo corre si se clona el repo completo — está documentado, pero conviene un `README` que muestre cómo moverlo o un `pyproject`/paquete con dependencia explícita para no romper la ejecución si se comparte solo la carpeta.
3. Detalle: `data/story.json` concentra los textos — bien para corrección, pero conviene revisar el largo de las líneas de diálogo en pantallas chicas (no crítico).

---

## PUNTAJE: 11 / 12

Justificación: el entregable más completo del curso en ingeniería (823 tests, motor del curso integrado, corregido y documentado), con diseño narrativo-mecánico de nivel superior, proceso de desarrollo profesional (PRs, conventional commits) y documentación/assets/licencias completas. La única desviación formal es el **video de 19:45** — que no es la pieza de 15–40 s que pide la consigna (aunque lo demás sea de sobra). **Con el recorte de 15–40 s publicado, este trabajo llega a 12.**

---

## Dos preguntas para la defensa

1. **Diseño narrativo-mecánico:** los enemigos evitan las zonas contaminadas y los protagonistas las cruzan sin daño — la mecánica anticipa la revelación de que son IA. ¿Cuándo se decidió eso (antes o después del combate) y cómo se implementa: es una regla del pathfinding enemigo + una excepción de daño por zona, o un caso especial de estado? ¿Qué problema de consistencia evitaría que un jugador descubriera la revelación con los diálogos solos, sin haber cruzado una zona contaminada?

2. **Pipeline de arte Blender → sprites 8 direcciones:** exportás un `.blend` por entidad con acciones `entidad_estado`. ¿Cómo garantiza ese contrato de nombres que las 8 direcciones de cada pose caigan en la casilla correcta de la hoja de sprites, y qué pasa si una animación nueva no cumple la convención? ¿Por qué renderizás 8 direcciones en vez de 4 + espejo horizontal, y qué diferencia visual/material encontró entre ambas técnicas en Blender?

---
*(Contingencia de corrección: el corte de 15–40 s es lo único entre este trabajo y el 12 — grabar la pieza corta y subir el `video-demo.mp4` completo como extra.)*
