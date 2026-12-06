# Corrección — Asedio Medieval ("¡Mata al rey!", estilo Angry Birds)

| | |
|---|---|
| **Materia** | Taller de Videojuegos 2D · 2026 |
| **Integrante** | Diego Clavijo (proyecto individual) |
| **Repo** | https://gitlab.com/ideosv33/juego-fisicas-2d (11 commits, del 2026-10-12 al 2026-11-06) |
| **Fecha de corrección** | 07/11/2026 |

> Catapulta que destruye castillos con física real (Pymunk): daño por impulso, bloques de madera y piedra con resistencia, grietas progresivas, derrumbes, un soldado que rebota las rocas y destruye la catapulta, y un rey que muere si algo cae encima de él.

---

## Verificación práctica realizada

- ✅ **Ejecutado** con sus versiones pinneadas (`pygame 2.6.1`, `pymunk 7.3.1`): corre estable.
- ✅ Código: un solo `src/main.py` de 518 líneas, limpio y comentado (dataclasses `World`, `CastleBlock`).
- ⚠️ **No hay video de la entrega en el repo** (la consigna pide 15–40 s).

---

## Cumplimiento de requisitos comunes de la consigna

| Requisito | Estado | Observación |
|---|---|---|
| Pantalla de inicio con "Comenzar Juego" | ✅ | Menú con «Comenzar juego» y sonido de UI |
| Pantalla de Game Over + volver al menú | ✅ | Cuando la catapulta es destruida por el soldado |
| Pantalla de Victoria + volver al menú | ✅ | Tras derrotar al rey del nivel 2 |
| Uso del motor del curso (herencia) | ❌ | **Un solo archivo procedural** con escenas como strings dentro del bucle (`"menu"/"game"/"game_over"/"victory"`); no usa `Scene`/`GameObject`/`AssetManager` del motor de clase ni tampoco ninguna clase base de entidad |
| Sonido al interactuar con botones/interfaz | ✅ | Disparo, impactos al castillo, música de fondo con mezcla, y barra de volumen que controla efectos y música |
| README con instalación y ejecución paso a paso | ✅ | Venv + pip + comando exacto + controles completos + tabla de puntajes |
| Documento de diseño | ⚠️ | `docs/DISENO_JUEGO.md` extenso y serio (15 secciones), pero **desalineado con la implementación**: promete 5 niveles controlados con mouse y trayectoria punteada; la entrega tiene 2 niveles con teclado (flechas + Espacio) y sin trayectoria estimada |
| Lista de assets y origen/licencia | ⚠️ | `docs/assets.md` declara Kenney (CC0 ✔) y la catapulta de itch.io (**licencia pendiente de confirmar** ⚠), pero las imágenes que el juego usa realmente viven en el folder `assets i.a` (generadas con ChatGPT) y **no están declaradas**; los sonidos de `sonidos ia` tampoco tienen origen declarado |
| Video 15–40 s | ❌ | **No está en el repo** |
| Tecnología Python + Pygame | ✅ | Pygame + Pymunk 7 con física real (impulsos, cuerpos rígidos, derrumbes emergentes) |

## Mínimos técnicos de la opción asignada (puzle de físicas tipo Angry Birds)

| Requisito | Estado |
|---|---|
| Catapulta funcional con potencia ajustable | ✅ Carga con Espacio (0–100 % en 1,5 s), ángulo 15–75°, recarga de 1,5 s |
| Múltiples tipos de bloques con resistencias distintas | ✅ Madera vs. piedra (masa/vida distintas), grietas visibles por daño |
| Proyectil con trayectoria parabólica física | ✅ Pymunk: gravedad, masa, colisiones; daño por impulso del choque |
| Detección de colisiones y efectos de destrucción | ✅ Impulso acumulado (`pending_damage`), destrucción con fragmentos y derrumbes por pérdida de soporte (último commit: efecto de rotura) |

---

## Fortalezas

1. **El núcleo físico está bien hecho**: el daño no es un contacto binario, sino **impulso acumulado** por bloque con umbral mínimo (`MIN_DAMAGE_IMPULSE`), deduplicación de pares en contacto (`damaged_pairs`), grietas visuales por daño y destrucción con sprite de fragmentos. Es la consigna de la Opción 3 bien implementada, no un fake.
2. **Detalles de gameplay con criterio**: carga y recarga temporizadas (evita el spam de disparos), un soldado enemigo que rebota las rocas y destruye la catapulta (condición de reloj del nivel), en el nivel 2 hay que volar primero los postes de madera del techo antes de atacar al rey, y este solo muere si le cae encima un bloque o roca (no por contacto cualquiera).
3. **Documentación concisa y útil**: README de ejecución/controles/puntaje impecable + doc de diseño serio + letra de la tarea versionada en `docs/` de referencia.
4. **requirements.txt pinneado** (cffi, pycparser, pygame, pymunk): instalación reproducible al pie de la letra.
5. Sistema de puntaje honesto y consistente: 10 por daño, +40 por destrucción, 500 por rey, y reiniciar el nivel baja los puntos de ese nivel — todo documentado y consistente con el código.

## Correcciones / Faltantes

1. ❌ **Video 15–40 s ausente** del repo — requisito explícito; grabar y subir (el juego ya corre con Python/Pygame, con OBS alcanza).
2. ❌ **Motor del curso sin usar**: las escenas no heredan de las clases del motor y no hay ninguna clase base de entidad; es un `main.py` procedural de 518 líneas. Migrar a escenas/objetos del motor de clase — o declarar por escrito al docente la decisión de motor propio.
3. ⚠️ **Doc de diseño vs. implementación desalineados** (5 niveles → 2, mouse → teclado, trayectoria estimada inexistente): documentar la versión real del juego o implementar lo declarado; en la defensa esta diferencia va a salir a la luz.
4. ⚠️ **Assets.md incompleto**: declara Kenney CC0, pero el juego usa imágenes y sonidos generados con IA (`assets i.a`, `sonidos ia`) sin declarar origen ni condiciones de uso — la consigna exige la lista completa.
5. ⚠️ **Licencia de la catapulta (itch.io) pendiente** — confirmar con el autor o reemplazar el sprite.
6. ⚠️ Arquitectura: separar por lo menos escenas (`scenes/`), entidades y constantes; un solo archivo de 518 líneas con todo adentro queda al margen de la estructura que pide el curso.

---

## PUNTAJE: 7 / 12

Justificación: el corazón del proyecto (física con Pymunk, daño por impulso, materiales con resistencia, niveles y pantallas obligatorias) está hecho y funciona, con documentación y requisitos de instalación completos — algo que varios entregables no tienen. Baja por: **video ausente**, **motor del curso sin usar ni declarar**, **doc de diseño desalineado con el juego real** y **assets de IA sin declarar**. El recorte de alcance (5 → 2 niveles) es razonable pero quedó sin documentar la versión final. **Entregando el video y completando la lista de assets llega a 9; migrando al motor del curso, a 10.**

---

## Dos preguntas para la defensa

1. **Daño por impulso:** ¿Por qué el daño se acumula en un diccionario `pending_damage` por shape en lugar de aplicarse directamente en el callback de colisión? ¿Qué evita el set `damaged_pairs` y qué pasaría si dos bloques se chocan entre sí al mismo tiempo que llega la roca? ¿Cómo calibraste `MIN_DAMAGE_IMPULSE = 160` para que las sacudidas habituales (el soldado caminando, un bloque apoyándose) no dañen nada, pero el golpe de la roca o de un derrumbe sí?

2. **Diseño de niveles y alcance:** el doc de diseño promete 5 niveles con dificultad progresiva y control por mouse con trayectoria punteada; el entregable tiene 2 niveles y teclado sin trayectoria estimada. ¿Qué se recortó por tiempo y qué por diseño? ¿Cómo verificaste que los 2 niveles son superables (por prueba manual, ¿cuántas partidas?), y cómo hubieras diseñado el nivel 3 para que el jugador tenga que aprovechar los distintos materiales?

**Extra (validación si se discute el código):** poder explicar de memoria cómo se calcula el ángulo y la potencia en `make_rock` y cómo `cannon_pose` mantiene el pivote fijo al rotar el cañón — el estudiante tiene que poder defender cada línea de su núcleo físico.
