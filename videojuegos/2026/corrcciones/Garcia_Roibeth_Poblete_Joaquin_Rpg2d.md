# Corrección — La última válvula (RPG isométrico postapocalíptico)

| | |
|---|---|
| **Materia** | Taller de Videojuegos 2D · 2026 |
| **Integrantes** | Roibeth García · Joaquín Poblete |
| **Repo** | https://github.com/RoibethGarcia/Rpg2d (11 commits del 15-oct al 13-nov, con merge de PR entre los dos) |
| **Fecha de corrección** | 13/11/2026 |

> RPG isométrico 2.5D: Vera, técnica de La Hondonada, cruza tres mapas de 24×16 (Hondonada → Puesto de Control → Planta), derrota a cinco guardias y un jefe con combates por PA, obtiene la credencial y reactiva la válvula del agua. Menú con navegación por teclado, diálogos con aldeanos, zoom, cascada animada, música por escenario y créditos con cierre.

---

## Verificación práctica realizada

- ✅ **Ejecutado** (`python main.py`): corre estable (verificado en Windows aunque el README declara el entorno comprobado en macOS).
- ✅ **Suite propia ejecutada: 399 de 401 tests OK** (corrieron en ~6,5 min con SDL dummy). Los 2 fallos (`test_background` y `test_credits`) son de **verificación de bytes originales de assets** (hash/registro de imágenes) — ver Correcciones.
- ✅ `requirements.txt` (pygame 2.6.1 pinneado) + instalación documentada.
- ❌ **No hay video en el repo** — y el propio README lo declara: *"Video de entrega: pendiente… el video todavía no fue capturado"* (hay guion de 25–35 s y `scripts/grabar_video.sh` listo para capturarlo).

---

## Cumplimiento de requisitos comunes de la consigna

| Requisito | Estado | Observación |
|---|---|---|
| Pantalla de inicio con "Comenzar Juego" | ✅ | Menú navegable (teclado + mouse), Opciones con volumen separado de música/efectos, Cómo jugar y Créditos |
| Pantalla de Game Over + volver al menú | ✅ | Derrota con botones conservados |
| Pantalla de Victoria + volver al menú | ✅ | Flujo ganado: cierre → créditos → menú (`test_ending.py` lo cubre) |
| **Uso del motor del curso (herencia)** | ✅ | **Sí**: `LastValveGame(GameLoop)`, `EndingScene(Scene)`, `GameObject(pygame.sprite.Sprite)`, `Button`, `AssetManager` — el motor de clase 8 **reconstruido desde el notebook original** (SHA256 del fuente documentado) con los contratos íntegros y las adaptaciones listadas en `docs/MOTOR.md`. Es el trabajo más transparente sobre el motor de todos los entregables |
| Sonido al interactuar con botones/interfaz | ✅ | Clicks, confirm/error/back, sonidos por golpe asignados por personaje, pistas por escenario, volúmenes separados |
| README con instalación y ejecución paso a paso | ✅ | Completo, con accesos directos `--map puesto/planta` y nota de rutas por directorio (⚠ el entorno comprobado es macOS; el Windows "no se verificó en esta sesión" — declarado) |
| Documento de diseño | ✅ | `HistoriaYMecanicas.md`: marco de consigna, historia (buena), decisiones con alcance explícito de lo que NO se implementa, contratos aprobados + `docs/IMPLEMENTACION.md` y `docs/VALIDACION.md` |
| Lista de assets y origen/licencia | ✅ | La mejor de todos: `assets/provenance/` con un documento por asset (prompt, origen, derivados), `assets/licenses/` (CC0, CC-BY-SA), `manifest.json`, y pendientes **declarados como pendientes** (PNG aportados, MP3 y FLAC "redistribución pendiente de confirmar") |
| Video 15–40 s | ❌ | **Pendiente** (declarado; script y guion listos) |
| Tecnología Python + Pygame | ✅ | Pygame sobre motor de clase |

## Trabajo en equipo

- ✅ **Único grupo con participación visible de dos integrantes**: commits de Roibeth García y Joaquín Poblete, y un **merge de Pull Request** ("ajustes/mejoras de combate aportados por joaco") — además `Codex/agents/` define roles de delegación (gameplay, mundo-isométrico, planificación, qa). La colaboración queda registrada en la historia del repo, no solo declarada.

---

## Fortalezas

1. **Rigor de ingeniería sobresaliente**: 401 tests (el más grande del curso), con RED/GREEN documentados en `docs/VALIDACION.md`, campaña automatizada que demuestra la victoria jugando el dominio real, regresiones de visibilidad y contratos del motor con SHA256 del notebook fuente.
2. **Documentación al nivel de un equipo profesional**: cada asset tiene su página de procedencia con límites; cada feature de README cita su test y su doc; las limitaciones se declaran sin adornos ("las capturas SDL dummy verifican que el agua se mueve donde debe, no cómo se ve").
3. **Diseño de campaña con decisiones defendibles**: PA 6 por turno, Llave (2 PA/daño 4) vs. Potente (3 PA/daño 7), botiquín solo en combate, jefe balanceado con análisis publicado (48 → 42 PV tras duelo aislado que deja a Vera con 6 de vida), y la táctica de "potente + retirada" como mecánica emergente documentada.
4. **Mundo con capas**: placas por capas con navegación autorada independiente de la imagen (superficies, escaleras y oclusión separadas del arte), fondos con transparencia exterior por máscara, cascada de 8 frames, agua viva por código.
5. **Honestidad constante**: los pendientes (video, licencias, humo nativo Windows) están en el README y no ocultos. Eso es exactamente lo que pide una defensa.

## Correcciones / Faltantes

1. ❌ **Grabar el video** (15–40 s): el script y el guion ya están — queda capturarlo, revisarlo y publicar el archivo. Es el único requisito duro ausente.
2. ⚠️ **2 tests fallando** (`test_background` / `test_credits`, verificación de bytes originales de imágenes): arreglar o corregir el fixture antes de la entrega — en su entorno macOS pasan, así que es problema de portabilidad del fixture (bytes/paths) a revisar.
3. ⚠️ **Licencias pendientes** (PNG aportados, 3 MP3, 4 FLAC, créditos del menú): resolver antes de publicar el repo en GitLab público, tal como ellos mismos se lo exigen en "No publicar todavía".
4. ⚠️ README orientado a macOS: agregar las 3 líneas equivalentes para Windows (`.venv\Scripts\`) que ya menciona a medias.
5. Detalle menor: el "ajuste temporal" de 3 botiquines de prueba está bien documentado, pero conviene desactivarlo o parametrizarlo para la entrega final.

---

## PUNTAJE: 11 / 12

Justificación: cumple el motor del curso con herencia real y trazabilidad total, tiene la suite de pruebas más grande y profesional del curso, documentación y procedencia de assets modélicas, participación verificable de ambos integrantes y un juego completo y estable. El único requisito duro ausente es el **video pendiente de captura** (declaro la coherencia: el README lo reconoce y trae el guion preparado). **Con el video publicado, este trabajo llega a 12; con los 2 tests portables arreglados y las licencias cerradas, perfecto.**

---

## Dos preguntas para la defensa

1. **Resolución de combate (la regla más fina del diseño):** el README dice que "Daño, PA y turno se resuelven **una sola vez al aceptar el comando**, no en el frame de impacto", y que durante el clip de 0,20 s se rechazan órdenes nuevas. ¿Por qué esa separación — qué bug concreto evita (doble conteo, estado inconsistente tras un golpe letal) — y cómo interactúa con la regla de que "un golpe letal NO garantiza mostrar el clip completo"? ¿Qué pasaría si la IA enemiga atacara dentro del mismo frame en que Vera muere?

2. **Navegación por grafo sobre arte ilustrado:** los tres mapas usan "placas por capas" con "navegación autorada independiente de la imagen" (superficies, escaleras y oclusión definidas aparte). ¿Qué invariante mantiene el grafo para que nunca se atraviese una pared ni se suba un tejado — y cómo valida `data/*.json` que un mapa sea conectable de entrada a salida? Con el zoom (100–150 %) y el clic invertido por cámara, ¿qué bug de selección habrían tenido si el clic tomara coordenadas de pantalla sin pasar por la transformación inversa del zoom?
