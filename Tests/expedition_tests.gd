extends SceneTree

const Expedition = preload("res://Scripts/Rooms/Expedition.gd")

var failures := 0

func _initialize() -> void:
	_run()

func check(condition: bool, message: String) -> void:
	print("%s %s" % ["ok" if condition else "FAIL", message])
	if not condition:
		failures += 1

func wait_room(id: String) -> Node:
	for frame in range(220):
		await physics_frame
		if current_scene and current_scene.get("room_id") == id:
			return current_scene
	return null

func press_key(code: Key) -> void:
	var key := InputEventKey.new()
	key.keycode = code
	key.physical_keycode = code
	key.pressed = true
	Input.parse_input_event(key)
	await process_frame
	key = key.duplicate()
	key.pressed = false
	Input.parse_input_event(key)
	await process_frame

func _run() -> void:
	await process_frame
	var map := Expedition.new()
	map.setup(42)
	check(map.graph.size() == RunSession.ROOMS.size() + RunSession.EXPEDITION_ROOMS.size(), "recursive map includes every campaign room")
	check(not map.neighbors("cripta_2", []).has(map.shortcut_room), "shortcut is locked without its mask")
	var base_crossings := map.route(map.ROOT, "capilla_2", []).size() - 1
	var shortcut_crossings := map.route(map.ROOT, "capilla_2", [map.SHORTCUT_MASK]).size() - 1
	check(shortcut_crossings < base_crossings, "BFS finds a shorter route after unlocking (%d vs %d)" % [shortcut_crossings, base_crossings])
	for masks: Array in [[], [map.SHORTCUT_MASK]]:
		var started := Time.get_ticks_usec()
		for query in range(2000):
			map.route(map.ROOT, "capilla_2", masks)
		print("BFS · %s · 2000 consultas en %d µs" % [
			"ruta base" if masks.is_empty() else "atajo abierto", Time.get_ticks_usec() - started])
	map.move("atrio_1", "atrio_2")
	map.move("atrio_2", "atrio_1")
	check(map.breadcrumb == ["atrio_1"], "returning pops the travel stack")
	check(map.take_message().begins_with("Sala descubierta") and map.take_message().begins_with("Regreso"), "events keep FIFO order")
	var ranking: Array[float] = [21.0, 25.0]
	map.add_record(ranking, 22.0)
	check(ranking == [21.0, 22.0, 25.0], "rank insertion keeps times sorted")
	var session := root.get_node("GameSession") as RunSession
	session.save_enabled = false
	session.expedition_requested = true
	session.new_run()
	var room := await wait_room("atrio_1")
	check(room != null and session.expedition != null, "expedition starts in the atrium")
	if room == null:
		quit(1)
		return
	var player := get_first_node_in_group("player")
	check(session.expedition.neighbors("atrio_1", []).has("osario"), "first room offers the Ossuary branch")
	check(not session.expedition.neighbors("cripta_2", []).has("cisterna"), "Cistern seal requires the Ember Mask")
	for frame in range(4):
		await process_frame
	player.global_position = Vector2(360, 224)
	await press_key(KEY_R)
	room = await wait_room("osario")
	check(room != null, "a real passage branches into the Ossuary")
	if room == null:
		quit(1)
		return
	player = get_first_node_in_group("player")
	for frame in range(4):
		await process_frame
	player.global_position = Vector2(78, 224)
	await press_key(KEY_R)
	room = await wait_room("atrio_1")
	check(room != null, "the Ossuary passage works in reverse")
	if room == null:
		quit(1)
		return
	player = get_first_node_in_group("player")
	var blade := load("res://Items/Weapons/Copper_Sword_test.tres") as WeaponData
	var mace := load("res://Items/Weapons/Crypt_Mace.tres") as WeaponData
	player.inventory.equip_weapon(0, mace)
	player.inventory.equip_weapon(1, mace)
	var drop := preload("res://Scenes/Items/ItemPickup.tscn").instantiate() as ItemPickup
	drop.item_data = blade
	drop.position = Vector2(156, 217)
	room.add_child(drop)
	drop.player_in_range = player.inventory
	for frame in range(4):
		await process_frame
	check(drop.pick_up() == PlayerInventory.PickupStatus.PENDING and paused, "a full inventory opens a comparison")
	check(player.inventory.get_weapon(0) == mace and player.inventory.get_weapon(1) == mace, "comparison does not equip before choosing")
	for control in room.find_children("*", "Button", true, false):
		if control.text.begins_with("Cambiar"):
			control.pressed.emit()
			break
	for frame in range(5):
		await process_frame
	check(not paused and player.inventory.get_weapon(0) == blade and drop.item_data == mace, "chosen slot changes and replaced gear stays in the room")
	drop.player_in_range = null # Clear the simulated pickup range before using real keyboard input.
	player.inventory.equip_weapon(0, mace)
	player.inventory.equip_weapon(1, null)
	session.mark_collected("atrio_1/copper_sword")
	player.respawn_at(room.get_node("Exit").global_position + Vector2(0, 16))
	for frame in range(4):
		await physics_frame
	check(current_scene == room and session.can_pause(), "walking into a campaign-style door does not force travel in expedition")
	await press_key(KEY_R)
	room = await wait_room("atrio_2")
	check(room != null, "interacting with the open door reaches the second room")
	if room == null:
		quit(1)
		return
	player = get_first_node_in_group("player")
	check(player.inventory.to_state().weapons.has("crypt_mace"), "gear travels between rooms")
	player.global_position = Vector2(18, 224)
	for frame in range(4):
		await physics_frame
	check(current_scene == room and session.can_pause(), "walking into the return door does not force travel")
	await press_key(KEY_R)
	room = await wait_room("atrio_1")
	check(room != null, "physical return door goes backwards")
	check(get_nodes_in_group(ItemPickup.GROUP).any(func(pickup): return pickup.unique_id.is_empty() and pickup.item_data == mace), "replaced equipment persists when backtracking")
	if room == null:
		quit(1)
		return
	player = get_first_node_in_group("player")
	session.travel("atrio_2", "from_atrio_1", player)
	room = await wait_room("atrio_2")
	if room == null:
		quit(1)
		return
	player = get_first_node_in_group("player")
	session.travel("atrio_3", "from_atrio_2", player)
	room = await wait_room("atrio_3")
	check(room != null, "third atrium can be reached after backtracking")
	if room == null:
		quit(1)
		return
	player = get_first_node_in_group("player")
	for frame in range(4):
		await process_frame
	player.global_position = room.potion.global_position
	await press_key(KEY_M)
	check(room.expedition_map.visible, "map opens with its keyboard shortcut")
	await press_key(KEY_R)
	check(session.expedition.bag.size() == 1, "interact picks up the myrrh potion")
	player.health.set_current(40.0)
	await press_key(KEY_H)
	check(session.expedition.bag.is_empty() and is_equal_approx(player.health.current, 75.0), "myrrh is consumed and restores up to 35 health")
	session.expedition.bag.append(Expedition.MYRRH)
	session.travel("cripta_1", "from_atrio_3", player)
	room = await wait_room("cripta_1")
	if room == null:
		quit(1)
		return
	player = get_first_node_in_group("player")
	session.travel("cripta_2", "from_cripta_1", player)
	room = await wait_room("cripta_2")
	if room == null:
		quit(1)
		return
	player = get_first_node_in_group("player")
	for frame in range(4):
		await process_frame
	player.respawn_at(Vector2(700, 224))
	await press_key(KEY_M)
	var cistern_hint: Label
	for door: Area2D in room.passage_doors:
		if door.target_room == "cisterna":
			cistern_hint = door.get_node("Glyph") as Label
			break
	var cistern_reason: String = session.expedition.passage_block_reason("cripta_2", "cisterna", [])
	check(room.expedition_map.visible and cistern_reason.contains("Máscara de Ascua")
		and session.expedition.connections("cripta_2").has("cisterna")
		and not session.expedition.neighbors("cripta_2", []).has("cisterna"), "the graph marks the Cistern crossing sealed and identifies the Ember Mask")
	check(cistern_hint != null and cistern_hint.text.contains("[R]") and cistern_hint.text.contains("◆"), "the nearby Cistern door shows R and a seal mark")
	await press_key(KEY_R)
	check(current_scene == room and session.can_pause(), "the Cistern door stays closed without its mask")
	var feedback := room.get("door_feedback") as Label
	check(feedback != null and feedback.is_visible_in_tree() and feedback.text == cistern_reason,
		"R at the sealed Cistern displays the same Ember Mask requirement")
	player.inventory.add_or_swap_mask(load("res://Items/Masks/Mask_Ember.tres"))
	await process_frame
	await process_frame
	var map_masks: Array = room.expedition_map.masks
	check(map_masks.has("mask_ember") and session.expedition.neighbors("cripta_2", map_masks).has("cisterna")
		and session.expedition.passage_block_reason("cripta_2", "cisterna", map_masks).is_empty(), "the map receives the mask and its graph opens the Cistern without leaving the room")
	check(cistern_hint != null and cistern_hint.text == "[R]" and feedback != null and not feedback.visible,
		"the Cistern prompt loses the seal mark and clears outdated feedback")
	await press_key(KEY_R)
	room = await wait_room("cisterna")
	check(room != null, "the Ember Mask opens the physical Cistern door")
	if room == null:
		quit(1)
		return
	player = get_first_node_in_group("player")
	check(player.global_position.distance_to(room.get_spawn_position("passage_2")) < 4.0, "the Cistern door arrives at its passage spawn")
	for frame in range(4):
		await process_frame
	player.global_position = Vector2(974, 224)
	await press_key(KEY_R)
	room = await wait_room("cripta_4")
	check(room != null, "the Cistern reconnects to the deep crypt")
	if room == null:
		quit(1)
		return
	player = get_first_node_in_group("player")
	session.activate_checkpoint(room, player, "start")
	player.health.take_damage(9999)
	room = await wait_room("atrio_1")
	check(room != null, "death returns to the first room despite a brazier")
	if room:
		player = get_first_node_in_group("player")
		check(not player.inventory.to_state().weapons.has("crypt_mace"), "death removes acquired weapons")
		check(session.collected.is_empty() and session.expedition.bag.is_empty() and session.expedition.breadcrumb == ["atrio_1"], "death clears loot and travel history")
		check(is_equal_approx(player.health.current, player.health.max_health), "new attempt starts alive")
		var fresh := session.expedition
		check(fresh.loose_items.is_empty(), "death also removes discarded gear on the floor")
		check(fresh.neighbors("osario", []).has("desague") and fresh.neighbors("desague", []).has("cripta_3"), "the lower drain route reconnects to the crypt")
		check(fresh.neighbors("atrio_2", []).has("torre") and fresh.neighbors("torre", []).has("atrio_3"), "the upper tower route reconnects to the atrium")
	quit(1 if failures else 0)
