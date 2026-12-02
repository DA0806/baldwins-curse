extends RefCounted

const ROOT := "despertar"
# id: [parent, title, room, objective]
const NODES := {
	"despertar": ["", "El Despertar del Rey", "atrio_1", "Vuelve a la vida en el Atrio del Voto."],
	"juramento": ["despertar", "El Juramento de la Vera Cruz", "atrio_2", "Presta juramento junto al brasero."],
	"rey_ciego": ["juramento", "Máscara del Rey Ciego", "osario", "Recoge la máscara en la galería baja."],
	"renegado": ["rey_ciego", "Caballero Renegado", "atrio_3", "Vence al caballero de la puerta."],
	"lazaro": ["juramento", "Máscara de Lázaro", "cisterna", "Recoge la máscara sobre las ménsulas."],
	"mirra": ["lazaro", "Poción de Mirra", "cisterna", "Bebe mirra cuando te falte vida."],
	"medico": ["despertar", "Consejo del Médico Real", "torre", "Lee el consejo del médico al pie de la Torre."],
	"corona": ["medico", "Corona de Espinas Fundida", "desague", "Recoge la corona en el último descenso."],
	"mameluco": ["corona", "Mameluco de Saladino", "capilla_2", "Derrota al campeón que guarda la capilla."],
	"cruzada": ["mameluco", "La Última Cruzada", "capilla_3", "Vence al Abad y cruza la salida."],
}

var completed: Dictionary = {}
var children: Dictionary = {}

func _init() -> void:
	for id: String in NODES:
		var parent: String = NODES[id][0]
		if not children.has(parent):
			children[parent] = []
		children[parent].append(id)

func available(id: String) -> bool:
	if not NODES.has(id) or completed.has(id):
		return false
	var parent: String = NODES[id][0]
	return parent.is_empty() or completed.has(parent)

func complete(id: String) -> bool:
	if not available(id):
		return false
	completed[id] = true
	return true

func preorder() -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	_visit(ROOT, 0, result)
	return result

func _visit(id: String, depth: int, result: Array[Dictionary]) -> void:
	result.append({"id": id, "depth": depth})
	for child: String in children.get(id, []):
		_visit(child, depth + 1, result)

func available_by_level() -> Array[String]:
	var queue: Array[String] = [ROOT]
	var result: Array[String] = []
	var head := 0
	while head < queue.size():
		var id := queue[head]
		head += 1
		if available(id):
			result.append(id)
		for child: String in children.get(id, []):
			queue.append(child)
	return result
