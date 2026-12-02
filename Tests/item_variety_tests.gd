extends SceneTree
## Verify new stable IDs, tradeoffs and independent game-world equipment.
var checks:=0
var failures:=0

# Run resource checks without creating a campaign or writing a save slot.
func _initialize() -> void:
	call_deferred("_run")

# Count assertions so missing catalog entries do not mask the remaining contracts.
func check(condition:bool,label:String)->void:
	checks+=1
	if not condition:failures+=1
	print("%s %s" % ["ok" if condition else "FAIL",label])

# Pin numerical balance, old mask compatibility and all new artwork paths.
func _run()->void:
	for id in ["vigil_blade","crusader_axe","mask_pilgrim","mask_penitent"]:
		check(ItemCatalog.has_item(id),"stable catalog ID "+id)
		if not ItemCatalog.has_item(id):continue
		var item=ItemCatalog.get_item(id)
		check(item.id==id and item.icon!=null and item.world_texture!=null,"HUD/world assets "+id)
	var dagger=ItemCatalog.get_item("vigil_blade") as WeaponData
	var axe=ItemCatalog.get_item("crusader_axe") as WeaponData
	if dagger and axe:
		check(dagger.base_damage==16 and dagger.reach==38 and is_equal_approx(dagger.attack_cooldown,.30),"short blade speed/range tradeoff")
		check(axe.base_damage==28 and axe.reach==48 and is_equal_approx(axe.attack_cooldown,.60),"axe sits between starter sword and crypt mace")
		for weapon in [dagger,axe]:
			check(weapon.startup+weapon.active_time+weapon.recovery<=weapon.attack_cooldown+.001,"full attack fits cooldown "+weapon.id)
			check(weapon.equipped_texture!=null and weapon.equipped_texture.get_size()==Vector2(64,32),"independent held weapon "+weapon.id)
	var pilgrim=ItemCatalog.get_item("mask_pilgrim") as MaskData
	var penitent=ItemCatalog.get_item("mask_penitent") as MaskData
	if pilgrim and penitent:
		check(is_equal_approx(pilgrim.damage_taken_multiplier(),.90) and pilgrim.weapon_damage_multiplier()==1,"pilgrim defense without free offense")
		check(is_equal_approx(penitent.weapon_damage_multiplier(),1.18) and is_equal_approx(penitent.damage_taken_multiplier(),1.15),"penitent modest offense pays incoming damage")
		check(pilgrim.swap_cooldown<1 and penitent.swap_cooldown<1,"new stances exchange protection/power for faster swaps")
	var vow=ItemCatalog.get_item("mask_vow") as MaskData
	var ember=ItemCatalog.get_item("mask_ember") as MaskData
	check(is_equal_approx(vow.damage_taken_multiplier(),.8) and vow.weapon_damage_multiplier()==1,"old Vow remains unchanged")
	check(ember.damage_taken_multiplier()==1 and is_equal_approx(ember.weapon_damage_multiplier(),1.25),"old Ember remains unchanged")
	print("== %d checks, %d failures ==" % [checks,failures])
	quit(1 if failures else 0)
