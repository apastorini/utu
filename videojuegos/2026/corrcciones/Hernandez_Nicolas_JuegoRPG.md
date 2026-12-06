# Corrección — JuegoRPG (táctico por turnos estilo XCOM)

| | |
|---|---|
| **Materia** | Taller de Videojuegos 2D · UTU · 2026 |
| **Integrante** | Nicolás Hernández (proyecto individual) |
| **Repo** | https://github.com/HMNico/JuegoRPG (rama `main`, 12 commits, últimos: 2026-11-06) |
| **Fecha de corrección** | 07/11/2026 |

---

## Verificación práctica realizada

- ✅ **Clonado y ejecutado** con Python 3.13 + pygame 2.6.1: arranca y se mantiene estable, sin errores.
- ✅ Video `demo_juego_rpg.mp4`: **39 s**, dentro del rango pedido (15–40 s).
- ⚠️ Instalación: solo requiere pygame, pero **no hay `requirements.txt`** ni instrucciones en el README, por lo que la instalación hay que deducirla.

---

## Cumplimiento de requisitos comunes de la consigna

| Requisito | Estado | Observación |
|---|---|---|
| Pantalla de inicio con "Comenzar Juego" | ✅ | `MenuPrincipal` con opciones y controles |
| Pantalla de Game Over + volver al menú | ✅ | `FinDePartida` (derrota) con resumen de la partida |
| Pantalla de Victoria + volver al menú | ✅ | Con acumulación de estadísticas entre niveles |
| **Uso del motor del curso (herencia)** | ❌ | **No usa el engine de clase**. Tiene clases propias con interfaz parecida (`src/escenas/escena.py`, `src/juego.py`), pero no heredan de las clases del motor. Requisito explícito de la consigna |
| Sonido al interactuar con botones | ✅ | `Boton` reproducen `boton.wav` al clickear |
| README con instalación y ejecución paso a paso | ❌ | El README explica la estructura de archivos y el roadmap, pero **no tiene cómo instalar y ejecutar** |
| Documento de diseño (decisiones de jugabilidad y mecánicas) | ❌ | **No hay documento de diseño**; el roadmap del README lista fases pero no explica decisiones de diseño |
| Lista de assets y desde dónde fueron obtenidos | ❌ | **No se declara el origen ni la licencia**: 67 sprites PNG con estética homogénea y 10 sonidos WAV sin ningún aviso de procedencia |
| Video 15–40 s | ✅ | 39 s, en la raíz del repo |
| Tecnología Python + Pygame | ✅ | Solo pygame, sin librerías extra |

---

## Fortalezas

1. **IA enemiga seria** (lo mejor del trabajo): los enemigos no van "al aliado más cercano", sino que **puntúan cada casilla y eligen la mejor opción según su rol** (explícito en el commit de Fase 7). El cálculo de distancia usa un **BFS por casilla considerando paredes** (`distancias_desde`), no distancia euclídea — es la diferencia entre una IA que encierra a los aliados contra las paredes y una que sabe rodearlas.
2. **Diseño óptimo de módulos**: dominios claros (`tablero/`, `unidades/`, `escenas/`, `audio/`, `interfaz/`), herencia limpia `Unidad → Aliado/Enemigo → Explosive/Spitter/Zombie/Jefe/Medico/Soldado/Francotirador`. 7 tipos de unidad con sprites y sonidos propios.
3. **Arquitectura de escena correcta**: pausa sobre la partida, opciones que vuelven a la escena anterior, menú, controles. ~2.600 líneas organizadas. `main.py` de 5 líneas (la responsabilidad de lo que complace al docente).
4. **Proceso editorial en git**: rúbrica en commits día tras día, primeras entregas el 28/10, funcional progresivamente. Historial clarísimo.
5. **Reglas de combate con decisión de diseño** (estilo XCOM): cobertura, acierto probabilístico, granadas. Hacen que las partidas se sientan tácticas, no de azar.

## Correcciones / Faltantes

1. ❌ **Usar el motor del curso**: la consigna es clara ("Todas las escenas y los objetos del juego deben heredar de las clases del motor realizado en clase"). La clase `Escena` propia tiene la misma interfaz que la del motor — **migrar a la estructura del motor es el mayor cambio pendiente** (si se declaró al docente que se hacía un motor propio, dejar constancia).
2. ❌ **Falta el documento de diseño**: explicar por qué táctico por turnos, por qué cobertura estilo XCOM, por qué BFS y no A*, las decisiones de la IA enemiga.
3. ❌ **Falta la lista de assets con origen y licencia**: los sprites parecen de un pack de terceros (¿itch.io?) — hay que aclarar de dónde salieron y con qué licencia, como mínimo haber declarado en el README.
4. ❌ **README sin pasos de instalación**: agregar cómo clonar, crear venv, instalar pygame y ejecutar (el otro equipo del curso lo hace mal y esto también amortigua eso).
5. ⚠️ **Sin `requirements.txt`**: agregarlo con pygame==2.6.1 (es una línea, hay que no olvidarlo si el juego se ejecuta en otra máquina).
6. ⚠️ Del roadmap declarado en el README, quedan pendientes: turnos por unidad (6.a), niveles desde archivos (9), jefe final con fases (10).

---

## PUNTAJE: 7 / 12

Justificación: el juego en sí es sólido y jugable, la IA enemiga es un trabajo de diseño real, y se entrega con algo raro de ver: el video en la raíz del repo. Pero **falta cumplir 4 requisitos explícitos de la consigna** (motor del curso, documento de diseño, lista de assets/licencias, instrucciones en el README), y eso baja la nota de forma directa. **Alcanza 10 si entrega lo faltante y 12 si además migra al motor del curso.**

---

## Dos preguntas para la defensa

1. **Sobre la IA enemiga:** El sistema "puntúa casillas y elige la mejor opción, no la más cercana" — ¿qué variables entran en ese puntaje para cada tipo de enemigo (zombie vs. spitter vs. explosive)? ¿Se calcula a mano o algorítmicamente, y qué pasa si hay empate? ¿Es realmente "la mejor" o "la mejor entre las validadas por acierto"?
   (a) Seguimiento: ¿por qué se usa un BFS por origen (`distancias_desde`) en lugar de la distancia euclídea, y qué invariante te rompe el algoritmo si lo dejas como distancia manhattan?

2. **Sobre diseño de combate,** con acierto probabilístico y cobertura estilo XCOM: ¿cómo calculan la probabilidad de acierto, y por qué ese modelo en vez de determinista? ¿Cómo testearon el balance para que ni francotirador ni medico ni soldado sean "la elección única" en el equipo de aliados?
