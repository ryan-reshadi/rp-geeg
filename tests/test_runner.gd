extends Node3D

## Headless checks for the systems the game is built on. Exits non-zero when anything
## fails so the verification script can gate a commit.

var checks := 0
var failures := 0
var _encounter_cleared := false
var _mission_started_id := ""


func _ready() -> void:
	await get_tree().process_frame
	_test_content()
	_test_gear()
	_test_stats()
	_test_status()
	await _test_combat()
	await _test_mission_flow()
	await _test_supers()
	_test_shipping_spine()
	_test_save()
	_test_camera()
	print("TESTS: %d checks, %d failures" % [checks, failures])
	await get_tree().process_frame
	get_tree().quit(0 if failures == 0 else 1)


func check(condition: bool, label: String) -> void:
	checks += 1
	if condition:
		return
	failures += 1
	printerr("FAIL: %s" % label)


func _test_content() -> void:
	check(ContentDB.all_classes().size() == 3, "three classes exist")
	check(ContentDB.subclasses.size() == 9, "nine subclasses exist")
	for class_def in ContentDB.all_classes():
		var subclasses := ContentDB.subclasses_for_class(class_def.id)
		check(subclasses.size() == 3, "three elements for %s" % class_def.id)
		var ability_ids := {}
		for subclass in subclasses:
			ability_ids[subclass.super_id] = true
			check(subclass.aspects.size() == 3, "%s has three aspects" % subclass.id)
			check(subclass.melee_name != "", "%s has a charged melee" % subclass.id)
			check(subclass.grenade_name != "", "%s has a grenade" % subclass.id)
			check(subclass.super_style in ["roaming", "immediate"], "%s super style" % subclass.id)
			check(subclass.class_id == class_def.id, "%s class link" % subclass.id)
		check(ability_ids.size() == 3, "%s has three distinct supers" % class_def.id)
	for element in Elements.all():
		check(ContentDB.fragments_for_element(element).size() == 3, "three fragments per element")
	check(Elements.multiplier(Elements.ICE, Elements.FIRE) == 2.0, "ice counters fire")
	check(Elements.multiplier(Elements.FIRE, Elements.FIRE) < 1.0, "matching element is resisted")


func _test_gear() -> void:
	var profile := PlayerProfile.new()
	profile.class_id = "rogue"
	profile.subclass_id = "rogue_ice"
	profile.ensure_valid()
	GearDB.starter_loadout(profile)
	check(profile.inventory.equipped_items().size() == 6, "starter loadout fills six slots")
	check(profile.power_level() >= 1.0, "power level is tracked")
	var primary := profile.inventory.equipped_in("primary")
	check(primary != null and primary.definition() is WeaponDef, "primary slot holds a weapon")
	var secondary := profile.inventory.equipped_in("secondary")
	check(secondary != null and secondary.definition() is WeaponDef, "secondary slot holds a weapon")
	if primary != null:
		var weapon := primary.definition() as WeaponDef
		check(weapon.class_id == "rogue", "primary weapon matches the class")
		check(weapon.reach > 0.0 and weapon.arc > 0.0, "weapon has range and arc stats")
	var exotic := GearDB.exotic_for("mage")
	check(exotic != null and exotic.rarity == 4, "exotics roll at exotic rarity")
	check(GearDB.weapons_for("tank", "primary").size() >= 3, "tank has three primary families")
	check(GearDB.armor_for("mage").size() == 12, "three four-piece sets per mage")

	var perk_profile := PlayerProfile.new()
	perk_profile.class_id = "rogue"
	perk_profile.subclass_id = "rogue_ice"
	perk_profile.ensure_valid()
	var exotic_blades := GearDB.make_weapon("whisperstep_blades", 20, 4)
	perk_profile.inventory.add(exotic_blades)
	perk_profile.inventory.equip(exotic_blades)
	var perk_stats := PlayerStats.build(perk_profile)
	check(perk_stats.mod("backstab_freeze") > 0.0, "exotic weapon perks feed stats")


func _test_stats() -> void:
	var bare := PlayerProfile.new()
	bare.class_id = "tank"
	bare.subclass_id = "tank_ice"
	bare.ensure_valid()
	var before := PlayerStats.build(bare)
	GearDB.starter_loadout(bare)
	var after := PlayerStats.build(bare)
	check(after.max_health() > before.max_health(), "armor raises max health")
	check(after.damage_resist() >= before.damage_resist(), "armor raises resistance")

	var fire := PlayerProfile.new()
	fire.class_id = "mage"
	fire.subclass_id = "mage_fire"
	fire.ensure_valid()
	var fire_stats := PlayerStats.build(fire)
	fire.subclass_id = "mage_lightning"
	fire.ensure_valid()
	var arc_stats := PlayerStats.build(fire)
	check(str(fire_stats.modifiers) != str(arc_stats.modifiers), "changing subclass changes modifiers")

	var aspect_profile := PlayerProfile.new()
	aspect_profile.class_id = "rogue"
	aspect_profile.subclass_id = "rogue_lightning"
	aspect_profile.ensure_valid()
	aspect_profile.aspects = ["arc_runner"]
	var with_aspect := PlayerStats.build(aspect_profile)
	check(with_aspect.move_speed_mult() > 1.0, "aspects feed derived stats")


func _test_status() -> void:
	var target := Node3D.new()
	add_child(target)
	var health := Health.new()
	health.name = "Health"
	target.add_child(health)
	health.setup(400.0, 0.0, Elements.NONE)
	var status := StatusContainer.new()
	status.name = "Status"
	target.add_child(status)
	status.apply_buildup(Elements.FIRE, 110.0)
	check(health.current < 400.0, "ignite deals burst damage")
	status.apply_buildup(Elements.ICE, 110.0)
	check(status.frozen, "ice buildup freezes at the threshold")
	var frozen_damage := health.current
	status.on_hit(DamageInfo.make(10.0, Elements.NONE, self))
	check(health.current < frozen_damage, "hitting a frozen target shatters it")
	check(not status.frozen, "shatter clears freeze")

	var shielded := Health.new()
	add_child(shielded)
	shielded.setup(100.0, 100.0, Elements.FIRE)
	var counter_damage := shielded.apply(DamageInfo.make(20.0, Elements.ICE, null))
	check(counter_damage > 20.0, "countering an elemental shield deals bonus damage")


func _test_combat() -> void:
	var parent := Node3D.new()
	parent.name = "CombatTest"
	add_child(parent)
	var enemy := Enemy.new()
	enemy.setup(ContentDB.get_enemy("husk"), 1.0)
	parent.add_child(enemy)
	enemy.global_position = Vector3(0, 0, -1.5)
	var other := Enemy.new()
	other.setup(ContentDB.get_enemy("stalker"), 1.0)
	parent.add_child(other)
	other.global_position = Vector3(0, 0, 20.0)
	await get_tree().physics_frame

	check(Combat.living_enemies(get_tree()).size() >= 2, "enemies join the enemy group")
	var in_cone := Combat.enemies_in_cone(get_tree(), Vector3.ZERO, Vector3.FORWARD, 3.0, 90.0)
	check(in_cone.has(enemy), "cone targeting finds the enemy in front")
	check(not in_cone.has(other), "cone targeting skips the enemy behind")

	var starting := enemy.health.current
	Combat.damage_targets([enemy], 25.0, Elements.FIRE, self, 110.0)
	check(enemy.health.current < starting, "damage lands")
	check(enemy.status.frozen == false, "fire does not freeze")
	enemy.queue_free()
	other.queue_free()


func _mark_cleared(_encounter_id: String) -> void:
	_encounter_cleared = true


func _test_mission_flow() -> void:
	var arena := Node3D.new()
	add_child(arena)
	LevelBuilder.build_mission_arena(arena, ContentDB.get_mission("cinder_vault"))
	check(arena.get_child_count() > 10, "arena builds geometry")

	var director := SpawnDirector.new()
	add_child(director)
	director.encounter_cleared.connect(_mark_cleared)
	director.begin({"id": "test", "waves": [["husk"], ["husk", "husk"]]}, Vector3.ZERO, 20.0, 10)
	await get_tree().physics_frame
	check(director.alive.size() == 1, "first wave spawns")

	for enemy in director.alive.duplicate():
		enemy.health.apply(DamageInfo.make(9999.0, Elements.NONE, self, "debug"))
	await get_tree().physics_frame
	await get_tree().physics_frame
	check(director.alive.size() >= 2, "second wave spawns after the first is cleared")

	for enemy in director.alive.duplicate():
		enemy.health.apply(DamageInfo.make(9999.0, Elements.NONE, self, "debug"))
	await get_tree().physics_frame
	await get_tree().physics_frame
	check(_encounter_cleared, "encounter reports cleared")
	director.queue_free()
	arena.queue_free()

	var boss := Boss.new()
	boss.setup(ContentDB.get_enemy("vault_warden"), 1.0)
	add_child(boss)
	boss.global_position = Vector3(0, 1.0, 6.0)
	await get_tree().physics_frame
	check(boss.phase == 1, "boss starts in phase one")
	boss.health.shield = 0.0
	boss.health.apply(DamageInfo.make(boss.health.max_health * 0.6, Elements.ICE, self, "test"))
	await get_tree().physics_frame
	check(boss.phase == 2, "boss enters phase two below half health")
	boss.queue_free()
	await get_tree().physics_frame


func _test_supers() -> void:
	GameState.profile.class_id = "mage"
	GameState.profile.subclass_id = "mage_fire"
	GameState.profile.ensure_valid()
	var player := Player.new()
	player.name = "TestPlayer"
	player.set_spawn_point(Vector3(0, 1.0, 0))
	add_child(player)
	await get_tree().physics_frame
	check(player.stats != null and player.health.max_health > 0.0, "player builds with stats")
	check(player.camera_rig != null and player.camera_rig.camera != null, "camera rig exists")

	for subclass_id in ContentDB.subclasses.keys():
		var subclass := ContentDB.get_subclass(subclass_id)
		if subclass == null:
			continue
		var path := str(AbilityManager.SUPER_SCRIPTS.get(subclass.super_id, ""))
		check(path != "", "%s super script is mapped" % subclass.id)
		var script := load(path) as Script
		check(script != null, "%s super script loads" % subclass.id)
		if script == null:
			continue
		var super_node := script.new() as SuperBase
		add_child(super_node)
		super_node.duration = subclass.super_duration
		super_node.activate(player)
		await get_tree().physics_frame
		check(super_node.active, "%s super activates" % subclass.super_id)
		super_node.finish()
		await get_tree().physics_frame
	check(player.hover == false, "hover state resets after supers end")
	player.queue_free()


func _on_mission_started(mission_id: String) -> void:
	_mission_started_id = mission_id


func _test_shipping_spine() -> void:
	for bus_name in ["Music", "SFX", "UI"]:
		check(AudioServer.get_bus_index(bus_name) >= 0, "audio bus %s exists" % bus_name)
	check(Audio.has_stream("hit") and Audio.has_stream("heavy"), "impact sounds are synthesized")
	check(Audio.has_stream("music_hub") and Audio.has_stream("music_mission"), "music tracks are synthesized")
	var hit_stream := Audio._streams.get("hit") as AudioStreamWAV
	check(hit_stream != null and hit_stream.data.size() > 0, "hit stream carries samples")

	var settings := GameState.settings()
	for key in ["music_volume", "sfx_volume", "reduce_motion", "hit_flash", "stick_sensitivity", "bindings"]:
		check(settings.has(key), "settings has %s" % key)

	for entry in GameInput.REBIND_ACTIONS:
		check(InputMap.has_action(str(entry[0])), "action %s is registered" % entry[0])
	var pad_events := 0
	for event in InputMap.action_get_events("jump"):
		if event is InputEventJoypadButton:
			pad_events += 1
	check(pad_events > 0, "jump has a gamepad binding")
	for entry in GameInput.REBIND_ACTIONS:
		var action := str(entry[0])
		if GameInput.KEY_BINDINGS.has(action):
			var expected := OS.get_keycode_string(GameInput.KEY_BINDINGS[action][0])
			check(GameInput.describe_binding(action) == expected, "%s shows %s" % [action, expected])

	var original := GameInput.describe_binding("jump")
	var rebind := InputEventKey.new()
	rebind.physical_keycode = KEY_G
	GameInput.set_binding("jump", rebind)
	check(GameInput.describe_binding("jump") == "G", "rebinding replaces the key")
	var saved := {"jump": GameInput.serialize_binding(rebind)}
	GameInput.reset_to_defaults()
	check(GameInput.describe_binding("jump") == original, "reset restores defaults")
	GameInput.apply_overrides(saved)
	check(GameInput.describe_binding("jump") == "G", "saved binding applies at boot")
	GameInput.reset_to_defaults()

	settings["reduce_motion"] = true
	HitStop.request(0.2)
	check(is_equal_approx(Engine.time_scale, 1.0), "reduce motion disables hit-stop")
	var player := get_tree().get_first_node_in_group("player") as Player
	if player != null:
		player.camera_rig.shake_enabled = true
		player.camera_rig.shake(0.4)
		check(player.camera_rig.shake_strength == 0.0, "reduce motion disables shake")
	settings["reduce_motion"] = false

	var profile := PlayerProfile.new()
	profile.settings["bindings"] = {"jump": {"type": "key", "index": KEY_G}}
	var restored := PlayerProfile.from_dict(JSON.parse_string(JSON.stringify(profile.to_dict())))
	check(restored.settings.get("bindings", {}).has("jump"), "bindings survive a save round trip")

	check(Audio.current_track() == "hub", "the hub track is playing at boot")
	EventBus.mission_started.connect(_on_mission_started)
	GameState.start_mission("cinder_vault")
	check(_mission_started_id == "cinder_vault", "starting a mission announces it")
	check(Audio.current_track() == "mission", "starting a mission switches the music")
	GameState.mission_active = false
	GameState.current_mission_id = ""

	check(FileAccess.file_exists("res://export_presets.cfg"), "export preset exists")
	check(FileAccess.file_exists("res://tools/build_windows.sh"), "build script exists")


func _test_save() -> void:
	var profile := PlayerProfile.new()
	profile.class_id = "tank"
	profile.subclass_id = "tank_lightning"
	profile.aspects = ["grounded", "chain_wall"]
	GearDB.starter_loadout(profile)
	profile.shards = 123
	var data := profile.to_dict()
	var text := JSON.stringify(data)
	var parsed: Dictionary = JSON.parse_string(text)
	var restored := PlayerProfile.from_dict(parsed)
	check(restored.class_id == "tank", "save keeps class")
	check(restored.subclass_id == "tank_lightning", "save keeps subclass")
	check(restored.aspects.size() == 2, "save keeps aspects")
	check(restored.shards == 123, "save keeps currency")
	check(restored.inventory.items.size() == profile.inventory.items.size(), "save keeps inventory")
	check(absf(restored.power_level() - profile.power_level()) < 0.01, "save keeps power level")

	var migrated: Dictionary = SaveSystem._migrate({"class_id": "rogue"}, 1)
	check(migrated.has("fragments"), "schema 1 -> 2 migration adds fragments")
	check(migrated.has("inventory"), "schema 1 -> 2 migration adds inventory")


func _test_camera() -> void:
	var player := get_tree().get_first_node_in_group("player") as Player
	if player == null:
		check(false, "player exists for camera check")
		return
	player.camera_rig.set_first_person(true)
	check(player.camera_rig.first_person, "first person mode toggles")
	player.camera_rig.set_first_person(false)
	check(not player.camera_rig.first_person, "third person mode toggles")
