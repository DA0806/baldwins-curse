extends Control

const INK := Color("101721")
const IVORY := Color("e5d6b3")
const MUTED := Color("8497ab")
const GOLD := Color("f0a758")
var expedition: RefCounted

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	hide()

func _draw() -> void:
	if not expedition:
		return
	var tree = expedition.missions
	var font := ThemeDB.fallback_font
	var panel := Rect2(0, 0, 538, 278)
	draw_rect(panel, INK)
	draw_rect(panel.grow(-1), Color("526070"), false)
	draw_string(font, Vector2(19, 25), "Diario de la expedición", HORIZONTAL_ALIGNMENT_LEFT, -1, 15, IVORY)
	draw_string(font, Vector2(488, 24), "[J]", HORIZONTAL_ALIGNMENT_LEFT, -1, 11, MUTED)
	draw_line(Vector2(19, 35), Vector2(518, 35), Color("313e4d"))
	var y := 57.0
	for row in tree.preorder():
		var id: String = row.id
		var done: bool = tree.completed.has(id)
		var open: bool = tree.available(id)
		var x: float = 19.0 + row.depth * 12.0
		var tint := MUTED if done else GOLD if open else Color("76818a")
		draw_string(font, Vector2(x, y), ("✓  " if done else "◆  " if open else "◇  ") + tree.NODES[id][1], HORIZONTAL_ALIGNMENT_LEFT, -1, 10, tint)
		y += 19.0
	draw_line(Vector2(288, 50), Vector2(288, 251), Color("313e4d"))
	draw_string(font, Vector2(303, 57), "Rutas abiertas", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, IVORY)
	y = 79.0
	for id: String in tree.available_by_level():
		var entry: Array = tree.NODES[id]
		draw_string(font, Vector2(303, y), expedition.room_name(entry[2]), HORIZONTAL_ALIGNMENT_LEFT, -1, 10, GOLD)
		draw_string(font, Vector2(303, y + 14), entry[3], HORIZONTAL_ALIGNMENT_LEFT, 216.0, 9, IVORY)
		y += 34.0
	draw_string(font, Vector2(19, 256), "%d / %d completadas" % [tree.completed.size(), tree.NODES.size()], HORIZONTAL_ALIGNMENT_LEFT, -1, 10, MUTED)
