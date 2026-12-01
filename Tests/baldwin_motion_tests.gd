extends SceneTree
var failures := 0
func _initialize() -> void:
	call_deferred("run")
func check(ok: bool, message: String) -> void:
	print("ok " + message if ok else "FAIL " + message)
	if not ok: failures += 1
func run() -> void:
	SaveGame.directory = "user://tests_motion/"
	root.get_node("GameSession").save_enabled = false
	var world = load("res://Scenes/world.tscn").instantiate()
	root.add_child(world)
	await process_frame
	var p = world.get_node("CharacterBody2D")
	p.inventory.equip_weapon(0, null)
	p.inventory.equip_weapon(1, null)
	p.presentation.play_actor(&"Idle")
	check(p.sprite.animation == &"IdleUnarmed", "empty inventory selects relaxed unarmed idle")
	p.velocity.x = 180
	p._update_locomotion_visual()
	check(p.sprite.animation == &"RunUnarmed", "empty inventory uses free-arm run")
	if p.presentation.has_method("pose_airborne"):
		p.presentation.pose_airborne(-300.0, -380.0, 650.0)
		var rise = p.sprite.frame
		p.presentation.pose_airborne(0.0, -380.0, 650.0)
		var apex = p.sprite.frame
		p.presentation.pose_airborne(400.0, -380.0, 650.0)
		check(p.sprite.animation == &"JumpUnarmed" and rise < apex and apex < p.sprite.frame, "vertical velocity selects rise, apex and fall poses")
		check(is_zero_approx(p.sprite.speed_scale), "jump pose cannot outrun physics")
	else:
		check(false, "airborne poses track physics")
	var armed := Image.load_from_file(ProjectSettings.globalize_path("res://Sprites/Characters/Baldwin/Run.png"))
	var unarmed := Image.load_from_file(ProjectSettings.globalize_path("res://Sprites/Characters/Baldwin/RunUnarmed.png"))
	check(armed.get_data() != unarmed.get_data(), "unarmed run contains a distinct free-arm body pose")
	p.presentation.pose_airborne(600.0, -380.0, 650.0)
	var falling_frame: int = p.sprite.frame
	for i in 30:
		await process_frame
		p.presentation.pose_airborne(600.0, -380.0, 650.0)
	check(p.sprite.frame == falling_frame, "long fall stays in its physics-driven descent pose")
	p.inventory.equip_weapon(0, load("res://Items/Weapons/Copper_Sword_test.tres"))
	p.presentation.play_actor(&"Idle")
	check(p.sprite.animation == &"Idle" and p.presentation.weapon_sprite.visible, "equipping restores the armed idle and equipment layer")
	world.free()
	quit(1 if failures else 0)
