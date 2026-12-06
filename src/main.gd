extends Node3D

## Entry scene. Owns the player and the HUD, swaps the hub and mission arenas, and
## forwards progression events.

var player: Player = null
var hud: HUD = null
var level_root: Node3D = null
var runner: MissionRunner = null
var current_mission: MissionDef = null
var _transitioning := false


func _ready() -> void:
	LevelBuilder.setup_environment(self)
	level_root = Node3D.new()
	level_root.name = "Level"
	add_child(level_root)

	player = Player.new()
	player.name = "Player"
	add_child(player)

	hud = HUD.new()
	hud.name = "HUD"
	add_child(hud)
	hud.setup(self, player)

	EventBus.enemy_died.connect(_on_enemy_died)
	EventBus.tutorial_changed.connect(_on_tutorial_changed)

	if GameState.profile != null:
		GameState.profile.ensure_valid()
	# The title screen owns the first frame; the world is built when a journey starts.
	if hud != null:
		hud.open_screen("start")
	else:
		show_hub()


## Leave the title screen and enter the Bastion with the current profile.
func begin_game() -> void:
	if GameState.profile != null:
		GameState.profile.ensure_valid()
	if player != null:
		player.refresh_stats()
		if player.stats != null:
			player.health.setup(player.stats.max_health())
		player.melee.refresh_weapon()
		player.rebuild_weapon_mesh()
	_charge_first_light_super()
	show_hub()


## First Light's super step is a cast, not a wait: the gauge is full whenever the
## step is open, so the player never has to farm it in the Bastion.
func _charge_first_light_super() -> void:
	if player != null and GameState.tutorial_super_pending():
		player.fill_super()


func _on_tutorial_changed(_step: String) -> void:
	_charge_first_light_super()


func get_player() -> Player:
	return player


func _reset_level() -> void:
	if runner != null and is_instance_valid(runner):
		runner.queue_free()
		runner = null
	for child in level_root.get_children():
		child.queue_free()


func show_hub() -> void:
	_reset_level()
	current_mission = null
	GameState.mission_active = false
	GameState.set_location("emberfall")
	LevelBuilder.build_hub(level_root, self)
	if player != null:
		player.global_position = Vector3(0, 1.6, 10)
		player.set_spawn_point(player.global_position)
		player.velocity = Vector3.ZERO
		player.is_dead = false
		player.refresh_stats()
	_charge_first_light_super()
	if hud != null:
		hud.set_mission(null)
		if hud.current_screen != "":
			hud.close_screen()
	EventBus.objective_changed.emit("Emberfall Bastion — E to talk or use the board · M for missions")
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func show_outpost() -> void:
	_reset_level()
	current_mission = null
	GameState.mission_active = false
	GameState.set_location("glassfall")
	LevelBuilder.build_outpost(level_root, self)
	if player != null:
		player.global_position = Vector3(0, 1.6, 9)
		player.set_spawn_point(player.global_position)
		player.velocity = Vector3.ZERO
		player.is_dead = false
		player.refresh_stats()
	if hud != null:
		hud.set_mission(null)
		if hud.current_screen != "":
			hud.close_screen()
	EventBus.objective_changed.emit("Glassfall Outpost — board, tide broker, waystone · M for missions")
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


## Travel between the Bastion and the Glassfall outpost. Missions always return
## to the destination they started from.
func travel_to(destination_id: String) -> void:
	if destination_id == "glassfall":
		if not GameState.tutorial_ready_to_deploy():
			EventBus.notify.emit("Finish First Light before crossing to Glassfall")
			return
		show_outpost()
	else:
		show_hub()


func start_mission(mission_id: String) -> void:
	var mission := ContentDB.get_mission(mission_id)
	if mission == null or player == null:
		return
	_reset_level()
	current_mission = mission
	LevelBuilder.build_mission_arena(level_root, mission)
	player.global_position = Vector3(0, 1.6, mission.arena_radius * 0.78)
	player.set_spawn_point(player.global_position)
	player.velocity = Vector3.ZERO
	player.is_dead = false
	player.health.setup(player.stats.max_health())
	player.refresh_stats()
	GameState.set_location(mission.destination_id)
	GameState.start_mission(mission_id)
	GameState.mark_tutorial("deploy")
	SaveSystem.save_game()

	runner = MissionRunner.new()
	runner.name = "MissionRunner"
	level_root.add_child(runner)
	runner.start(mission, player)
	runner.mission_finished.connect(_on_mission_finished)

	if hud != null:
		hud.set_mission(mission)
		if hud.current_screen != "":
			hud.close_screen()
	EventBus.notify.emit("Deployed: %s" % mission.display_name)
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func reset_training_range() -> void:
	if level_root == null:
		return
	var training := level_root.find_child("TrainingRange", true, false) as TrainingRange
	if training != null:
		training.reset_range()


func _on_mission_finished() -> void:
	if _transitioning:
		return
	_transitioning = true
	var destination := current_mission.destination_id if current_mission != null else "emberfall"
	await get_tree().create_timer(7.0).timeout
	_transitioning = false
	if is_inside_tree():
		if destination == "glassfall":
			show_outpost()
		else:
			show_hub()


func _on_enemy_died(_enemy: Node, xp: int) -> void:
	GameState.add_xp(xp)
	if player == null or not player.is_alive():
		return
	player.add_super(6.0)
	player.effects.on_enemy_killed()
