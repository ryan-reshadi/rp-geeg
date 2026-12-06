extends Node

## Drives the real game with the real renderer and saves frames so the visual surface
## can be inspected instead of assumed. Not shipped content: a development harness.

const OUT_DIR := "res://tools/render_frames"

## When each super looks its best after activation (roaming ticks and immediate stages).
const SUPER_DELAY := {
	"cinder_crown": 0.6,
	"arc_tempest": 0.75,
	"frost_chorus": 1.05,
	"molten_colossus": 1.0,
	"voltaic_bulwark": 0.9,
	"glacier_tomb": 1.45,
	"solar_waltz": 0.55,
	"tempest_step": 0.75,
	"shatterpoint": 0.5,
}

var main: Node3D = null
var player: Player = null
var hud: HUD = null
var shots := 0


func _ready() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT_DIR))
	main = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	await _wait(1.2)

	player = main.get("player") as Player
	hud = main.get("hud") as HUD
	if player == null or hud == null:
		printerr("RENDER_HARNESS: main scene did not expose player/hud")
		get_tree().quit(2)
		return

	# --- title and character creation --------------------------------------
	await _wait(0.6)
	await _capture("00_title")
	var start := hud.screens.get("start") as StartScreen
	if start != null:
		start.show_creation()
		await _wait(0.45)
		await _capture("00b_character_creation")
		start.show_title()
		await _wait(0.2)
	main.call("begin_game")
	await _wait(1.0)

	# --- hub ---------------------------------------------------------------
	_set_first_person(false)
	await _wait(0.4)
	await _capture("01_hub_third_person")
	_set_first_person(true)
	await _wait(0.4)
	await _capture("02_hub_first_person")
	_set_first_person(false)

	# --- hub services ------------------------------------------------------
	await _dialogue("mage_trainer", "02b_ui_dialogue")
	await _screen("vault", "02c_ui_vault")
	await _screen("map", "02d_ui_map")
	await _training_range("02e_training_range")
	if OS.get_cmdline_user_args().has("--hub-only"):
		get_tree().quit(0)
		return

	# --- every class and every super ---------------------------------------
	await _class_gallery()
	await _melee_gallery()

	# --- interface ---------------------------------------------------------
	await _screen("inventory", "03_ui_inventory")
	await _screen("subclass", "04_ui_subclass", true)
	await _screen("missions", "05_ui_missions")
	await _screen("vendor", "06_ui_vendor", true)
	await _screen("pause", "07_ui_pause", true)
	await _screen_scrolled("pause", "07b_ui_pause_controls", 820)
	await _inventory_gallery()

	# --- mission -----------------------------------------------------------
	main.start_mission("cinder_vault")
	await _wait(1.5)
	await _capture("08_mission_start")

	var enemies := Combat.living_enemies(get_tree())
	if not enemies.is_empty():
		player.global_position = enemies[0].global_position + Vector3(1.2, 0.2, 4.6)
		_face(enemies[0])
		await _wait(0.3)
		player.abilities.use_grenade()
		player.melee.try_attack(true)
		await _wait(0.12)
		await _capture("09_mission_combat")

	await _clear_encounters()
	await _wait(1.0)
	var boss := _find_boss()
	if boss != null:
		boss.global_position = Vector3(0, 1.0, 0)
		player.global_position = Vector3(2.0, 1.6, 10.0)
		_face(boss)
		await _wait(0.4)
	await _capture("10_boss_phase_one")

	if boss != null:
		boss.health.shield = 0.0
		boss.health.apply(DamageInfo.make(boss.health.max_health * 0.62, Elements.ICE, player, "render"))
		await _wait(0.35)
		boss.global_position = Vector3(0, 1.0, 0)
		player.global_position = Vector3(2.0, 1.6, 10.0)
		_face(boss)
		await _wait(0.25)
		await _capture("11_boss_phase_two")
	else:
		printerr("RENDER_HARNESS: boss did not spawn")

	# --- Glassfall ----------------------------------------------------------
	GameState.profile.marks = maxi(GameState.profile.marks, 450)
	GameState.profile.reputation["glassfall"] = maxi(GameState.reputation_for("glassfall"), 500)
	main.call("show_outpost")
	await _wait(4.2)
	await _capture("40_glassfall_outpost")
	hud.open_screen("tide_vendor")
	await _wait(0.5)
	await _capture("41_tide_vendor")
	hud.close_screen()
	await _wait(0.2)
	hud.open_screen("map")
	await _wait(0.5)
	await _capture("42_glassfall_map")
	hud.close_screen()
	await _wait(0.2)

	main.start_mission("storms_eye")
	await _wait(1.5)
	await _capture("43_glassfall_start")
	var tide_enemies := Combat.living_enemies(get_tree())
	if not tide_enemies.is_empty():
		player.global_position = tide_enemies[0].global_position + Vector3(1.4, 0.2, 4.6)
		_face(tide_enemies[0])
		await _wait(0.3)
		player.abilities.use_grenade()
		player.melee.try_attack(true)
		await _wait(0.12)
		await _capture("44_glassfall_combat")

	await _clear_encounters()
	await _wait(1.0)
	var tide_boss := _find_boss()
	if tide_boss != null:
		tide_boss.global_position = Vector3(0, 1.0, 0)
		player.global_position = Vector3(3.0, 1.6, 5.0)
		_face(tide_boss)
		await _wait(0.4)
		await _capture("45_glassfall_boss")
		tide_boss.health.shield = 0.0
		tide_boss.health.apply(DamageInfo.make(tide_boss.health.max_health * 0.62, Elements.ICE, player, "render"))
		await _wait(0.35)
		tide_boss.global_position = Vector3(0, 1.0, 0)
		player.global_position = Vector3(3.0, 1.6, 5.0)
		_face(tide_boss)
		await _wait(0.25)
		await _capture("46_glassfall_boss_phase_two")
	else:
		printerr("RENDER_HARNESS: Glassfall boss did not spawn")

	print("RENDER_HARNESS: %d frames captured" % shots)
	await _wait(0.2)
	get_tree().quit(0)


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout


func _capture(label: String) -> void:
	await RenderingServer.frame_post_draw
	var image := get_viewport().get_texture().get_image()
	var path := "%s/%s.png" % [OUT_DIR, label]
	var error := image.save_png(path)
	if error != OK:
		printerr("RENDER_HARNESS: could not save %s (%d)" % [path, error])
		return
	shots += 1
	print("CAPTURED %s %dx%d" % [path, image.get_width(), image.get_height()])


func _screen(screen_name: String, label: String, nudge_focus: bool = false) -> void:
	hud.open_screen(screen_name)
	await _wait(0.45)
	if nudge_focus:
		_push_ui("ui_down")
		await _wait(0.25)
	await _capture(label)
	hud.close_screen()
	await _wait(0.15)


func _push_ui(action: String) -> void:
	var press := InputEventAction.new()
	press.action = action
	press.pressed = true
	get_viewport().push_input(press)
	var release := InputEventAction.new()
	release.action = action
	release.pressed = false
	get_viewport().push_input(release)


func _dialogue(conversation_id: String, label: String) -> void:
	hud.open_dialogue(conversation_id)
	await _wait(0.4)
	var screen := hud.screens.get("dialogue") as DialogueScreen
	if screen != null:
		var conversation := DialogueDB.get_conversation(conversation_id)
		var lines: Array = conversation.get("lines", [])
		for _index in range(maxi(lines.size() - 1, 0)):
			screen.call("_advance")
		await _wait(0.3)
	await _capture(label)
	hud.close_screen()
	await _wait(0.15)


func _training_range(label: String) -> void:
	# First person keeps the camera out of the vendor stall behind the approach.
	_set_first_person(true)
	player.global_position = Vector3(9.0, 1.6, 8.8)
	player.velocity = Vector3.ZERO
	player.yaw = PI
	player.pitch = -0.05
	player.rotation.y = player.yaw
	player.camera_rig.set_pitch(player.pitch)
	await _wait(0.8)
	await _capture(label)
	player.global_position = Vector3(0, 1.6, 10)
	player.velocity = Vector3.ZERO
	player.yaw = 0.0
	player.rotation.y = 0.0
	_set_first_person(false)
	await _wait(0.2)


func _screen_scrolled(screen_name: String, label: String, offset: int) -> void:
	hud.open_screen(screen_name)
	await _wait(0.45)
	var screen := hud.screens.get(screen_name) as UIScreen
	if screen != null and screen.scroll != null:
		screen.scroll.scroll_vertical = offset
	await _wait(0.35)
	await _capture(label)
	hud.close_screen()
	await _wait(0.15)


## Loadout, compare and the two focus actions, plus a weapon swap the mission frames inherit.
func _inventory_gallery() -> void:
	var profile := GameState.profile
	profile.shards = maxi(profile.shards, 3000)
	var power := maxi(roundi(profile.power_level()) - 1, 2)
	var spare := GearDB.make_weapon("rimebound_chakram", power, 3)
	profile.inventory.add(spare)
	var spare_armor := GearDB.make_armor("mage_stormweave_chest", power, 3)
	profile.inventory.add(spare_armor)
	hud.open_screen("inventory")
	await _wait(0.5)
	await _capture("12_inventory_equipped")
	var screen := hud.screens.get("inventory") as InventoryScreen
	if screen != null:
		screen.select_item(spare)
		await _wait(0.35)
		await _capture("13_inventory_compare")
		screen.select_item(spare_armor)
		await _wait(0.35)
		await _capture("13b_inventory_compare_armor")
		screen.select_item(spare)
		await _wait(0.2)
		screen.focus_equip()
		await _wait(0.25)
		await _capture("14_inventory_equip_focus")
		screen.select_item(spare)
		await _wait(0.2)
		screen.focus_infuse()
		await _wait(0.25)
		await _capture("15_inventory_infuse_focus")
		if GameState.profile.equip_item(spare):
			player.refresh_stats()
			player.rebuild_weapon_mesh()
	hud.close_screen()
	await _wait(0.2)


## Mid-swing frames for four different families, so the poses and shapes can be judged.
func _melee_gallery() -> void:
	# The class-gallery dummies stand where the melee camera will sit.
	_clear_gallery()
	await _wait(0.15)
	_spawn_melee_dummies()
	await _melee_shot("tank", "tank_fire", "bulwark_greatsword", "47_melee_greatsword", 0.30, false)
	await _melee_shot("rogue", "rogue_fire", "whisper_daggers", "48_melee_daggers", 0.12, false)
	await _melee_shot("tank", "tank_fire", "tidecallers_trident", "49_melee_trident", 0.34, false)
	await _melee_shot("mage", "mage_fire", "rimebound_chakram", "50_melee_chakram_spin", 0.26, true)
	_clear_gallery()
	await _set_subclass("mage", "mage_fire")


func _melee_shot(
	class_id: String, subclass_id: String, weapon_id: String, label: String, wait: float, spin: bool
) -> void:
	await _set_subclass(class_id, subclass_id)
	player.melee.cancel()
	var profile := GameState.profile
	var item: ItemInstance = null
	for candidate in profile.inventory.items:
		if candidate.def_id == weapon_id:
			item = candidate
			break
	if item == null:
		item = GearDB.make_weapon(weapon_id, 12, 0)
		profile.inventory.add(item)
	if profile.equip_item(item):
		player.refresh_stats()
		player.melee.refresh_weapon()
		player.rebuild_weapon_mesh()
	# Open hall centre, facing the dais: the camera has clear air behind the player.
	player.global_position = Vector3(0, 1.6, 0)
	player.velocity = Vector3.ZERO
	player.yaw = 0.0
	player.pitch = -0.1
	player.rotation.y = 0.0
	player.camera_rig.set_pitch(-0.1)
	player.model.visible = true
	if spin:
		player.melee.combo_index = 1
		player.melee._combo_window = 1.0
	player.melee.try_attack(false)
	await _wait(wait)
	await _capture(label)
	player.melee.cancel()
	await _wait(0.25)


func _class_gallery() -> void:
	_spawn_dummies()
	await _set_subclass("tank", "tank_fire")
	await _wait(0.35)
	await _capture("20_tank_body")
	await _set_subclass("rogue", "rogue_fire")
	await _wait(0.35)
	await _capture("21_rogue_body")

	var index := 30
	for class_id in ["mage", "tank", "rogue"]:
		for subclass in ContentDB.subclasses_for_class(class_id):
			await _set_subclass(class_id, subclass.id)
			player.super_meter = 100.0
			player.abilities.use_super()
			await _wait(float(SUPER_DELAY.get(subclass.super_id, 0.6)))
			await _capture("%02d_super_%s" % [index, subclass.super_id])
			index += 1
			_finish_super()
			await _wait(0.25)

	_clear_gallery()
	await _set_subclass("mage", "mage_fire")
	await _wait(0.3)


func _set_subclass(class_id: String, subclass_id: String) -> void:
	_finish_super()
	if GameState.profile == null:
		return
	GameState.profile.class_id = class_id
	GameState.profile.subclass_id = subclass_id
	GameState.profile.aspects.clear()
	GameState.profile.fragments.clear()
	GameState.profile.ensure_valid()
	# Give the gallery a class weapon even if this save never bought one.
	if GameState.profile.inventory.best_item_for("primary", class_id) == null:
		var primaries := GearDB.weapons_for(class_id, "primary")
		if not primaries.is_empty():
			GameState.profile.inventory.add(GearDB.make_weapon(primaries[0].id, 4, 0))
	if GameState.profile.inventory.best_item_for("secondary", class_id) == null:
		var secondaries := GearDB.weapons_for(class_id, "secondary")
		if not secondaries.is_empty():
			GameState.profile.inventory.add(GearDB.make_weapon(secondaries[0].id, 4, 0))
	GameState.profile.inventory.autoequip(class_id)
	player.refresh_stats()
	player.rebuild_weapon_mesh()
	player.hover = false
	player.speed_bonus = 0.0
	player.stealth = 0.0
	player.super_meter = 100.0
	player.i_frames = 4.0
	player.global_position = Vector3(0, 1.6, 8.5)
	player.velocity = Vector3.ZERO
	player.yaw = 0.0
	player.pitch = -0.1
	player.rotation.y = 0.0
	player.camera_rig.set_pitch(-0.1)
	_set_first_person(false)
	player.model.visible = true
	await _wait(0.2)


func _finish_super() -> void:
	var active := player.abilities.active_super
	if active != null and is_instance_valid(active) and active.active:
		active.finish()


func _spawn_dummies() -> void:
	var base := ContentDB.get_enemy("husk")
	if base == null:
		return
	var def := base.duplicate() as EnemyDef
	# Immobile, unkillable targets so all nine supers have something to hit.
	def.health = 999999.0
	def.speed = 0.0
	def.poise = 999999.0
	def.shield = 0.0
	def.damage = 0.0
	for offset in [
		Vector3(0, 0, 3.6), Vector3(-2.6, 0, 4.8), Vector3(2.6, 0, 4.8),
		Vector3(-1.2, 0, 6.4), Vector3(1.2, 0, 6.4),
	]:
		var dummy := Enemy.new()
		dummy.setup(def, 1.0)
		player.get_parent().add_child(dummy)
		dummy.global_position = offset
		dummy.set_target(player)


func _spawn_melee_dummies() -> void:
	var base := ContentDB.get_enemy("husk")
	if base == null:
		return
	var def := base.duplicate() as EnemyDef
	def.health = 999999.0
	def.speed = 0.0
	def.poise = 999999.0
	def.shield = 0.0
	def.damage = 0.0
	for offset in [Vector3(0, 0, -2.2), Vector3(-2.4, 0, -3.4), Vector3(2.4, 0, -3.4)]:
		var dummy := Enemy.new()
		dummy.setup(def, 1.0)
		player.get_parent().add_child(dummy)
		dummy.global_position = offset
		dummy.set_target(player)


func _clear_gallery() -> void:
	for node in get_tree().get_nodes_in_group("enemies"):
		node.queue_free()
	for child in player.get_parent().get_children():
		# Supers leave unnamed static walls and frost floors behind; the gallery
		# must not carry them into later frames.
		if child is StaticBody3D:
			child.queue_free()
		elif child.name == "IceWall" or child.name == "FrostFloor":
			child.queue_free()


func _set_first_person(value: bool) -> void:
	player.first_person = value
	player.camera_rig.set_first_person(value)
	player.call("_apply_view_visibility")


func _face(target: Node3D) -> void:
	if player == null or target == null:
		return
	var to := target.global_position - player.global_position
	player.yaw = atan2(-to.x, -to.z)
	player.pitch = -0.12
	player.rotation.y = player.yaw
	player.camera_rig.set_pitch(player.pitch)


func _find_boss() -> Boss:
	for node in get_tree().get_nodes_in_group("boss"):
		return node as Boss
	return null


func _clear_encounters() -> void:
	for step in range(120):
		if _find_boss() != null:
			return
		var runner := main.get("runner") as MissionRunner
		if runner == null:
			return
		if runner.state == "boss":
			return
		var alive := Combat.living_enemies(get_tree())
		if alive.is_empty():
			await _wait(0.35)
			continue
		for enemy in alive:
			if enemy == null or not is_instance_valid(enemy):
				continue
			enemy.health.apply(DamageInfo.make(99999.0, Elements.NONE, player, "render"))
		await _wait(0.25)
