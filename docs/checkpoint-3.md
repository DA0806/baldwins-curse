# Checkpoint 3 · Misiones de la Expedición

En **Nueva expedición**, pulsa **J** para abrir el diario. Cada intento empieza en El Despertar del Rey. El diario muestra el árbol con sangría, el estado de cada misión y la ubicación de los objetivos disponibles. El mapa **M** marca los objetivos cercanos y sugiere el siguiente cruce hacia una misión alcanzable.

| Misión | Prerrequisito | Dónde o cómo |
| --- | --- | --- |
| El Despertar del Rey | — | Inicio, Atrio del Voto |
| El Juramento de la Vera Cruz | El Despertar del Rey | Interactuar junto al brasero del segundo Atrio |
| Máscara del Rey Ciego | El Juramento de la Vera Cruz | Recogerla en la galería del Osario |
| Caballero Renegado | Máscara del Rey Ciego | Derrotar al Guardián señalado en el tercer Atrio |
| Máscara de Lázaro | El Juramento de la Vera Cruz | Recogerla sobre las ménsulas de la Cisterna |
| Poción de Mirra | Máscara de Lázaro | Beber mirra con H cuando falte vida |
| Consejo del Médico Real | El Despertar del Rey | Leer la placa al pie de la Torre |
| Corona de Espinas Fundida | Consejo del Médico Real | Recogerla al descender por el Desagüe |
| Mameluco de Saladino | Corona de Espinas Fundida | Derrotar al campeón en la segunda Capilla |
| La Última Cruzada | Mameluco de Saladino | Derrotar al Abad en la última Capilla y salir |

El tramo final pide el padre único mostrado en la presentación. Las otras ramas contienen objetivos opcionales. Los tres objetos de misión se equipan como máscaras y ocupan espacio real del inventario. Al morir se crea un nuevo conjunto de estados de expedición, incluidos misiones y botín.

- **Grafo reutilizable**: BFS recibe una función de vecinos y elige el siguiente cruce por la ruta corta. DFS cuenta salas recorridas conectadas. Ambas consultan los accesos disponibles y cuestan O(V+E) en el peor caso.
- **Árbol**: preorden recursivo dibuja la jerarquía. El recorrido por niveles ordena los objetivos disponibles. Ambos visitan O(n) misiones.
- **Diccionarios**: los IDs de misión identifican requisitos y completados. La comprobación de un padre y el registro de un objetivo cuestan O(1) esperado. Los IDs de sala y de recogida conservan el descubrimiento y el botín del intento.
- **Base del CP2**: se conserva la mazmorra construida recursivamente, la pila de recorrido y la cola de avisos.

Pruebas desde la raíz de Godot:

```sh
godot --headless --path . --fixed-fps 60 -s res://Tests/cp3_missions_tests.gd
godot --headless --path . --fixed-fps 60 -s res://Tests/expedition_tests.gd
```

Fuentes: [Checkpoint 3 en Canvas](https://keyinstitute.instructure.com/courses/301/assignments/3018) y [árbol de misiones de la presentación](https://www.canva.com/design/DAHakVJnpz8/joLy-_jfAcLhmNPEA9EajQ/edit).
