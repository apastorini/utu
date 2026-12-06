# Corrección — Chaotic Legacy

| | |
|---|---|
| **Materia** | Taller de Videojuegos 2D · UTU · 2026 |
| **Integrantes** | Joaquín Ortiz · Facundo Cabrera |
| **Repo** | https://github.com/joaquinortiz337/Taller_Videojuegos (rama `main`, 4 commits, último: 2026-11-06) |
| **Fecha de corrección** | 07/11/2026 |

---

## Verificación práctica realizada

- ✅ **Clonado y ejecutado**: el juego arranca y se mantiene estable sin errores (probado con Python 3.13 + pygame 2.6.1 + pymunk 7.3.0, las versiones sin `requirements.txt`).
- ✅ Instalación probada siguiendo los pasos del documento: funciona.
- ✅ Revisión de commits: 3 de Joaquín Ortiz, 1 de Facundo Cabrera (documento de diseño).

---

## Cumplimiento de requisitos comunes de la consigna

| Requisito | Estado | Observación |
|---|---|---|
| Pantalla de inicio con "Comenzar Juego" | ✅ | Menú con opciones, controles, créditos y fondo animado |
| Pantalla de Game Over + volver al menú | ✅ | Con Reintentar, Volver a niveles, Menú principal |
| Pantalla de Victoria + volver al menú | ✅ | Con estrellas obtenidas |
| Uso del motor del curso (herencia) | ✅ | `FisicasGame(Game)`, `GameScene(Scene)`, `ObjetoFisico(GameObject)`, `SoundButton(Button)` — uso correcto y sistemático |
| Sonido al interactuar con botones/interfaz | ✅ | `SoundButton` con `click.wav` en todos los menús |
| README con instalación y ejecución paso a paso | ⚠️ | La documentación está completa pero en `DOCUMENTO_DE_DISENO.md`; **falta `README.md` en la raíz del repo** |
| Documento de diseño (decisiones, mecánicas, assets y origen) | ✅ | Excelente: 11 secciones, tabla completa de assets con licencias (incluye OFL de la fuente) |
| Video de 15–40 s mostrando el juego | ❌ | **No está en el repositorio** (si se entregó por otra vía, avisar) |
| Tecnología Python + Pygame | ✅ | Pygame + Pymunk 7 para física |

---

## Fortalezas destacadas

1. **Cumplimiento amplio de los mínimos técnicos.** Física real en Pymunk (la "mano" con aceleración limitada por masa y gravedad siempre activa), daño calculado por física real (`(Δv − 450) × 0.08`), bloques de madera/piedra/metal con distinta resistencia, trayectorias por simulación. Va mucho más allá de un Angry Birds básico.
2. **14 tipos de enemigos** con roles distintos que fuerzan a cambiar de táctica (acorazado inmune a la mano, divisor, chamán curador, volador que planea si lo soltás flojo, jefe con pisotón). Diseño serio, no relleno.
3. **Progresión completa**: 4 niveles, 3 dificultades, sistema de estrellas → mejoras con presupuesto intencional (20 estrellas máximo para 25 puntos de mejoras: obliga a especializarse), guardado en `progreso.json`.
4. **Audio generado por propio código** (`tools/generar_sonidos.py` y `generar_musica.py` con numpy): 33 efectos + 3 capas de música adaptativa sincronizadas al nivel de peligro. Además naración con la voz propia de Joaquín — cero problemas de licencias de assets.
5. **Feedback de calidad de juego profesional**: temblor de pantalla, congelado de frames en golpes fuertes, tiempo lento al ganar, minimapa, flechas para enemigos fuera de pantalla, alarma de peligro.
6. **Código bien organizado**: balance centralizado en `juego/config.py`, niveles como datos en `niveles.py`, comentarios claros en español. ~5.000 líneas de juego + ~1.500 de motor.
7. **Proceso de edición visible en git**: Entrega Parcial → Juego completo → Documento → Toques finales. honesto y con historial real.
8. **Honestidad técnica**: la sección "Estado y limitaciones conocidas" reconoce lo que falta (5 frases de voz, sprites dibujados por código, paso fijo de 1/60 s). Muy bien pensado.

## Correcciones / faltantes

1. ❌ **Falta el video de 15–40 s** en el repositorio (requisito explícito de la consigna).
2. ⚠️ **Falta `README.md`** en la raíz: la consigna pide esa documentación en el readme del repositorio. Copy de la sección "Cómo ejecutarlo" del documento alcanza.
3. ⚠️ `DEBUG = True` en `juego/config.py`: la consigna dice que para la entrega esté en `False`.
4. ⚠️ Los commits de código son casi todos de un solo integrante; el trabajo en equipo no queda reflejado en el historial (usar commits separados o mencionar la división de roles en el README).
5. Detalle menor: 5 frases del narrador sin voz (declarado en el documento).

---

## PUNTAJE: 11 / 12

Justificación: proyecto de nivel muy superior al mínimo exigido, jugable, estable, con arte sonoro propio y decisiones de diseño documentadas y defendibles. **Con el video y el README incluidos, este trabajo llega a 12.**

---

## Dos preguntas para la defensa del grupo

1. **Sobre la física:** El daño por impacto se calcula como `(Δv − 450) × 0.08`, donde `Δv` es el impulso del choque dividido la masa. ¿Por qué eligieron Δv en lugar de la energía cinética del impacto? ¿Qué pasa con un enemigo *acorazado*, cuya `Δv` es baja por su masa alta? ¿Cómo decidieron los umbrales (450 px/s) para que ni los chicos frágiles ni los pesados  los explotaran con un solo golpe?

2. **Sobre diseño y progresión:** El máximo de estrellas posibles es 20, pero mejorar todo cuesta 25: la decisión está diseñada a propósito para que no se pueda tener todo. ¿Cómo hicieron el balance? ¿Qué efecto buscan en el jugador, y qué pasaría si el costo total bajara a 19?
