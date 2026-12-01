extends RefCounted

const Graph = preload("res://Scripts/Rooms/RoomGraph.gd")
const MissionTree = preload("res://Scripts/Rooms/MissionTree.gd")
var missions := MissionTree.new()
const ROOT := "atrio_1"
const GOAL := "capilla_3"
const EPILOGUE := "epilogo"
const TREE := {
	"atrio_1": ["atrio_2", "osario"], "atrio_2": ["atrio_3", "torre"], "atrio_3": ["cripta_1"],
	"osario": ["desague"], "cripta_1": ["cripta_2"], "cripta_2": ["cripta_3", "cisterna"], "cripta_3": ["cripta_4"],
	"cripta_4": ["capilla_1"], "capilla_1": ["capilla_2"], "capilla_2": ["capilla_3"],
}
# Each row defines both physical portals: room, portal x, arrival x.
const PASSAGES := [
	["atrio_1", 360, 410, "osario", 78, 130, ""],
	["osario", 872, 812, "cripta_1", 332, 384, ""],
	["cripta_2", 700, 755, "cisterna", 80, 140, "mask_ember"],
	["cisterna", 974, 912, "cripta_4", 326, 384, ""],
	["atrio_2", 584, 634, "torre", 62, 115, "", 208, 208],
	["torre", 724, 670, "atrio_3", 679, 730, "", 48, 208],
	["osario", 670, 720, "desague", 61, 115, "", 208, 144],
	["desague", 790, 738, "cripta_3", 820, 870, "", 308, 208],
]
const MYRRH := "Poción de Mirra"
const BAG_CAPACITY := 6
const SHORTCUT_MASK := "mask_ember"
const REQUIREMENTS := {
	SHORTCUT_MASK: ["mask", "Necesitas la Máscara de Ascua."],
	"mameluco": ["mission", "Derrota al Mameluco de Saladino."],
	"cruzada": ["mission", "Derrota al Abad Sellado."],
}

var bag: Array[String] = []
var loose_items: Dictionary = {}
var graph: Dictionary = {}
var parents: Dictionary = {}
var discovered: Dictionary = {ROOT: true}
var breadcrumb: Array[String] = [ROOT]
var messages: Array[String] = []
var message_head := 0
var shortcut_room: String

func setup(seed_value: int = -1) -> void:
	var rng := RandomNumberGenerator.new()
	if seed_value < 0:
		rng.randomize()
	else:
		rng.seed = seed_value
	shortcut_room = ["cripta_4", "capilla_1"][rng.randi_range(0, 1)]
	_build(ROOT, "")
	for passage in PASSAGES:
		_connect(passage[0], passage[3], passage[6])
	_connect("cripta_2", shortcut_room, SHORTCUT_MASK)
	_connect("capilla_2", GOAL, "mameluco")
	missions.complete("despertar")

func _build(room: String, parent_room: String) -> void:
	var children: Array = TREE.get(room, [])
	var passages := {}
	for child: String in children:
		passages[child] = ""
	if not parent_room.is_empty():
		parents[room] = parent_room
		passages[parent_room] = ""
	graph[room] = passages
	for child: String in children:
		_build(child, room)

func _connect(from: String, to: String, requirement: String) -> void:
	graph[from][to] = requirement
	graph[to][from] = requirement

func connections(room: String) -> Array:
	var passages: Dictionary = graph.get(room, {})
	return passages.keys()

## La cadena vacía indica un paso abierto. Las conexiones del mapa sólo incluyen salas.
func passage_block_reason(from: String, to: String, masks: Array) -> String:
	var requirement: Variant = "cruzada" if from == GOAL and to == EPILOGUE else graph.get(from, {}).get(to)
	if requirement == null:
		return "No hay paso por aquí."
	if requirement == "":
		return ""
	var rule: Array = REQUIREMENTS[requirement]
	var met := masks.has(requirement) if rule[0] == "mask" else missions.completed.has(requirement)
	return "" if met else rule[1]

func neighbors(room: String, masks: Array) -> Array:
	var result := []
	for other: String in connections(room):
		if passage_block_reason(room, other, masks).is_empty():
			result.append(other)
	return result

func move(from: String, to: String) -> void:
	if breadcrumb.size() > 1 and breadcrumb[-2] == to:
		breadcrumb.pop_back()
	else:
		breadcrumb.append(to)
	if not discovered.has(to):
		discovered[to] = true
		enqueue("Sala descubierta · %s" % room_name(to))
	elif parents.get(from) == to:
		enqueue("Regreso · %s" % room_name(to))

func enqueue(message: String) -> void:
	messages.append(message)

func take_message() -> String:
	if message_head >= messages.size():
		return ""
	var message := messages[message_head]
	message_head += 1
	if message_head == messages.size():
		messages.clear()
		message_head = 0
	return message

func complete_mission(id: String) -> bool:
	if not missions.complete(id):
		return false
	enqueue(missions.NODES[id][1])
	return true

func route(from: String, to: String, masks: Array) -> Array[String]:
	return Graph.shortest_path(from, to, func(room: String): return neighbors(room, masks))

func explored_from(room: String, masks: Array) -> int:
	return Graph.reachable(room, func(id: String): return neighbors(id, masks), func(id: String): return discovered.has(id)).size()

## Inserción en el ranking y búsqueda binaria del primer tiempo mayor (empates estables).
func add_record(ranking: Array[float], seconds: float) -> void:
	var lo := 0
	var hi := ranking.size()
	while lo < hi:
		var mid := lo + ((hi - lo) >> 1)
		if ranking[mid] <= seconds:
			lo = mid + 1
		else:
			hi = mid
	ranking.insert(lo, seconds)

static func room_name(room: String) -> String:
	if room == "desague":
		return "Desagüe"
	if not room.contains("_"):
		return room.capitalize()
	return "%s · %s" % [room.get_slice("_", 0).capitalize(), room.get_slice("_", 1)]
