extends SceneTree

const MissionTree = preload("res://Scripts/Rooms/MissionTree.gd")
var failures := 0
var session: RunSession

func _initialize() -> void:
	run.call_deferred()

func check(value: bool, message: String) -> void:
	print(("%s " % ("ok" if value else "FAIL")) + message)
	if not value:
		failures += 1

func wait_for(id: String) -> Node:
	for frame in range(180):
		await process_frame
		if current_scene and current_scene.get("room_id") == id:
			for step in range(4):
				await process_frame
			return current_scene
	quit(1)
	return null

func cross(id: String, spawn := "start") -> Node:
	check(session.travel(id, spawn, get_first_node_in_group("player")), "cross to " + id)
	return await wait_for(id)

func press_key(code: Key) -> void:
	for down in [true, false]:
		var key := InputEventKey.new()
		key.keycode = code
		key.physical_keycode = code
		key.pressed = down
		Input.parse_input_event(key)
		await process_frame

func take_mission_item(id: String) -> void:
	for pickup in get_nodes_in_group(ItemPickup.GROUP):
		if pickup.unique_id == "mission/" + id:
			var player := get_first_node_in_group("player")
			pickup.player_in_range = player.inventory
			check(pickup.pick_up() == PlayerInventory.PickupStatus.STORED, "collects actual mask for " + id)
			return
	check(false, "mission pickup missing: " + id)

func run() -> void:
	var tree := MissionTree.new()
	check(tree.preorder().size() == 10 and tree.preorder()[-1].depth == 4, "presentation tree has ten nodes and depth four")
	check(not tree.complete("cruzada"), "final mission cannot be completed first")
	tree.complete("despertar")
	check(tree.available_by_level() == ["juramento", "medico"], "awakening opens both branches")
	session = root.get_node("GameSession") as RunSession
	session.save_enabled = false
	session.expedition_requested = true
	session.new_run()
	await wait_for("atrio_1")
	var room := await cross("atrio_2", "from_atrio_1")
	var player := get_first_node_in_group("player")
	player.global_position = Vector2(150, 224)
	await press_key(KEY_R)
	check(session.expedition.missions.completed.has("juramento"), "oath can be completed at the brazier")
	await press_key(KEY_J)
	check(room.mission_journal.visible, "journal opens in the live room")
	room = await cross("torre", "passage_4")
	player = get_first_node_in_group("player")
	player.global_position = Vector2(156, 224)
	await press_key(KEY_R)
	check(session.expedition.missions.completed.has("medico") and session.expedition.bag.size() == 1, "physician unlocks the crown and provides myrrh")
	await cross("atrio_2", "passage_4")
	await cross("atrio_1")
	await cross("osario", "passage_0")
	await take_mission_item("rey_ciego")
	check(session.expedition.missions.available("renegado"), "Blind King mask opens the knight mission")
	await cross("atrio_1", "passage_0")
	await cross("atrio_2", "from_atrio_1")
	room = await cross("atrio_3", "from_atrio_2")
	room.get_node("Encounter/Guard/Health").take_damage(9999)
	check(session.expedition.missions.completed.has("renegado"), "defeating the knight completes its mission")
	await cross("cripta_1", "from_atrio_3")
	await cross("cripta_2", "from_cripta_1")
	await cross("cripta_3", "from_cripta_2")
	await cross("cripta_4", "from_cripta_3")
	await cross("cisterna", "passage_3")
	await take_mission_item("lazaro")
	player = get_first_node_in_group("player")
	player.health.set_current(50.0)
	await press_key(KEY_H)
	check(session.expedition.missions.completed.has("mirra"), "using myrrh after Lazarus completes the mission")
	await cross("cripta_4", "passage_3")
	await cross("cripta_3")
	await cross("desague", "passage_7")
	await take_mission_item("corona")
	check(session.expedition.missions.available("mameluco"), "crown unlocks the champion")
	await cross("cripta_3", "passage_7")
	await cross("cripta_4", "from_cripta_3")
	await cross("capilla_1", "from_cripta_4")
	room = await cross("capilla_2", "from_capilla_1")
	check(not session.travel("capilla_3", "from_capilla_2", get_first_node_in_group("player")), "last chapel is sealed before the champion falls")
	var enemy := room.get_node_or_null("Mameluco")
	if enemy == null:
		check(false, "champion failed to spawn")
		quit(1)
		return
	enemy.get_node("Health").take_damage(9999)
	check(session.expedition.missions.available("cruzada"), "defeating the champion opens the crusade")
	room = await cross("capilla_3", "from_capilla_2")
	var abbot := room.get_node("Encounter/Abbot")
	abbot.get_node("Health").take_damage(9999)
	check(session.expedition.missions.completed.size() == 10, "all ten missions can be completed in one run")
	room.get_node("Exit").try_travel(get_first_node_in_group("player"))
	check(session.finished and session.records.size() == 1, "final portal records victory")
	quit(1 if failures else 0)
