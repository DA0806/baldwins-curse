# Baldwin’s Curse · Plan de mejoras de Godot y arte

> Para el agente que recibe el trabajo. Ejecuta por fases, marca cada comprobación y entrega evidencia antes de pasar al siguiente bloque.

**Objetivo.** Pulir la expedición gráfica para que el jugador entienda qué puede hacer, y hacer que el arte prerenderizado sea fácil de regenerar, revisar e integrar.

**Alcance.** Godot 4.7.2, GDScript, Blender y sprites PNG. La versión académica `console_cp3/`, el lanzador `main.py` y el tag `checkpoint-3` quedan fuera. La resolución lógica es 640 × 360 y la ventana objetivo 1280 × 720. Conserva los IDs de sala y misión, la progresión de las diez misiones y la pérdida de progreso al morir.

**Lee primero.** [Dirección artística](../../DIRECCION_ARTISTICA.md) · Expedición (`docs/expedicion-eda.md`, en la copia gráfica local) · Árbol de misiones (`docs/checkpoint-3.md`, en la copia gráfica local) · [Animación prerenderizada](../../animation_v2/README.md) · Entorno (`docs/environment_v3/README.md`, en la copia gráfica local).

## 0. Ubica la versión correcta

- [ ] Desde `game/`, ejecuta `rtk proxy git status -sb` y `rtk proxy git diff --stat`. Al redactar este plan, la versión gráfica avanzada tiene cambios locales en `codex/vera-cruz-roguelike`, incluidos archivos sin seguimiento. El tag académico y `origin/main` pueden no contener esa base. Si trabajas en otro entorno, pide la rama o una copia que incluya esos cambios antes de construir sobre ella. No limpies, descartes ni metas cambios ajenos en un commit.
- [ ] Confirma que la copia contiene `Scripts/Rooms/MissionTree.gd`, `Scenes/Rooms/Osario.tscn`, `Tests/cp3_missions_tests.gd` y las hojas de Baldwin. Importa Godot y ejecuta la batería mínima indicada abajo. Anota fallos preexistentes y toma capturas de partida nueva, mapa desde el Osario, equipamiento y una puerta sellada para comparar.

## 1. Código y experiencia de juego

| Orden | Trabajo | Archivos a revisar | Cómo se da por terminado |
| --- | --- | --- | --- |
| P0 | **Una sola regla para puertas.** Usa el grafo de la expedición como origen de la decisión sobre si se puede cruzar. Expón una consulta para obtener el motivo del bloqueo y úsala para el aviso de la puerta y la acción de cruzar. El mapa debe mostrar el mismo estado. Distingue la Cisterna sin máscara del sello de la última Capilla. | `Scripts/Rooms/Expedition.gd`, `RoomExit.gd`, `Scripts/Room.gd`, `Scripts/GameSession.gd`, `Scripts/UI/ExpeditionMap.gd` | En Nueva expedición, caminar sobre la puerta no lleva a otra sala. Al pulsar R, una puerta cerrada explica el requisito y una abierta viaja al punto correcto. La ruta del mapa cambia al cumplir el requisito. La campaña conserva sus salidas y guardado. |
| P0 | **Separar la lógica de expedición en sala.** Tras estabilizar las puertas, extrae el código de montaje y entrada de expedición de `Room.gd` en un nodo hijo, sin cambiar las interfaces de las escenas. Deja en `Room.gd` cámara, aparición, muerte y caídas. Haz la extracción en un cambio independiente de las funciones nuevas. | `Scripts/Room.gd`, nuevo `Scripts/Rooms/ExpeditionRoom.gd`; el controlador usa el estado de `RunSession`, no lo duplica. | Los flujos de misiones, equipo, mirra y regreso pasan los mismos tests. Cancelar el reinicio conserva sala y bolsa. Confirmar o morir devuelve al Atrio, limpia el intento y conserva el guardado de campaña. |
| P1 | **Mapa con una intención elegida.** Desde el diario, permite seguir una misión disponible. Colorea en el mapa solamente el siguiente cruce conocido hacia ella; explica cuando no haya ruta. Recalcula al cambiar de sala, conjunto de máscaras, misión seguida o bloqueo de misión. El marcador de Baldwin puede moverse sin ejecutar BFS y DFS cada cuadro. | `ExpeditionMap.gd`, `MissionJournal.gd`, `Expedition.gd`, `RoomGraph.gd` | Seguir dos misiones distintas produce sugerencias distintas cuando corresponde. Completar la misión seguida limpia la selección. Si la siguiente puerta es inaccesible, el mapa no dibuja una ruta falsa. |
| P1 | **Medición y versión de juego.** Compara BFS y DFS con conjuntos deterministas de tamaño creciente, separando construcción del grafo y consulta. Exporta para la plataforma objetivo cuando esté definida y haz una partida desde el ejecutable. | `Tests/expedition_tests.gd` como línea base; nuevo `tools/benchmark_room_graph.gd` si se aprueba este bloque. | Entrega datos crudos, comando, máquina y versión, mediana y dispersión en tres tamaños, con mismas consultas y repeticiones. La prueba manual llega desde el título hasta el epílogo sin usar atajos de depuración. El export solo se da por verificado si se abrió y se jugó. |

## 2. Sprites y assets

| Orden | Lote | Qué hacer | Criterio visual en Godot |
| --- | --- | --- | --- |
| P0 | **Baldwin y equipo en movimiento** | Audita los clips actuales antes de retocar. Revisa carrera armada y desarmada, tajo de espada y golpe de maza a velocidad de juego, de izquierda a derecha y a la inversa. Ajusta únicamente los fotogramas que muestren pie deslizándose, mano oculta, mango separado o arma que roce el suelo. | Captura ciclos completos antes/después, a velocidad normal y cuadro por cuadro. El agarre sigue el arma en preparación, golpe y recuperación. Los pies y la silueta conservan el apoyo. Las ventanas de daño quedan sincronizadas con la animación. |
| P0 | **Lectura de exploración** | Haz un piloto con el arco de la Cisterna y la puerta final. Reutiliza el arco y cambia los elementos visibles del sello para distinguir abierto, bloqueado e interactuable. Si falta una pieza, genera solo un relieve o una placa de sello. | La puerta se distingue del fondo y su estado sigue siendo legible sin color. No cubre el aviso de R, el personaje ni el borde de una plataforma. Prueba a 720p. |
| P1 | **Relieve y recompensas por zona** | Empieza con una moldura o ménsula reutilizable para Torre y Desagüe, y con una máscara de misión cuya silueta hoy comparte arte con otra. Conserva las capas del entorno: menor contraste detrás del jugador, mayor claridad en superficies pisables y objetos interactivos. | Cada pieza se reconoce en tamaño de juego. Las plataformas decoradas conservan los bordes donde de verdad se puede pisar. Muestra la máscara tanto en el suelo como en el HUD. |
| P2 | **Enemigos y señales de ataque** | Solo después del piloto, revisa el Mameluco y el Abad. Prioriza diferencias claras de silueta y anticipación antes de una sustitución de modelo. Usa los rigs existentes para cambios de movimiento. | Una persona puede distinguir preparación, golpe y recuperación sin mirar el reloj de combate. La mejora de silueta no cambia alcance ni daño por accidente. |

**Contrato de render.** Para Baldwin, conserva celdas de **128 × 128**, eje X **32** y suelo Y **127**. Para enemigos y jefe usa las celdas de `CONFIG` en `tools/render_animation_v2.py`. El cuerpo se renderiza sin arma. El arma es una textura independiente con pivote de agarre **(8, 16)** para capas de **64 × 32** y sigue los anclajes por cuadro. Mantén la cámara ortográfica, transparencia y paleta de la zona. Revisa `Art/Meshy/animation_v2/pack_manifest.json` antes de cambiar dimensiones o conteos.

- [ ] Empieza con los GLB y rigs de `Art/Meshy/prerendered/`, el equipo de `Art/Meshy/animation_v2/equipment/` y los modelos reproducibles de `Art/Environment/` y `Art/RelicItems/`. Edita en Blender si la malla sirve y el problema es de pose, iluminación o escala.
- [ ] Genera solo el piloto que no tenga una fuente útil. Para un sello, por ejemplo, usa una referencia frontal del relieve, fondo limpio, una sola pieza sin peana ni texto, piedra mate con herraje oscuro, contorno legible en pequeño. Para una máscara, pide una sola pieza sin cabeza ni soporte, y conserva una silueta distinta a las existentes.
- [ ] Guarda por pieza: fuente GLB, referencia o prompt, procedencia, ID de tarea si aplica, coste, dimensiones, pivote, miniatura y rutas de instalación. No guardes claves, respuestas con credenciales ni enlaces firmados en el repositorio.

**Ejemplo de render local de un clip** (desde `game/`):

```sh
rtk proxy blender -b --python tools/render_animation_v2.py -- --actor baldwin --clip Run
rtk proxy python3 tools/pack_animation_v2.py --actor baldwin
rtk proxy python3 tools/preview_animation_v2.py --preview Run
```

El empaquetador de Baldwin también lee los demás cuadros crudos del actor. Un clon limpio puede tener las hojas finales pero no esos cuadros intermedios, que se ignoran en Git. En ese caso recupera el lote completo desde la copia de trabajo o regenera el actor entero con `--actor baldwin` sin `--clip` antes de empacar. Para entorno y props sigue las recetas de `tools/render_environment_v3.py` y `tools/render_relic_items.py`; comprueba qué entradas necesita el empaquetado antes de ejecutar `--pack`.

## 3. Conectar Meshy en el entorno del agente

### Ruta A · Plugin Meshy 3D en Codex

1. Habilita **Meshy 3D** en el cliente y completa el inicio de sesión en la cuenta que se usará para el proyecto. El agente debe buscar las herramientas en su propia sesión; una copia de los archivos del juego no transfiere esa conexión.
2. Verifica acceso mediante `get_balance` y busca trabajos previos con `list_tasks` o `get_task`. Los nombres pueden aparecer prefijados como `mcp__codex_apps__meshy_3d_*`. Usa `image_to_3d` si hay referencia del objeto, o `text_to_3d_preview` y luego `text_to_3d_refine` si se autorizó el refinado.
3. Registra el ID de tarea. Consulta su estado y, cuando termine, inspecciona con `show_model` y descarga el GLB necesario con `download_model`. Si la solicitud se queda sin respuesta, localiza primero la tarea en lugar de volver a generarla.

### Ruta B · CLI oficial en otro entorno o para rig y animación

Requiere Node.js **22.12 o posterior**. Ejecuta primero `node --version` y `meshy --version`. Si falta el CLI, instala el paquete oficial con `rtk proxy npm install -g meshy-cli` o usa `rtk proxy npm exec --yes --package=meshy-cli -- meshy …` sin instalación global. En un entorno sin RTK usa los mismos comandos sin el prefijo. [Documentación oficial del CLI](https://docs.meshy.ai/en/api/cli)

```sh
rtk proxy node --version
rtk proxy meshy --version
rtk proxy meshy auth status --format json --no-update-check
# Solo si falta una sesión utilizable:
rtk proxy meshy auth login --device --format json --no-update-check
rtk proxy meshy auth status --format json --no-update-check
rtk proxy meshy balance --format json --no-update-check
```

El titular abre el enlace que imprime el CLI e introduce el código de dispositivo en Meshy; el agente mantiene esa sesión de terminal abierta. Antes de crear nada verifica `authenticated: true` y `verified: true`. En un entorno sin navegador ni sesión interactiva, el titular puede instalar `MESHY_API_KEY` como secreto del entorno. No copies archivos de autenticación entre máquinas. Si el CLI dice que hay credencial pero no está verificada, diagnostica el fallo antes de abrir otro inicio de sesión. [Autenticación oficial](https://docs.meshy.ai/en/api/authentication)

Si un trabajo empezó en el plugin y seguirá por CLI, prueba primero una lectura sin gasto **con el tipo de tarea correcto**: `meshy image-to-3d get TASK_ID --format json --no-update-check`, o `text-to-3d get` para un trabajo de texto. Un ID no visible suele indicar cuenta o región distinta. Para rig, animación o conversión usa el `--help` del recurso de la versión instalada y reutiliza el ID como entrada cuando se admita. Si el otro cliente necesita configurar su propio servidor MCP en vez del plugin de Codex, sigue la [guía oficial para agentes](https://docs.meshy.ai/en/api/ai).

**Presupuesto de este plan: cero créditos nuevos hasta acordar el piloto.** El permiso previo correspondía a un lote anterior. Antes de gastar, presenta el objeto exacto, las etapas con coste y el total según el saldo y los precios visibles en esa cuenta. Mientras tanto, el agente puede avanzar con Blender, rigs locales, código y pruebas.

## 4. Pruebas y entrega

Desde `game/`, define `GODOT` con la ruta al ejecutable de Godot 4.7.2. En macOS suele ser `/Applications/Godot.app/Contents/MacOS/Godot`.

```sh
rtk proxy "$GODOT" --headless --path . --editor --import --quit
rtk proxy "$GODOT" --headless --path . --fixed-fps 60 -s res://Tests/expedition_tests.gd
rtk proxy "$GODOT" --headless --path . --fixed-fps 60 -s res://Tests/cp3_missions_tests.gd
rtk proxy "$GODOT" --headless --path . --fixed-fps 60 -s res://Tests/stage6_tests.gd
rtk proxy "$GODOT" --headless --path . --fixed-fps 60 -s res://Tests/baldwin_motion_tests.gd
rtk proxy "$GODOT" --headless --path . --fixed-fps 60 -s res://Tests/player_presentation_tests.gd
rtk proxy "$GODOT" --headless --path . --fixed-fps 60 -s res://Tests/enemy_presentation_tests.gd
rtk proxy "$GODOT" --headless --path . --fixed-fps 60 -s res://Tests/item_variety_tests.gd
```

- [ ] Falla la revisión si hubo errores de carga o de script aunque Godot haya devuelto código 0. Las pruebas de presentación son complementarias a la revisión visual, no la sustituyen.
- [ ] Para revisión manual usa una instancia aislada que no toque la ventana ni los guardados del jugador. Recorre título → Atrio → Osario → ruta que requiere máscara → última Capilla; prueba también cancelación del reinicio. Para cada fase entrega cambios, comandos, resultado, capturas y lo que falte verificar.
- [ ] Mantén separados los cambios de lógica, el lote de sprites y la evidencia de pruebas. Entrega al dueño del proyecto la ruta de la rama o del parche, las capturas y el inventario del lote con enlace al GLB o su ruta. Publicar el trabajo o generar más piezas queda como una acción aparte.

## Encargo para pegar en el otro agente

> Trabaja desde la versión gráfica local de Baldwin’s Curse. Lee este plan y verifica la base antes de editar. Entrega primero el flujo de puertas y su prueba, y en paralelo prepara un piloto visual de sello reutilizando el arte existente. Si necesitas Meshy, verifica la sesión con la sección 3 y trae el alcance y coste del piloto antes de iniciar una tarea de pago. Al terminar entrega capturas dentro de Godot y resultados de pruebas. Deja el CP3 en Python intacto.
