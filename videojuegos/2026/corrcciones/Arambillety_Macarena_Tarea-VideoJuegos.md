# Corrección — Make a Bridge (constructor de puentes con físicas 2D)

| | |
|---|---|
| **Materia** | Taller de Videojuegos 2D · 2026 |
| **Integrante** | Macarena Arambillety (proyecto individual) |
| **Repo** | https://github.com/xxmakaxx/Tarea-VideoJuegos (6 commits, del 22-oct al 5-nov) |
| **Fecha de corrección** | 13/11/2026 |

> Constructor de puentes inspirado en Poly Bridge: vigas rígidas unidas por articulaciones (Pymunk), 5 materiales con precio/resistencia/peso distintos, gato que camina hasta la bandera, presupuesto por nivel, 3 niveles y 5 intentos. Opción 3 (físicas) con una vuelta original respecto al clásico lanzamiento de Angry Birds: el desafío es el equilibrio y la distribución de cargas.

---

## Verificación práctica realizada

- ✅ **Ejecutado** (`python -m MakeABridge.main` con `requirements.txt`): corre estable.
- ✅ Documentación completa: `README.md` + `DISENO.md` + `ASSETS.md` + `requirements.txt` + fuente con su archivo de licencia OFL.
- ⚠️ **Video `VideoMuestra/video_jugabilidad.mkv`: 1:44 (104 s)** — la consigna pide **15–40 s**. Excede por más de 2× el máximo.
- ⚠️ Detalle de dependencias: `requirements.txt` pide `pymunk>=6.6,<7` pero el juego también corre con pymunk 7.3 — rever el pin para que refleje el entorno probado.

---

## Cumplimiento de requisitos comunes de la consigna

| Requisito | Estado | Observación |
|---|---|---|
| Pantalla de inicio con "Comenzar Juego" | ✅ | Menú → Instrucciones → Juego (con explicación previa, buen detalle) |
| Pantalla de Game Over + volver al menú | ✅ | `GameOverScene(FinScene)` con música propia |
| Pantalla de Victoria + volver al menú | ✅ | `VictoryScene(FinScene)` |
| **Uso del motor del curso (herencia)** | ✅ | **Herencia real y completa**: `FisicasGame(Game)`, `GameScene(Scene)`, `Caminante(PhysicsObject)`, `Suelo/Plataforma/Nodo/Viga(GameObject)`, `SoundButton(Button)`. Todos los módulos del juego usan el motor de clase |
| Sonido al interactuar con botones/interfaz | ✅ | `SoundButton` con `click.wav`; sonidos por acción (colocar, romper, éxito) y música de menú/Game Over |
| README con instalación y ejecución paso a paso | ✅ | Venv opcional, pip, comando exacto (`python -m MakeABridge.main`), resumen de cómo se juega |
| Documento de diseño | ✅ | `DISENO.md` muy completo: bucle en 3 fases, mecánicas con números, tabla de materiales, física (PivotJoint, SlideJoint, subpasos, solver), decisiones de jugabilidad justificadas |
| Lista de assets y origen/licencia | ✅ | `ASSETS.md` con URL de origen de cada sonido (freesound/pixabay), fuente Press Start 2P con OFL incluida, y gráficos procedurales declarados |
| Video 15–40 s | ❌ | 104 s (máximo 40) |
| Tecnología Python + Pygame | ✅ | Pygame + Pymunk |

---

## Fortalezas

1. **Física de puente bien hecha, no decorativa**: cada viga es un cuerpo con masa por longitud, unidos con `PivotJoint`; el **cable usa `SlideJoint` que solo resiste tracción** (como un cable real, puede tensarse pero no empujar); rotura por impulso sostenido 8 subpasos (no por pico instantáneo); 4 subpasos por frame y 40 iteraciones del solver para estabilidad. Es la mecánica central de Poly Bridge implementada con criterio de ingeniería.
2. **Decisiones de diseño que enseñan jugando**: feedback de esfuerzo (verde→rojo por viga) muestra dónde falla sin explicar física; camino separado de estructura obliga a pensar en dos capas; la validación de **camino continuo no gasta intento** (castigar solo los errores que importan, no los de apuro); `Z` deshace y clic derecho borra.
3. **Contenido completo y progresión real**: 3 niveles con tres vías de dificultad (más luz, gato más pesado, terreno con pilares y desnivel) y presupuesto que crece poco — fuerza elegir materiales con criterio (triangular).
4. **Documentación concisa y completa**: el DISENO.md justifica cada decisión con su motivo; el ASSETS.md trae URL exacta de cada sonido y la licencia de la fuente; todo lo gráfico es procedural (declarado).
5. **Detalle de calidad de vida**: instrucciones previas al juego, límite de largo por material, validación de duplicados y de que la viga no atraviese el terreno.

## Correcciones / Faltantes

1. ❌ **Video 104 s** → recortar a ≤ 40 s (el bucle construcción→prueba→resultado se muestra bien en 30 s; sobra la parte del menú).
2. ⚠️ **`requirements.txt`**: actualizar el pin de pymunk al entorno probado (el código corre con 7.3, pero el `>=6.6,<7` puede fallar en una máquina que respete el pin). Probar y fijar una versión exacta.
3. ⚠️ **Historial de git**: 6 commits con la entrega parcial y la final — suficiente, pero casi todo el desarrollo quedó en dos commits grandes ("Tarea VJ - Make a Bridge" y "toques finales"). Para futuras entregas: commits incrementales por mecánica (como hicieron Ortiz/Cabrera), que además documentan el trabajo en equipo si lo hubiera.
4. Detalle menor: el gato "queda trabado 2 s" como condición de fallo está en el doc pero conviene mencionarlo en el README de controles.

---

## PUNTAJE: 10 / 12

Justificación: cumplimiento alto de todo lo formal (motor heredado de verdad, DISENO/ASSETS/README completos, sonido, pantallas) y una mecánica central de física bien implementada y original dentro de la Opción 3. Bajan puntos: el **video fuera de rango (104 s)** — el único requisito duro incumplido — y el pin de dependencias sin revisar. **Con el video recortado a ≤ 40 s y el `requirements.txt` ajustado, llega a 11.**

---

## Dos preguntas para la defensa

1. **Estabilidad y rotura (el corazón físico):** elegiste 4 subpasos por frame y 40 iteraciones del solver. ¿Qué inestabilidad aparecía con menos subpasos o iteraciones (¿vibración, vigas que atraviesan el terreno, explosión numérica?) y cómo la diagnosticaste? Y la regla de rotura exige superar la resistencia **8 subpasos seguidos** en vez de un pico instantáneo — ¿qué bug evita esa ventana (¿romper una viga con el temblor del arranque del gato?) y cómo interactúa con el suavizado del color de esfuerzo?

2. **El cable con `SlideJoint`:** el cable solo resiste tracción — se tensa pero no empuja. ¿Cómo lo modelaste con Pymunk (cuáles límites del joint, min/max) y qué difiere en el comportamiento al colgar de una viga rígida? ¿Por qué en el nivel 3 (pilar angosto + desnivel) el cable con triangulación colgante cambia las estrategias de solución viables, y qué solución de puente hubieras cerrado por diseño si el cable también empujara?

**Contingencia de corrección:** si el video no se recorta a tiempo, la única desviación formal del trabajo queda sentada en el acta — el resto está completo.
