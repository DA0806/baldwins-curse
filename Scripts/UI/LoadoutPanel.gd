extends RefCounted

static func stats(item: ItemData) -> String:
	if item is WeaponData:
		var cadence := maxf(item.attack_cooldown, item.startup + item.active_time + item.recovery)
		return "%d daño · %d alcance · %.2f s entre ataques" % [item.base_damage, item.reach, cadence]
	if item is MaskData:
		return item.description
	return ""

static func open_for(session: Node, inventory: PlayerInventory, pickup: ItemPickup = null) -> void:
	if not session.can_pause():
		return
	var tree := session.get_tree()
	var layer := CanvasLayer.new()
	layer.layer = 30
	layer.process_mode = Node.PROCESS_MODE_ALWAYS
	tree.current_scene.add_child(layer)
	var panel := MenuPanel.new()
	layer.add_child(panel)
	tree.paused = true
	panel.closed.connect(func():
		layer.queue_free()
		await tree.process_frame
		await tree.process_frame
		tree.paused = false
	)
	if pickup:
		panel.add_title(pickup.item_data.name)
		panel.add_text(stats(pickup.item_data), 12, MenuPanel.MUTED)
		panel.add_button("Dejar en su sitio", panel.close)
		var choices: Array = inventory.weapons if pickup.item_data is WeaponData else inventory.carried_masks
		for index in choices.size():
			var item: ItemData = choices[index]
			panel.add_button("Cambiar «%s»" % item.name, func():
				if is_instance_valid(pickup) and not pickup.is_queued_for_deletion():
					var outcome := pickup.pick_up(index)
					if outcome == PlayerInventory.PickupStatus.SWAPPED:
						SoundBank.play(layer, &"pickup")
				panel.close()
			)
			panel.add_text(stats(item), 10, MenuPanel.MUTED)
		return
	panel.add_title("Inventario")
	for index in inventory.weapons.size():
		var weapon := inventory.get_weapon(index)
		if not weapon:
			panel.add_text("%d  Ranura vacía" % (index + 1), 11, MenuPanel.MUTED)
			continue
		panel.add_button("%s %d  %s" % ["◆" if index == inventory.active_weapon_slot else "◇", index + 1, weapon.name], func():
			inventory.active_weapon_slot = index
			panel.close()
		)
		panel.add_text(stats(weapon), 10, MenuPanel.MUTED)
	if inventory.carried_masks.is_empty():
		panel.add_text("Sin máscaras", 11, MenuPanel.MUTED)
	for index in inventory.carried_masks.size():
		var mask := inventory.carried_masks[index]
		var mask_button := panel.add_button("%s  %s" % ["◆" if index == inventory.active_mask_index else "◇", mask.name], func():
			inventory.select_mask(index)
			panel.close()
		)
		mask_button.disabled = index == inventory.active_mask_index or inventory.get_mask_cooldown_ratio() > 0.0
		panel.add_text(stats(mask), 10, MenuPanel.MUTED)
	panel.add_text("Mirra  %d" % session.expedition.bag.size(), 11)
	var back := panel.add_button("Volver", panel.close)
	panel._first_focus = back
