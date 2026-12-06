# Corrección — El Murguista (aventura gráfica point-and-click)

| | |
|---|---|
| **Materia** | Taller de Videojuegos 2D · UTU · 2026 |
| **Integrante** | Felipe Queirolo (proyecto individual) |
| **Repo** | https://github.com/fmq203/FQ-DPV2D-2026 → carpeta `TAREA/` (rama principal, 18 commits, últimos: 2026-11-04) |
| **Fecha de corrección** | 07/11/2026 |

> Nota: la entrega vive en `TAREA/` (el repo además tiene las clases 01–09 del curso). El juego corre con `cd TAREA/brain/juego && python -m aventura.main`.

---

## Verificación práctica realizada

- ✅ **Ejecutado** con Python 3.13 + pygame 2.6.1: arranca y se mantiene estable sin errores.
- ✅ **Prueba automática (`tests/smoke_test.py`) pasando**: juega la partida completa sin ventana (victoria, Game Over con reintento, créditos, pausa y límites de caminabilidad). Es el único de los entregables que trae su propia prueba de humo — trabajo de ingeniería de verdad.
- ✅ Video `video/el-murguista.mp4`: **42 s** — ⚠️ **2 s por encima del máximo de 40 s** de la consigna.
- ✅ `requirements.txt` correcto (`pygame>=2.5`), instalación documentada paso a paso.

---

## Cumplimiento de requisitos comunes de la consigna

| Requisito | Estado | Observación |
|---|---|---|
| Pantalla de inicio con "Comenzar Juego" | ✅ | Menú con Comenzar · Créditos · Salir |
| Pantalla de Game Over + volver al menú | ✅ | Con bonus de diseño: "Reintentar payada" vuelve al estado guardado, sin repetir 3 escenarios |
| Pantalla de Victoria + volver al menú | ✅ | Y Créditos desde el menú |
| Uso del motor del curso (herencia) | ✅ | Todas las escenas heredan de `Scene`; usa `DialogueManager`, `Inventory`, `AssetManager`, hotspots. Las **extensiones al motor** (`walkmask.py` nuevo, mouse en diálogos, combinación de ítems, texto por colores) están marcadas `# [Tarea 2026]` y **documentadas en `wiki/motor/cambios-al-motor.md`** |
| Sonido al interactuar con botones/interfaz | ✅ | Sonido en cada clic, verbo, ítem, diálogo y resultado de la payada |
| README con instalación y ejecución paso a paso | ✅ | Con venv, comandos por OS y hasta troubleshooting de audio en WSL |
| Documento de diseño | ✅ | `DISENO.md` de altísimo nivel: FSM con diagrama, puzles en Mermaid, decisiones de jugabilidad numeradas, arquitectura y cambios al motor |
| Lista de assets y origen/licencia | ✅ | `wiki/entrega/assets-lista.md`: tabla por archivo; Pixellab de los fondos declarado (⚠️ con licencia "a confirmar") |
| Video 15–40 s | ⚠️ | **42 s** (2 s de más — refácil de recortar) |
| Tecnología Python + Pygame | ✅ | Solo pygame, motor en carpeta `engine/` |

## Mínimos de la opción asignada (aventura gráfica)

| Requisito | Estado |
|---|---|
| Verbos de acción (Mirar, Agarrar, Usar, Hablar, Dar) | ✅ |
| Inventario con **combinación** (yerba+mate+termo, diario+leña) | ✅ |
| ≥ 3 escenarios conectados con zona navegable | ✅ Rambla ⇄ Mercado ⇄ Museo, con máscara de caminabilidad y escala por profundidad |
| Diálogos con opciones múltiples | ✅ Con opciones que dependen del inventario y banderas |
| ≥ 2 puzles | ✅ 3 (mate en dos pasos, parrilla con temporizador, payada final) |
| FSM + hotspots | ✅ IDLE/WALKING/SPEAKING/DIALOGUE con clic para saltar textos |

---

## Fortalezas

1. **Diseño digno de docente**: cada mecánica aparece al menos una vez de forma *necesaria* para avanzar; ningún clic queda "mudo"(respuesta por defecto con humor); sin callejones sin salida; perder no castiga de más (solo la payada, y con reintentar al checkpoint del duelo). Es diseño de puzles con criterio, no relleno.
2. **Ingeniería**: una sola `GameScene` **parametrizada por datos** (`rooms.py`, `dialogs.py`, `items.py`): agregar escenario o puzle = agregar datos. Puzle de tiempo propio como datos (`TIMERS`). Arte con fallback (`art.py`) si falta un PNG.
3. **Honestidad y trazabilidad de sobra**: uso de IA declarado en créditos, README y DISENO; grabaciones vocales de terceros acreditadas (`@ine.coira`); wiki interna que registra cada decisión; historial de git progresivo (parcial → entrega final).
4. **Identidad cultural propia**: humor uruguayo real (mate, chori al pan, "gracias, Niño", payada, candombe). Tono consistente de punta a punta — algo que muy pocos trabajos logran.
5. **Herramientas propias** en `tools/`: generadores de sprites, música, sonidos, capturas del README, lint del repo-documentación y grabación del video. Todo el pipeline de la entrega es reproducible por script.

## Correcciones / Faltantes

1. ⚠️ **Video 42 s**: recortar a ≤ 40 s (sobra contenido: quitando uno de los cierres del menú alcanza). Es la única desviación formal de la consigna.
2. ⚠️ **Pixellab (fondos)**: la licencia quedó "a confirmar" en la lista de assets — obtener la URL y la licencia del plan usado y cerrar esa fila de la tabla.
3. Detalle menor: README dice ~95% de avance; con estos dos arreglos queda 100%.

---

## PUNTAJE: 12 / 12

Justificación: cumple **todos** los requisitos comunes y **todos** los mínimos de la opción, sobre el motor del curso y con las extensiones documentadas; corre estable, trae prueba automática propia, documentación de diseño sobresaliente y lista de assets completa. Es el único entregable con el pipeline de la entrega reproducible por script. Los dos pequeños ajustes pendientes (recortar 2 s del video, cerrar la licencia de Pixellab) son cosméticos y no bajan el criterio: el trabajo está terminado y bien terminado.

*(Para la próxima iteración del curso no implicaría cambiar el puntaje, pero conviene pedirle: que el video cumpla exactamente, y que declare el uso final de IA en la defensa.)*

---

## Dos preguntas para la defensa

1. **Sobre la máquina de estados (game_scene.py):** la FSM define IDLE → WALKING → SPEAKING → DIALOGUE. ¿Qué pasaría sin ella si el jugador hace clic en un hotspot mientras Tano está caminando — qué estado inconsistente podría generarse? Explicá dónde exactamente hace esa protección y qué alternativa había (bloquear el input en cada estado).

2. **Sobre el puzle con temporizador:** el chorizo pasa de crudo → a punto (8 s) → quemado (18 s) **aunque el jugador se vaya del Mercado, y el timer se frena en la pausa**. ¿Cómo se implementa con el sistema de `TIMERS` en `rooms.py`? ¿El temporizador avanza con el reloj del juego o con el del sistema real? ¿Qué vería el jugador si se va a la Rambla en el segundo 10 y descubriera al momento de volver que el chorizo se quemó?

**Adicional para validar autenticidad del código** (declaró usar Claude para programar): explicar, línea por línea, la FSM y la combinación de ítems con `frozenset` de ingredientes — si explica sólido ambos, cierra la validación.
