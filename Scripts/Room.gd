extends Node2D

## Sala jugable: limita la cámara del jugador a su rectángulo y gestiona caídas
## y muertes. Con `room_id` vacío es un laboratorio (world.tscn): la caída
## devuelve al SpawnPoint y la muerte reinicia el encuentro en sitio. Con
## `room_id` forma parte de la partida: la caída y la muerte restauran el último
## punto de control de campaña o reinician la expedición (GameSession).

signal player_respawned(player: Node2D)
signal player_retried(player: Node2D)

## Rectángulo de la sala en píxeles de mundo. La cámara no sale de aquí.
## ID estable de la sala (clave de RunSession.of(self).ROOMS). Vacío = laboratorio.
@export var room_id: String = ""

## Ambiente sonoro de la sala (bus Music). Vacío = silencio.
@export var ambience: AudioStream

@export var room_rect: Rect2i = Rect2i(0, 0, 1280, 360)

## Segundos entre la muerte del jugador y el reintento.
@export var retry_delay: float = 1.0

const EXIT_SCRIPT = preload("res://Scripts/Rooms/RoomExit.gd")
const WORLD_MISSIONS := {
	"atrio_2": ["juramento", Vector2(150, 224), ""],
	"torre": ["medico", Vector2(156, 224), ""],
	"osario": ["rey_ciego", Vector2(581, 198), "mask_blind_king"],
	"cisterna": ["lazaro", Vector2(741, 163), "mask_lazarus"],
	"desague": ["corona", Vector2(610, 306), "mask_molten_crown"],
}
var mission_prompt: Label
var mission_journal: Control

const MAP_SCRIPT = preload("res://Scripts/UI/ExpeditionMap.gd")
var expedition_map: Control
var passage_doors: Array[Area2D] = []
var door_feedback: Label
var door_feedback_door: Area2D
var door_feedback_time := 0.0
var expedition_badge: Label
var badge_pulse := 0.0
var expedition_player: Node
var potion: Sprite2D
var potion_prompt: Label
const EXPLORATION_LOOT := {
	"osario": ["res://Items/Weapons/Vigil_Blade.tres", Vector2(471, 166)],
	"torre": ["res://Items/Masks/Mask_Pilgrim.tres", Vector2(611, 107)],
	"cisterna": ["res://Items/Weapons/Crusader_Axe.tres", Vector2(835, 232)],
	"desague": ["res://Items/Masks/Mask_Penitent.tres", Vector2(350, 232)],
}
const POTION_LOCATIONS := {"atrio_3": Vector2(670, 231), "cripta_3": Vector2(740, 231), "osario": Vector2(640, 196), "cisterna": Vector2(515, 231)}

var respawn_count: int = 0
var retry_count: int = 0

@onready var spawn_point: Marker2D = $SpawnPoint
@onready var kill_zone: Area2D = $KillZone

func _ready() -> void:
	kill_zone.body_entered.connect(_on_kill_zone_body_entered)
	var player := get_tree().get_first_node_in_group("player")
	if player:
		apply_camera_limits(player)
		var health := player.get_node_or_null("Health") as Health
		if health:
			health.died.connect(_on_player_died.bind(player))
		if not room_id.is_empty():
			RunSession.of(self).enter_room(self, player)
			if RunSession.of(self).expedition:
				_setup_expedition(player)

## Posición de un punto de aparición por ID (nodo dentro de `Spawns`).
## Sin coincidencia, el SpawnPoint de la sala.
func get_spawn_position(spawn_id: String) -> Vector2:
	if spawn_id.begins_with("passage_"):
		var index := int(spawn_id.get_slice("_", 1))
		var expedition := RunSession.of(self).expedition
		if expedition and index >= 0 and index < expedition.PASSAGES.size():
			var passage: Array = expedition.PASSAGES[index]
			var from_a: bool = room_id == passage[0]
			var y: float = passage[7 if from_a else 8] if passage.size() > 7 else 208.0
			return to_global(Vector2(passage[2] if from_a else passage[5], y + 16.0))
	if spawn_id == "return_door":
		for child in get_children():
			if child.get_script() == EXIT_SCRIPT and not child.ends_run:
				return child.global_position + Vector2(-64, 16)
	if spawn_id == "shortcut_origin":
		return to_global(Vector2(1036, 224))
	if spawn_id == "shortcut_destination":
		return to_global(Vector2(232, 224))
	var node := get_node_or_null(NodePath("Spawns/" + spawn_id)) as Node2D
	return node.global_position if node else spawn_point.global_position

func _on_player_died(_source: Node, player: Node2D) -> void:
	# Conexión (no await): si la sala se libera antes, el temporizador no la toca.
	get_tree().create_timer(retry_delay, false, true).timeout.connect(_after_death.bind(player))

func _after_death(player: Node2D) -> void:
	if room_id.is_empty():
		retry(player)
	else:
		RunSession.of(self).restore_checkpoint()

## Reintento: todo lo del grupo "encounter" vuelve a su estado inicial y el
## jugador reaparece con la salud completa. El inventario se conserva.
func retry(player: Node2D) -> void:
	if not is_instance_valid(player):
		return
	get_tree().call_group(&"encounter", "reset_encounter")
	player.revive()
	player.respawn_at(spawn_point.global_position)
	retry_count += 1
	player_retried.emit(player)

func apply_camera_limits(player: Node) -> void:
	var camera := player.get_node_or_null("Camera2D") as Camera2D
	if not camera:
		return
	camera.limit_left = room_rect.position.x
	camera.limit_top = room_rect.position.y
	camera.limit_right = room_rect.end.x
	camera.limit_bottom = room_rect.end.y

func _on_kill_zone_body_entered(body: Node2D) -> void:
	if body.is_in_group("player") and body.has_method("respawn_at"):
		# Diferido: no se mueve un cuerpo durante el callback de física.
		_respawn.call_deferred(body)

func _respawn(player: Node2D) -> void:
	if not is_instance_valid(player):
		return
	respawn_count += 1
	if not room_id.is_empty():
		RunSession.of(self).restore_checkpoint()
		return
	player.respawn_at(spawn_point.global_position)
	player_respawned.emit(player)

func _setup_expedition(player: Node) -> void:
	expedition_player = player
	var expedition := RunSession.of(self).expedition
	var hints := get_node_or_null("Hints") as CanvasItem
	if hints:
		hints.hide()
	var dummy := get_node_or_null("TrainingDummy")
	if dummy:
		dummy.queue_free()
	var mask_info := get_node_or_null("InventoryHUD/MarginContainer/HBoxContainer/MaskInfo") as CanvasItem
	if mask_info:
		mask_info.hide()
	for child in get_children():
		if child.get_script() == EXIT_SCRIPT:
			_register_door(child)
	for index in expedition.PASSAGES.size():
		var passage: Array = expedition.PASSAGES[index]
		if room_id == passage[0] or room_id == passage[3]:
			var from_a: bool = room_id == passage[0]
			_add_door("↕", passage[3] if from_a else passage[0], "passage_%d" % index,
				passage[1] if from_a else passage[4], not passage[6].is_empty(),
				passage[7 if from_a else 8] if passage.size() > 7 else 208.0)
	if expedition.parents.has(room_id) and room_id not in ["osario", "cisterna", "torre", "desague"]:
		_add_door("‹", expedition.parents[room_id], "return_door", 18)
	if room_id == "cripta_2":
		_add_door("◆", expedition.shortcut_room, "shortcut_destination", 1100, true)
	elif room_id == expedition.shortcut_room:
		_add_door("◆", "cripta_2", "shortcut_origin", 168, true)

	if EXPLORATION_LOOT.has(room_id):
		var loot: Array = EXPLORATION_LOOT[room_id]
		var loot_id := room_id + "/reliquary"
		if not RunSession.of(self).is_collected(loot_id) and ResourceLoader.exists(loot[0]):
			_place_pickup(load(loot[0]) as ItemData, loot[1], loot_id)
	for loose: Dictionary in expedition.loose_items.get(room_id, []):
		_place_pickup(ItemCatalog.get_item(loose.id), to_local(loose.position))

	if POTION_LOCATIONS.has(room_id) and not RunSession.of(self).is_collected(room_id + "/myrrh"):
		potion = Sprite2D.new()
		potion.texture = preload("res://Sprites/Items/World/potion.png")
		potion.position = POTION_LOCATIONS[room_id]
		add_child(potion)
		potion_prompt = Label.new()
		potion_prompt.text = "[%s]" % InputHints.key_text(&"interact")
		potion_prompt.position = Vector2(-9, -24)
		potion_prompt.add_theme_font_size_override("font_size", 10)
		potion_prompt.hide()
		potion.add_child(potion_prompt)

	_setup_missions(expedition)

	var overlay := CanvasLayer.new()
	overlay.layer = 8
	add_child(overlay)
	expedition_badge = Label.new()
	expedition_badge.position = Vector2(545, 12)
	var dose_icon := Sprite2D.new()
	dose_icon.texture = preload("res://Sprites/Items/Consumables/Healing_Potion.png")
	dose_icon.position = Vector2(591, 21)
	dose_icon.scale = Vector2(0.30, 0.30)
	overlay.add_child(dose_icon)
	expedition_badge.add_theme_color_override("font_color", Color("d7c9a6"))
	expedition_badge.add_theme_font_size_override("font_size", 12)
	expedition_badge.add_theme_constant_override("outline_size", 5)
	overlay.add_child(expedition_badge)
	expedition_map = MAP_SCRIPT.new()
	expedition_map.position = Vector2(77, 43)
	expedition_map.expedition = expedition
	expedition_map.current_room = room_id
	overlay.add_child(expedition_map)
	mission_journal = preload("res://Scripts/UI/MissionJournal.gd").new()
	mission_journal.position = Vector2(51, 43)
	mission_journal.expedition = expedition
	overlay.add_child(mission_journal)
	door_feedback = Label.new()
	door_feedback.position = Vector2(60, 326)
	door_feedback.size = Vector2(520, 24)
	door_feedback.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	door_feedback.mouse_filter = Control.MOUSE_FILTER_IGNORE
	door_feedback.add_theme_font_size_override("font_size", 13)
	door_feedback.add_theme_color_override("font_color", Color("e5d6b3"))
	door_feedback.add_theme_color_override("font_outline_color", Color("101721"))
	door_feedback.add_theme_constant_override("outline_size", 6)
	door_feedback.hide()
	overlay.add_child(door_feedback)

func _setup_missions(expedition: RefCounted) -> void:
	var quest: Array = WORLD_MISSIONS.get(room_id, [])
	if not quest.is_empty() and expedition.missions.available(quest[0]):
		if not quest[2].is_empty():
			_place_pickup(ItemCatalog.get_item(quest[2]), quest[1], "mission/" + quest[0])
		else:
			mission_prompt = Label.new()
			mission_prompt.text = "◆"
			mission_prompt.position = quest[1] + Vector2(-7, -49)
			mission_prompt.add_theme_color_override("font_color", Color("edcb90"))
			mission_prompt.add_theme_constant_override("outline_size", 5)
			add_child(mission_prompt)
			if quest[0] == "medico":
				var plaque := Sprite2D.new()
				plaque.texture = preload("res://Sprites/Environment/Common/inscription.png")
				plaque.position = quest[1] - Vector2(0, 22)
				plaque.z_index = -1
				add_child(plaque)

	if room_id == "atrio_3":
		var knight := get_node_or_null("Encounter/Guard")
		if knight and expedition.missions.available("renegado"):
			_tag_mission_enemy(knight, "Caballero Renegado")
			knight.get_node("Health").died.connect(func(_source): expedition.complete_mission("renegado"))
	if room_id == "capilla_2" and expedition.missions.available("mameluco"):
		var enemy := preload("res://Scenes/Enemies/GroundEnemy.tscn").instantiate()
		enemy.name = "Mameluco"
		enemy.position = Vector2(697, 232)
		enemy.max_health_override = 106.0
		enemy.attack_damage = 21.0
		var art := Sprite2D.new()
		art.name = "Art"
		art.texture = preload("res://Sprites/Enemies/custodio.png")
		art.hframes = 36
		art.offset = Vector2(0, -24)
		art.self_modulate = Color("cabcac")
		enemy.add_child(art)
		add_child(enemy)
		_tag_mission_enemy(enemy, "Mameluco de Saladino")
		enemy.get_node("Health").died.connect(func(_source): expedition.complete_mission("mameluco"))
	if room_id == "capilla_3":
		var abbot := get_node_or_null("Encounter/Abbot")
		if abbot:
			abbot.get_node("Health").died.connect(func(_source): expedition.complete_mission("cruzada"))

func _tag_mission_enemy(enemy: Node, title: String) -> void:
	var label := Label.new()
	label.text = "◆ " + title
	label.position = Vector2(-57, -52)
	label.add_theme_font_size_override("font_size", 10)
	label.add_theme_constant_override("outline_size", 5)
	label.add_theme_color_override("font_color", Color("edcb90"))
	enemy.add_child(label)
	enemy.get_node("Health").died.connect(func(_source): label.hide())

func _place_pickup(data: ItemData, location: Vector2, id := "") -> void:
	if not data:
		return
	var pickup := preload("res://Scenes/Items/ItemPickup.tscn").instantiate() as ItemPickup
	pickup.item_data = data
	pickup.position = location
	pickup.unique_id = id
	add_child(pickup)

func _add_door(caption: String, target: String, spawn: String, x: float, sealed_style := false, y := 208.0) -> void:
	var door := Area2D.new()
	door.set_script(EXIT_SCRIPT)
	door.position = Vector2(x, y)
	door.size = Vector2(20, 80)
	door.target_room = target
	door.target_spawn = spawn
	door.manual_interaction = true
	door.draw_frame = false
	var arch := Sprite2D.new()
	arch.texture = preload("res://Sprites/Environment/Atrio/arch_exit.png")
	arch.modulate = Color("92aaba") if sealed_style else Color("bfaa8f")
	arch.z_index = -1
	door.add_child(arch)
	if target == "cisterna":
		door.add_child(preload("res://Scenes/Rooms/CisternaSeal.tscn").instantiate())
	add_child(door)
	_register_door(door, caption)

func _register_door(door: Area2D, caption := "↕") -> void:
	var label := Label.new()
	label.name = "Glyph"
	label.text = caption
	label.position = Vector2(-24, -48)
	label.size = Vector2(48, 0)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_font_size_override("font_size", 10)
	label.add_theme_constant_override("outline_size", 4)
	door.add_child(label)
	passage_doors.append(door)

func _process(delta: float) -> void:
	if not expedition_badge:
		return
	var expedition := RunSession.of(self).expedition
	if not expedition:
		return
	if is_instance_valid(mission_prompt):
		var mission: Array = WORLD_MISSIONS[room_id]
		var close: bool = expedition_player.position.distance_to(mission[1]) < 48.0
		mission_prompt.text = "[%s]  %s" % [InputHints.key_text(&"interact"), expedition.missions.NODES[mission[0]][1]] if close else "◆"
	if is_instance_valid(potion):
		potion_prompt.visible = potion.global_position.distance_to(expedition_player.global_position) < 40.0
	var masks: Array[String] = []
	if expedition_map.visible or not passage_doors.is_empty():
		for mask in expedition_player.inventory.carried_masks:
			masks.append(mask.id)
	for door in passage_doors:
		var glyph := door.get_node("Glyph") as Label
		var locked: bool = not door.expedition_block_reason(room_id, masks).is_empty()
		var seal := door.get_node_or_null("CisternaSeal") as Node2D
		if seal:
			seal.visible = locked
		var nearby := _near_passage(door)
		if nearby:
			glyph.text = "[%s] ◆" % InputHints.key_text(&"interact") if locked else "[%s]" % InputHints.key_text(&"interact")
		else:
			glyph.text = "◆" if locked else "↕"
		glyph.modulate = Color("a8c1d8") if locked else Color("edcb90")
		if door == door_feedback_door and (not locked or not nearby):
			door_feedback.hide()
	if door_feedback.visible:
		door_feedback_time -= delta
		if door_feedback_time <= 0.0:
			door_feedback.hide()

	badge_pulse = maxf(0.0, badge_pulse - delta)
	if badge_pulse == 0.0 and not expedition.take_message().is_empty():
		badge_pulse = 0.45
	expedition_badge.modulate = Color.WHITE.lerp(Color("f0a758"), badge_pulse / 0.45)
	var count: int = expedition.bag.size()
	expedition_badge.text = "M  ·  J        %d" % count
	if mission_journal.visible:
		mission_journal.queue_redraw()
	if expedition_map.visible:
		expedition_map.masks = masks
		expedition_map.position_in_room = clampf(expedition_player.position.x / room_rect.size.x, 0.0, 1.0)
		expedition_map.queue_redraw()

func _near_passage(door: Area2D) -> bool:
	var offset: Vector2 = door.global_position - expedition_player.global_position
	return absf(offset.x) < 45.0 and absf(offset.y) < 52.0

func _unhandled_input(event: InputEvent) -> void:
	if not expedition_map or event.is_echo() or expedition_player.health.is_dead():
		return
	var session := RunSession.of(self)
	var expedition := session.expedition
	if not expedition or not session.can_pause():
		return
	if event.is_action_pressed("interact") and is_instance_valid(mission_prompt):
		var mission: Array = WORLD_MISSIONS[room_id]
		if expedition_player.position.distance_to(mission[1]) < 48.0 and expedition.complete_mission(mission[0]):
			var note := mission_prompt
			mission_prompt = null
			if mission[0] == "medico":
				if expedition.bag.size() < expedition.BAG_CAPACITY:
					expedition.bag.append(expedition.MYRRH)
				note.text = "Reserva la mirra para las heridas. Busca la Corona en el Desagüe."
			else:
				note.text = "La Vera Cruz abre el camino de las dos máscaras."
			get_tree().create_timer(3.5, false).timeout.connect(note.queue_free)
			get_viewport().set_input_as_handled()
			return
	if event.is_action_pressed("interact") and is_instance_valid(potion) and not potion.is_queued_for_deletion() \
			and potion.global_position.distance_to(expedition_player.global_position) < 40.0:
		if expedition.bag.size() < expedition.BAG_CAPACITY:
			expedition.bag.append(expedition.MYRRH)
			session.mark_collected(room_id + "/myrrh")
			potion.queue_free()
			expedition.enqueue("Poción de Mirra recogida · H para beber")
		get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed("interact"):
		var closest: Area2D
		var distance := INF
		for door in passage_doors:
			if _near_passage(door):
				var candidate: float = door.global_position.distance_squared_to(expedition_player.global_position)
				if candidate < distance:
					closest = door
					distance = candidate
		if closest:
			var masks: Array = expedition_player.inventory.to_state().masks
			var reason: String = closest.expedition_block_reason(room_id, masks)
			if reason.is_empty():
				closest.try_travel(expedition_player)
			else:
				door_feedback_door = closest
				door_feedback_time = 3.0
				door_feedback.text = reason
				door_feedback.show()
			get_viewport().set_input_as_handled()
			return
	var key := event as InputEventKey
	if not key or not key.pressed:
		return
	if key.physical_keycode == KEY_G:
		if expedition_player.is_on_floor():
			var offset := Vector2(-20.0 if expedition_player.sprite.flip_h else 20.0, 12.0)
			expedition_player.inventory.drop_active_weapon(expedition_player.global_position + offset)
		get_viewport().set_input_as_handled()
		return
	if key.physical_keycode == KEY_I:
		preload("res://Scripts/UI/LoadoutPanel.gd").open_for(session, expedition_player.inventory)
		get_viewport().set_input_as_handled()
		return
	if key.physical_keycode == KEY_H:
		var index := expedition.bag.find(expedition.MYRRH)
		if index >= 0 and expedition_player.health.current < expedition_player.health.max_health:
			expedition.bag.remove_at(index)
			expedition_player.health.set_current(expedition_player.health.current + 35.0)
			expedition.enqueue("La mirra restaura hasta 35 de vida.")
			expedition.complete_mission("mirra")
		get_viewport().set_input_as_handled()
		return
	if key.physical_keycode == KEY_J:
		mission_journal.visible = not mission_journal.visible
		expedition_map.hide()
		mission_journal.queue_redraw()
		get_viewport().set_input_as_handled()
		return
	if key.physical_keycode != KEY_M:
		return
	mission_journal.hide()
	expedition_map.visible = not expedition_map.visible
	expedition_map.queue_redraw()
	get_viewport().set_input_as_handled()
