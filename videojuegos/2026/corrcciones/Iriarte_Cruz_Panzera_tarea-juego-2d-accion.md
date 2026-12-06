# Corrección — Wintervania (plataformas y acción estilo Prince of Persia)

| | |
|---|---|
| **Materia** | Taller de Videojuegos 2D · 2026 |
| **Integrantes** | Daniel Panzera · Bruno Cruz · Gastón Iriarte |
| **Repo** | https://github.com/Daniel-Panzera/tarea-juego-2d-accion (≈250 commits del 16-oct al 13-nov, con PRs y merges entre los tres) |
| **Fecha de corrección** | 13/11/2026 |

> Plataformas/acción estilo *Prince of Persia* con pygame-ce: una heroína con espada cruza bosque nevado (con tutorial), puertas del castillo, mazmorra y la cima del castillo — corre, salta, se cuelga de salientes, trepa, se desliza bajo techos, esquiva con dash y pelea contra 10+ tipos de enemigos y 3 jefes, con bendiciones (doble salto, escudo de hielo/parry), dificultad seleccionable, controles reasignables, mando de Xbox, logros, bestiario, coleccionables con notas de historia y **dos finales**.

---

## Verificación práctica realizada

- ✅ **Ejecutado** con **pygame-ce 2.5.8** (venv aparte; el README advierte correctamente que pygame clásico y pygame-ce se pisan): corre estable.
- ✅ **23.550 líneas** de código (engine + entities + scenes), 28 entidades, 25 escenas, 17 niveles JSON + 13 salas de prueba, y **39 scripts en `tools/`** que generan sonidos, sprites e íconos.
- ✅ `requirements.txt` (`pygame-ce==2.5.8`), instalación con la advertencia correcta de desinstalar pygame clásico.
- ⚠️ **Video `Wintervania.mp4`: 1:06 (66 s)** — la consigna pide **15–40 s**; se pasa por 26 s.

---

## Cumplimiento de requisitos comunes de la consigna

| Requisito | Estado | Observación |
|---|---|---|
| Pantalla de inicio con "Comenzar Juego" | ✅ | Menú con título pixel art propio, dificultad (Normal/Fácil), controles reasignables y ajustes |
| Pantalla de Game Over + volver al menú | ✅ | Muerte con fundido a negro + pantalla de estadísticas |
| Pantalla de Victoria + volver al menú | ✅ | Victoria con despedida del jefe, créditos que suben, y **final verdadero alternativo** |
| Uso del motor del curso (herencia) | ⚠️ | **Motor propio** ("Esqueleto inicial: motor propio" en el primer commit): `engine/` de 15 módulos (FSM `StateMachine/State`, `Scene`, cámara, física, animación, `input_map` reasignable, gamepad, logros). Muy bien hecho, pero no es el motor de clase ni hay declaración del desvío |
| Sonido al interactuar con botones/interfaz | ✅ | Efectos por acción con volumen por personaje, pasos según el material pisado, música por nivel con transiciones, volumen separado música/efectos |
| README con instalación y ejecución paso a paso | ✅ | Completo, con salas de prueba directas (`python main.py test_boss`) y la advertencia pygame/pygame-ce |
| Documento de diseño | ✅ | `docs/diseno.md` excelente: cada mecánica con sus números (coyote time 0,1 s, salto ~106 px, hitbox agachado 62→40 px) y su **motivo de diseño**; más `estructura.md`, `notas-coleccionables.md` y `assets.md` |
| Lista de assets y origen/licencia | ✅ | **La mejor del curso**: tabla por pack con licencia exacta (CC0, BY-SA, licencias con restricciones de redistribución), tabla por archivo con cambios, IA declarada con razonamiento (esqueleto grande con Gemini), y hasta **assets retirados por problemas de licencia documentados** |
| Video 15–40 s | ⚠️ | 66 s (máximo 40) |
| Tecnología Python + Pygame | ✅ | Pygame-ce (variante comunitaria más rápida — decisión técnica defendible y documentada en el README) |

## Trabajo en equipo

- ✅ **Los tres integrantes con commits propios y PRs**: Daniel (jefes, física, VFX, documentación), Bruno (niveles, tilesets, sonidos, tormenta), Gastón (efectos de sonido, ajustes de mapa, respawn). 25 merges de PR. Es el grupo más grande y el reparto se ve en el git.

---

## Fortalezas

1. **Game feel de nivel profesional, razonado por escrito**: coyote time de 0,1 s (con el motivo: el salto se perdía al pasar un borde o por redondeo al aterrizar), salto de ~106 px elegido para que 3 tiles se salten y 5 exijan colgarse — como Prince of Persia; el dash del piso se volvió deslizamiento con hitbox de agachado para pasar los túneles; si al terminar el slide sigue bajo un techo, sigue deslizándose solo.
2. **Controles reasignables de verdad** (`engine/input_map.py`): hasta 3 teclas o botones por acción, guardados entre partidas, detección de teclas repetidas con confirmación, y soporte de mando de Xbox con pestaña propia y textos según el último dispositivo. Nadie más del curso llega a esto.
3. **Contenido y estructura de metroidvania**: bendiciones que se ganan (doble salto + escudo de hielo con parry de ventana ajustada de 0,12→0,2 s por balance), jefes con fases y patrones (proyectiles dobles, rayos que dejan el piso electrificado, onda expansiva con la estética del escudo), final verdadero con mazmorra extra, coleccionables con historia, bestiario con caídas, logros y perfiles.
4. **Pipeline de assets artesanal**: 39 scripts en `tools/` generan sonidos y sprites; los recortes de tilesets tienen su script de coordenadas (`extract_tiles.py`); la musicoterapia está medida (`measure_music.py`, `measure_sfx.py`) con comparativas de volumen antes/después en el doc. La seriedad con el audio es única en el curso.
5. **Proceso editorial impecable**: commits descriptivos en español que cuentan la decisión ("Parry: ventana de 0,2 s a 0,12 s, para que sea una jugada de riesgo"), assets retirados por licencia documentados en el ASSETS.md, correcciones de bugs en el historial ("Al volver de la pausa, lo que sigue apretado no cuenta").

## Correcciones / Faltantes

1. ⚠️ **Video 66 s** → recortar a ≤ 40 s (el material sobra: tutorial + 1 combate de jefe + la victoria alcanzan).
2. ⚠️ **Motor propio sin declarar**: las escenas y entidades no heredan del motor de clase. Es el mejor motor propio del curso (FSM, reasignación de teclas, mando), pero formalmente es un desvío de la consigna — declararlo ante el docente por escrito, o migrar las escenas base.
3. Detalles menores de ASSETS.md ya marcados por ellos mismos: licencia del pack de LuizMelo "pendiente de revisar" y autor del pack "2D SL Knight" sin identificar — cerrar esos dos ítems.
4. Detalle: el repo incluye un `LICENSE` raíz — verificar que la licencia elegida del proyecto sea compatible con los packs que **no permiten redistribuir** (Clembod, Raou, Frostwindz están incluidos "solo para que el juego corra": aclarar en el LICENSE/README que el repo no autoriza redistribuir esos archivos sueltos, que ya lo dice el assets.md).

---

## PUNTAJE: 11 / 12

Justificación: el entregable más ambicioso y mejor documentado del curso (game feel razonado por escrito, controles reasignables con mando, assets con licencia por archivo, pipeline de herramientas), con los tres integrantes con participación verificable y el juego completo con dos finales. Bajan puntos dos cosas: el **video de 66 s** (fuera del rango de la consigna) y el **motor propio** en lugar del del curso sin declaración formal. **Con el video recortado a ≤ 40 s, llega a 12; con la declaración de motor resuelta, cierra perfecto.**

---

## Dos preguntas para la defensa

1. **Game feel — colgarse de salientes y coyote time:** el salto tiene `COYOTE_TIME` de 0,1 s y el ledge grab alcanza salientes a 16 px cuando se cae cerca de una pared. ¿Cómo interactúan las dos reglas cuando el jugador cae pegado a un saliente — qué decide si cuelga o se clava en la pared, y por qué la ventana de "no volver a colgarse" después de soltarse es de 0,3 s? ¿Qué bug de UX evita esa ventana (¿re-engancharse al mismo saliente en el mismo cuadro de caída)?

2. **Controles reasignables y buffering de input:** al volver de la pausa, "lo que sigue apretado no cuenta: el clic en Continuar ya no es un espadazo". ¿En qué nivel del sistema (`input_map`, `Game`, `GameplayScene`) se corta ese buffer y por qué la solución ingenua (iterar `key.get_pressed()` en el frame siguiente) falla en pygame-ce? Y ¿cómo se asegura que las teclas reasignadas persistidas (`KEYBINDINGS_FILE`) no dejen ninguna acción sin tecla — qué hace el juego al cargar un binding inválido?
