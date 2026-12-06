# Corrección — Dead Zone: Uruguay (RPG isométrico táctico postapocalíptico)

| | |
|---|---|
| **Materia** | Taller de Videojuegos 2D · 2026 |
| **Integrante** | Luis Andrada (proyecto individual) |
| **Repo** | https://github.com/LuisFok2000/mis-videojuegos → carpeta `proyecto/` (13 commits; entrega subida el 2026-11-06 y ajuste el 13-nov) |
| **Fecha de corrección** | 13/11/2026 |

> RPG táctico por turnos estilo Fire Emblem/XCOM simplificado: 4 puntos de acción por turno, pistola con línea de tiro y bate que rompe armaduras, 3 niveles en Montevideo ficticio (barrio infectado → avenida bloqueada → Palacio Legislativo), zombis de 5 tipos con IA por BFS, interiores 6×6 explorable, ambientación uruguaya (Farmashop, taxis, ómnibus, 18 de Julio).

---

## Verificación práctica realizada

- ✅ **Ejecutado** (`python main.py` con `requirements.txt`): corre estable, arranca en pantalla completa.
- ✅ **Pruebas automáticas propias: 18/18 OK** (`python -m unittest discover -s pruebas -v`, sin necesidad de Pygame). Cubren las reglas tácticas (blindaje, línea de tiro, BFS, PA por puertas, persistencia de interiores, completabilidad geométrica de los 3 niveles, victoria).
- ✅ `requirements.txt` mínimo y correcto (`pygame>=2.5,<3`), README con instalación paso a paso y checklist de pruebas manuales.
- ⚠️ **Video en `recursos/2026-11-13 07-26-50.mp4`: 2:13 (133 s)** — la consigna pide **15–40 s**. Excede por más de 3× el máximo (y el nombre del archivo es la fecha/hora de grabación: renombrar).

---

## Cumplimiento de requisitos comunes de la consigna

| Requisito | Estado | Observación |
|---|---|---|
| Pantalla de inicio con "Comenzar Juego" | ✅ | Menú principal con panel inferior propio |
| Pantalla de Game Over + volver al menú | ✅ | Con reinicio de nivel y vuelve al menú |
| Pantalla de Victoria + volver al menú | ✅ | Al completar los 3 niveles (derrotar al jefe del Palacio + suministros + refugio) |
| Uso del motor del curso (herencia) | ⚠️ | **No hereda las clases del motor** (ni `Game`/`Scene`/`GameObject`): es un motor propio modular de 20 archivos (pantalla/entrada/acciones/dibujo...). Sí usa el módulo del curso `engine/iso_tools.py` **sin modificar** para la isometría (`grid_to_iso`/`iso_to_grid`) — material declarado. El resto de las clases del motor quedaron sin usar |
| Sonido al interactuar con botones/interfaz | ✅ | Efectos por acción (disparo, golpe, curación, puertas) y música sintetizada por código que cambia por escena (calle/interior/Palacio), con silenciar (`M`) |
| README con instalación y ejecución paso a paso | ✅ | Excelente: instalación, controles completos, objetivo, enemigos, checklist de pruebas manuales |
| Documento de diseño | ✅ | `DISENO.md` muy bueno: tabla de decisiones con motivo y efecto, arquitectura por archivo, procedencia de assets y limitaciones de la validación |
| Lista de assets y origen/licencia | ✅ | Tabla completa en `DISENO.md` §5: todo el arte generado por código propio (`herramientas/` con generadores documentados); **único pendiente**: `escombros.png`, `refugio.png`, `suministros.png` provenientes de "la versión inicial del proyecto suministrada por el equipo" — procedencia "a confirmar" |
| Video 15–40 s | ❌ | 133 s |
| Tecnología Python + Pygame | ✅ | Pygame puro, isometría del curso |

---

## Fortalezas

1. **Diseño de juego con criterio de profundidad táctica real**: el blindado que solo se rompe con el bate (la pistola es inútil contra él) es una decisión de diseño de manual: fuerza el cambio de arma, da rol al arma "débil" y el sprite cambia al romperse el blindaje — feedback de estado visible. El escupidor con línea de tiro bloqueable enseña coberturas.
2. **IA correcta para el género**: BFS sobre cuadrícula respetando paredes y obstáculos, cada tipo va hasta su rango de ataque propio (el corredor 3 casillas castiga esperar), y reglas simétricas ("los zombis atacan máximo una vez por turno").
3. **Arquitectura de las mejores del curso**: 20 módulos con responsabilidad única (lógica sin dependencia gráfica: `niveles.py`, `interiores.py`, `combate.py` son testeables sin Pygame) — por eso las 18 pruebas corren en 0.009 s. La persistencia de estado entre calle/interior (zombis y botín no reaparecen) está testeada.
4. **Identidad uruguaya genuina**: Farmashop con puerta turquesa, Palacio Legislativo como nivel final, carteles de 18 de Julio/Agraciada/Bvar. Artigas, taxis y ómnibus. El mundo se siente auténtico, no genérico.
5. **Documentación ejemplar**: decisiones con motivo/efecto, procedencia de cada asset con cómo regenerarlo, checklist manual de lo que no se puede automatizar, `CHANGELOG.md` de versiones. Honestidad explícita sobre lo que falta confirmar.
6. **Práctico para corrección**: los PNG ya vienen incluidos (Pillow no es requisito para jugar), `INICIAR_JUEGO.bat` para el usuario final, y el juego corre tal cual clonado.

## Correcciones / Faltantes

1. ❌ **Video 133 s** → recortar a ≤ 40 s (el checklist del README es un buen guion para el corte) y renombrar el archivo (no `2026-11-13 07-26-50.mp4`).
2. ⚠️ **Motor**: usa solo `iso_tools.py` del curso; el resto es motor propio. Declarar formalmente la decisión ante el docente (el DISENO.md lo declara, pero conviene confirmar que se acepta) o migrar escenas al motor de clase.
3. ⚠️ **Procedencia pendiente** de `escombros/refugio/suministros.png` (vinieron con la base del proyecto del equipo): confirmar con los autores o reemplazar por arte propio generado.
4. Detalle: la persistencia de enemigos "derrotados" entre reingresos está testeada, pero conviene una prueba de humo visual del video para mostrador en la defensa (los interiores y el Palacio).

---

## PUNTAJE: 10 / 12

Justificación: el diseño táctico es sólido y auténtico, la arquitectura es la más limpia de los entregables (lógica separada del render, testeable sin Pygame), la documentación y la procedencia de assets están prácticamente completas y honestas, y el juego corre tal cual. Bajan puntos: el **video 133 s (requisito fuera de rango)** y el **uso parcial del motor del curso** (solo la isometría; las escenas no heredan sus clases). **Con el video recortado a ≤ 40 s y la decisión de motor formalizada, llega a 11.**

---

## Dos preguntas para la defensa

1. **Blindado y simetría de combate:** el blindado (9 PV) es inmune a la pistola hasta que un golpe de bate rompe su armadura, y después de eso las balas empiezan a dañarlo. ¿Dónde vive esa regla en `combate.py` y cómo la estructuraste para que el mismo sistema sirva al jugador (bate vs. blindado) y a los zombis? ¿Por qué el golpe que rompe la armadura no suma daño, y qué habría pasado con el balance del nivel 2 si el bate también hiciera sus 3 de daño al romper la armadura?

2. **Persistencia calle/interior:** al entrar a un interior se guarda el estado de la calle (jugador, enemigos, botiquines en el suelo) y al salir se restaura, con la regla de que "lo derrotado y lo recogido no reaparece". ¿Cómo evitás que el jugador duplique el botín re-entrando, y qué pasa si un zombi del interior — o el jefe del Palacio — estaba en un casilla donde ahora el jugador aparece al volver de otro interior? ¿Por qué tuviste que validar los 3 niveles "geométricamente" (`validar_todos()`): qué tipo de nivel imposible detecta esa validación?
