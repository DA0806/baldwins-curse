# Expedición de la Vera Cruz

**Nueva expedición** es la primera opción del título. Desde el Atrio puedes seguir la ruta de la campaña o entrar por el Osario, cuyas plataformas conducen a la Cripta. Más adelante, la Máscara de Ascua abre el acceso a la Cisterna. Esta ruta y la galería de los acólitos conectan con la cripta profunda mediante caminos distintos. El atajo variable anterior sigue disponible. La Torre abre un camino ascendente entre los dos últimos atrios. Desde el Osario también puedes bajar por el Desagüe hasta la galería de los acólitos. Toda puerta de la expedición se activa con **R** al acercarte, incluidas las salidas y los regresos. Caminar frente al arco deja al jugador en la sala.

**M** abre el mapa gráfico: el interior lleno indica una sala recorrida, los contornos indican conexiones pendientes y el punto dorado ubica a Baldwin dentro de su sala. Un tramo discontinuo indica un acceso sellado. **R** recoge la mirra y **H** bebe una dosis, que restaura hasta 35 puntos de vida. **I** muestra estadísticas, permite seleccionar una máscara o arma y enseña cuánta mirra queda. **G** deja el arma seleccionada en el suelo. Los hallazgos con el equipo lleno abren una comparación: eliges qué pieza reemplazar o la dejas. Una pieza desplazada se queda físicamente en la sala hasta que termine el intento.

La muerte o una caída fatal borran equipo, consumibles, recogidas, descubrimientos y tiempo del intento. El ranking de victorias dura mientras el juego siga abierto. Las opciones de campaña conservan sus guardados. El juego abre con un lienzo de 1280 × 720 y mantiene las proporciones y coordenadas del mundo original.

## De los checkpoints al juego

| Concepto | Aplicación |
| --- | --- |
| Abstracción y modelado | Las salas, puertas, objetos y desbloqueos usan identificadores. Las escenas aportan geometría, enemigos y zonas de llegada. |
| Listas y arreglos (CP1) | Dos posiciones para armas, ciclo de hasta tres máscaras y bolsa de seis consumibles. La búsqueda lineal localiza la mirra y el conteo muestra cuánta queda. |
| Pila (CP2) | Una entrada por sala en la huella de viaje. Volver inmediatamente por el mismo camino saca la última entrada. Retroceder conserva las consecuencias del combate en tiempo real. |
| Cola (CP2) | Los avisos de descubrimiento, regreso y consumibles se muestran en orden de llegada. La cola de BFS también usa un índice de lectura. |
| Árbol y recursión (CP2) | Las dependencias del recorrido base se expanden desde el Atrio. La llamada termina en una sala sin hijos. La máscara condiciona el arco del atajo. |
| Grafo y tablas hash | La lista de adyacencia representa puertas de ida, vuelta y atajos. Diccionarios indexan salas, padres, recogidas y descubrimientos. |
| BFS y DFS | BFS calcula la ruta con menos cruces. DFS cuenta salas descubiertas alcanzables y marca visitadas para terminar aunque el atajo introduzca un ciclo. |
| Búsqueda binaria y ordenamiento | El ranking de victorias se mantiene ordenado por inserción. La búsqueda binaria localiza el índice, con prioridad cronológica cuando hay empate. |

```text
Iniciar intento → construir árbol de salas → conectar puertas y asignar atajo
Mientras Baldwin siga vivo:
    cruzar una puerta válida → actualizar huella → encolar aviso de descubrimiento
    recoger o usar mirra → actualizar bolsa y salud
    vencer al Abad y salir → insertar tiempo en el ranking → mostrar epílogo
Si muere → descartar estado del intento → reaparecer por la Vera Cruz
```

## Complejidad y verificación

El mapa usa O(V + E) espacio. BFS y DFS procesan O(V + E) en el peor caso. Leer la cabeza de la cola cuesta O(1); el lote se limpia cuando se agota. La bolsa usa O(B) para buscar por nombre, con B limitado a seis. El ranking requiere O(log R) comparaciones para localizar el índice y O(R) movimientos en el peor caso para insertar. El atajo y la ruta base se pueden comparar en número de cruces, una medida independiente de la velocidad de la máquina. La prueba también cronometra 2,000 consultas BFS con el atajo cerrado y abierto usando la misma semilla. Los tiempos son orientativos y no determinan si la prueba pasa.

```sh
godot --headless --path . -s res://Tests/expedition_tests.gd
godot --headless --path . -s res://Tests/stage6_tests.gd
```

Referencia: [temario y guías de EDA](https://script.google.com/macros/s/AKfycbxuWMXTSJSnIEYYqFwyU_2xX5P-oJWo7FxOJgUMJsB1ozczX7SYb9MlF5kdgLwRL1-zzQ/exec).
