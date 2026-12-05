extends Node

## Drives the real game with the real renderer and saves frames so the visual surface
## can be inspected instead of assumed. Not shipped content: a development harness.

const OUT_DIR := "res://tools/render_frames"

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

	# --- hub ---------------------------------------------------------------
	_set_first_person(false)
	await _wait(0.4)
	await _capture("01_hub_third_person")
	_set_first_person(true)
	await _wait(0.4)
	await _capture("02_hub_first_person")
	_set_first_person(false)
	if OS.get_cmdline_user_args().has("--hub-only"):
		get_tree().quit(0)
		return

	# --- interface ---------------------------------------------------------
	await _screen("inventory", "03_ui_inventory")
	await _screen("subclass", "04_ui_subclass")
	await _screen("missions", "05_ui_missions")
	await _screen("vendor", "06_ui_vendor")
	await _screen("pause", "07_ui_pause")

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


func _screen(screen_name: String, label: String) -> void:
	hud.open_screen(screen_name)
	await _wait(0.45)
	await _capture(label)
	hud.close_screen()
	await _wait(0.15)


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
