extends StaticBody2D

## Geometría de sala: cada rectángulo es a la vez colisión y dibujo, así que la
## superficie visible coincide siempre con la sólida. Sin texturas es un bloque
## de color (salas provisionales); con fill/top_texture dibuja tiles de 16 px
## alineados al origen del bloque (sala de referencia, etapa 4).

@export var blocks: Array[Rect2] = []
@export var color: Color = Color("303b4a")
## Textura de relleno en mosaico (16 px). Sin ella se dibuja `color`.
@export var fill_texture: Texture2D
## Franja superior de 16 px (borde pisable). Sólo con fill_texture.
@export var top_texture: Texture2D
## Contrafuertes y ménsulas en el plano del fondo, bajo galerías de piedra.
@export var buttress_floor: float = 0.0
@export var vaulted_wall: bool = false

func _ready() -> void:
	for rect in blocks:
		var shape := RectangleShape2D.new()
		shape.size = rect.size
		var collision := CollisionShape2D.new()
		collision.shape = shape
		collision.position = rect.get_center()
		add_child(collision)
	texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	queue_redraw()

func _draw() -> void:
	for rect in blocks:
		if buttress_floor > rect.end.y and fill_texture:
			var half_width := minf(rect.size.x * 0.19, 18.0)
			var center := rect.get_center().x
			var top := rect.end.y
			draw_set_transform(Vector2.ZERO)
			draw_polygon(PackedVector2Array([
				Vector2(center - half_width * 1.65, top), Vector2(center + half_width * 1.65, top),
				Vector2(center + half_width, top + 13.0), Vector2(center - half_width, top + 13.0),
			]), PackedColorArray([Color("374354")]))
			var shaft := Rect2(center - half_width, top + 12.0, half_width * 2.0, maxf(0.0, buttress_floor - top - 12.0))
			draw_texture_rect(fill_texture, shaft, true, Color("667484"))
		if not fill_texture:
			draw_rect(rect, color)
			continue
		draw_texture_rect(fill_texture, rect, true, Color("8998a3") if vaulted_wall else Color.WHITE)
		if vaulted_wall and rect.size.x >= 95.0 and rect.size.y >= 80.0:
			_draw_vault(rect)
		if top_texture:
			draw_texture_rect(top_texture, Rect2(rect.position, Vector2(rect.size.x, minf(16.0, rect.size.y))), true)

## Blind arcade carved into the visible retaining wall.
func _draw_vault(rect: Rect2) -> void:
	var center := rect.get_center().x
	var shoulder := rect.position.y + 60.0
	var bottom := rect.end.y + 4.0
	var span := minf(30, rect.size.x * 0.31)
	var outer := _vault_outline(center, shoulder, bottom, span + 5.0)
	var inner := _vault_outline(center, shoulder + 3.0, bottom, span)
	draw_polygon(outer, PackedColorArray([Color("495363")]))
	draw_polygon(inner, PackedColorArray([Color("202936")]))
	var recessed := Rect2(center - span + 6.0, shoulder + 1.0, span * 2.0 - 12.0, maxf(0.0, bottom - shoulder - 1.0))
	draw_texture_rect(fill_texture, recessed, true, Color("3b4656"))
	draw_line(Vector2(center - span - 7, shoulder), Vector2(center - span + 2, shoulder), Color("697480"), 2)
	draw_line(Vector2(center + span - 2, shoulder), Vector2(center + span + 7, shoulder), Color("697480"), 2)

func _vault_outline(x: float, shoulder: float, bottom: float, span: float) -> PackedVector2Array:
	var outline := PackedVector2Array([Vector2(x - span, bottom)])
	for index in range(13):
		var angle := PI + index * PI / 12.0
		outline.append(Vector2(x + cos(angle) * span, shoulder + sin(angle) * span))
	outline.append(Vector2(x + span, bottom))
	return outline
