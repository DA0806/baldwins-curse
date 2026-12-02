# Nuevas reliquias prerenderizadas

Los cuatro modelos se construyen localmente con volúmenes de acero, madera, cuero, marfil y cobre en Blender EEVEE. No requieren nuevas generaciones ni créditos. La paleta se toma del mismo empaquetador de personajes/equipo. Los PNG finales son RGBA con transparencia de un bit.

Recrear con:

```
blender -b --python tools/render_relic_items.py -- --render
python3 tools/render_relic_items.py --pack
```

Los renders intermedios se ignoran; el guion contiene toda la geometría, cámara y materiales. `manifest.json` registra dimensiones, agarres y hashes de los diez PNG instalados. `review.png` muestra todos los archivos a 3×.

| ID | Decisión de equilibrio |
| --- | --- |
| vigil_blade | Daño16, alcance38, ciclo0,30 s: respuesta rápida a cambio de alcance corto. |
| crusader_axe | Daño28, alcance48, ciclo0,60 s: peso intermedio entre espada y maza. Usa el gesto pesado de maza. |
| mask_pilgrim | Daño recibido×0,90, arma×1,0; al entrar permite otro cambio tras0,25 s. Menos protección que Voto y más flexibilidad. |
| mask_penitent | Arma×1,18 y recibido×1,15; al entrar permite otro cambio tras0,20 s. El coste recibido es independiente de su bonificación ofensiva. |

Las máscaras originales conservan sus multiplicadores. Las armas usan textura independiente64×32 orientada a la derecha, agarre(8,16), además de icono64×64 y pickup propio. No se incorpora mecánica de curación ni dash.
