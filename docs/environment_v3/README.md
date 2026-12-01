# Entorno de la abadía — prerender local

Seis capas de fondo (lejano y medio en Atrio, Cripta y Capilla) y nueve props renovados. Se conserva resolución640×360, repeticiónhorizontal640px, parallax0,2/0,5, retícula16px y dimensiones de texturas instaladas. No se modificaron plataformas, geometría, colisiones, pickups ni scripts de sala.

Los fondos se construyen con mampostería, columnas y dovelas de arco3D. Atrio conserva nave abierta; Cripta añade nichos funerarios y barandillas bajas; Capilla usa piedra más clara y ventanas con parteluces. Valores fríos contenidos, vidrio cálido lejano apagado y transparencia del plano medio mantienen legible el combate.

Los props de Cripta/Capilla son modelos locales prerenderizados: ataúd, velas, cadena, nicho con cráneos, atril, altar e inscripción. La estatua reutiliza el rig de custodio generado anteriormente con Meshy, convertido a piedra y con pedestal y espada esculpida. No hubo generaciones pagadas adicionales.

El banner anterior representaba una cortina doble. Su reemplazo es un solo pendón vertical con chevrón. Atrio2 mantiene un único Banner1 en(1208,136), separado del arco en(1256,208); se quitó Banner2 redundante.

Receta, desde la raíz del juego:

```sh
blender --background --python tools/render_environment_v3.py -- --render
python3 tools/render_environment_v3.py --pack
```

Los renders3× y el manifiesto están en Art/Environment; la carpeta fuente tiene .gdignore para no importar renders grandes al juego. La conversión reduce una sola vez con alfa premultiplicado y aplica alfa binario. Props apoyados en el suelo conservan la última fila opaca; la cadena se ancla arriba.

Revisión: se inspeccionó docs/environment_v3/review.png y se verificaron15texturas RGBA, dimensiones, alfa binario y repetición. Los seis fondos tienen diferenciaRGBA0 entre primera y última columna. La inspección de capturas del juego corresponde al pase de integración.
