extends Control

const INK := Color("101721")
const IVORY := Color("e5d6b3")
const MUTED := Color("8497ab")
const GOLD := Color("f0a758")
const LOCATIONS := {
	"atrio_1": Vector2(54, 74), "atrio_2": Vector2(111, 74), "atrio_3": Vector2(168, 74),
	"torre": Vector2(142, 54), "desague": Vector2(221, 163),
	"osario": Vector2(112, 125), "cripta_1": Vector2(226, 97), "cripta_2": Vector2(286, 97),
	"cripta_3": Vector2(339, 140), "cisterna": Vector2(339, 55), "cripta_4": Vector2(392, 97),
	"capilla_1": Vector2(431, 154), "capilla_2": Vector2(431, 194), "capilla_3": Vector2(431, 236),
}

var expedition: RefCounted
var current_room: String
var masks: Array
var position_in_room := 0.5

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	hide()

func _draw() -> void:
	if not expedition:
		return
	var panel := Rect2(0, 0, 486, 278)
	draw_rect(panel, INK)
	draw_rect(panel.grow(-1), Color("526070"), false, 1)
	var font := ThemeDB.fallback_font
	draw_string(font, Vector2(23, 27), "Mapa de la expedición", HORIZONTAL_ALIGNMENT_LEFT, -1, 15, IVORY)
	draw_string(font, Vector2(413, 26), "[M]", HORIZONTAL_ALIGNMENT_LEFT, -1, 11, MUTED)
	draw_line(Vector2(23, 36), Vector2(463, 36), Color("313e4d"))
	var revealed := expedition.discovered.duplicate() as Dictionary
	for visited: String in expedition.discovered:
		for neighbor: String in expedition.neighbors(visited, masks):
			revealed[neighbor] = true
	for passage in expedition.PASSAGES:
		if passage[6].is_empty() or masks.has(passage[6]):
			continue
		if expedition.discovered.has(passage[0]) or expedition.discovered.has(passage[3]):
			revealed[passage[0]] = true
			revealed[passage[3]] = true
			var start: Vector2 = LOCATIONS[passage[0]]
			var end: Vector2 = LOCATIONS[passage[3]]
			draw_dashed_line(start, end, Color("6a7e92"), 1, 4)
			draw_circle((start + end) * 0.5, 3, Color("a8c1d8"))
	if expedition.discovered.has("capilla_2") and not expedition.missions.completed.has("mameluco"):
		revealed["capilla_3"] = true
		draw_dashed_line(LOCATIONS["capilla_2"], LOCATIONS["capilla_3"], Color("6a7e92"), 1, 4)
	var drawn: Dictionary = {}
	for room: String in revealed:
		for neighbor: String in expedition.neighbors(room, masks):
			if not revealed.has(neighbor) or not LOCATIONS.has(neighbor) or not LOCATIONS.has(room):
				continue
			var key := room + "/" + neighbor
			if drawn.has(neighbor + "/" + room):
				continue
			drawn[key] = true
			var explored: bool = expedition.discovered.has(room) and expedition.discovered.has(neighbor)
			draw_line(LOCATIONS[room], LOCATIONS[neighbor], MUTED if explored else Color("394957"), 2)
	for room: String in revealed:
		if not LOCATIONS.has(room):
			continue
		var cell := Rect2(LOCATIONS[room] - Vector2(18, 8), Vector2(36, 16))
		var visited: bool = expedition.discovered.has(room)
		draw_rect(cell, Color("414e5b") if visited else INK)
		draw_rect(cell, GOLD if room == current_room else (MUTED if visited else Color("506176")), false, 1)
		if room == current_room:
			draw_circle(Vector2(lerpf(cell.position.x + 5, cell.end.x - 5, position_in_room), cell.get_center().y), 3, GOLD, true, -1, true)
	var available: Array[String] = expedition.missions.available_by_level()
	for id in available:
		var destination: String = expedition.missions.NODES[id][2]
		if revealed.has(destination):
			var center: Vector2 = LOCATIONS[destination]
			draw_circle(center + Vector2(13, -10), 2.5, GOLD, true, -1, true)
	for id in available:
		var destination: String = expedition.missions.NODES[id][2]
		var route: Array[String] = expedition.route(current_room, destination, masks)
		if route.size() > 1 and revealed.has(route[1]):
			var next: Vector2 = LOCATIONS[route[1]]
			draw_arc(next, 6, 0, TAU, 12, GOLD, 1.2, true)
			break
	var connected: int = expedition.explored_from(current_room, masks)
	var explored_label := "1 sala recorrida conectada" if connected == 1 else "%d salas recorridas conectadas" % connected
	draw_string(font, Vector2(23, 49), explored_label, HORIZONTAL_ALIGNMENT_LEFT, -1, 8, MUTED)
	draw_circle(Vector2(28, 253), 3, GOLD, true, -1, true)
	draw_string(font, Vector2(39, 257), expedition.room_name(current_room), HORIZONTAL_ALIGNMENT_LEFT, -1, 12, IVORY)
	draw_rect(Rect2(233, 249, 13, 8), Color("414e5b"))
	draw_string(font, Vector2(252, 257), "Recorrido", HORIZONTAL_ALIGNMENT_LEFT, -1, 10, MUTED)
	draw_rect(Rect2(327, 249, 13, 8), MUTED, false)
	draw_string(font, Vector2(346, 257), "Por explorar", HORIZONTAL_ALIGNMENT_LEFT, -1, 10, MUTED)
