extends Node3D

## Headless checks for the systems the game is built on. Exits non-zero when anything
## fails so the verification script can gate a commit.

var checks := 0
var failures := 0
var _encounter_cleared := false
var _mission_started_id := ""
var _loot_events := 0


func _ready() -> void:
	await get_tree().process_frame
	_test_content()
	await _test_character_creation()
	await _test_v4_migration()
	await _test_start_boot()
	_test_movesets()
	_test_gear()
	_test_stats()
	_test_status()
	await _test_combat()
	await _test_mission_flow()
	await _test_supers()
	_test_shipping_spine()
	await _test_gear_progression()
	await _test_gear_in_combat()
	await _test_melee_shapes()
	await _test_focus_navigation()
	await _test_screen_focus()
	await _test_hub_increment()
	await _test_glassfall()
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


func _test_character_creation() -> void:
	var previous_profile := GameState.profile
	var previous_location := GameState.location
	var previous_save_path := SaveSystem.save_path
	var previous_loaded := SaveSystem.loaded_existing
	SaveSystem.save_path = "user://test_character_creation.json"
	SaveSystem.loaded_existing = true

	var basics := {"mage": "ashwood_staff", "tank": "recruits_greatsword", "rogue": "paired_shivs"}
	for class_id in basics.keys():
		var basic := GearDB.basic_weapon_for(class_id)
		check(basic != null and basic.id == basics[class_id], "a basic weapon exists for %s" % class_id)
		check(
			basic != null and basic.class_id == class_id and basic.slot == "primary" and basic.basic,
			"the %s basic weapon is class-locked and basic" % class_id
		)
		check(GearDB.weapons_for(class_id, "primary").find(basic) == -1, "basic weapons stay out of the loot pool")

	var full := PlayerProfile.new()
	full.class_id = "mage"
	full.subclass_id = "mage_fire"
	full.ensure_valid()
	GearDB.full_loadout(full)
	check(full.inventory.equipped_items().size() == 6, "the full test kit still fills six slots")

	var untouched := GameState.profile
	check(not GameState.new_character("Nope", "necromancer"), "character creation rejects an unknown class")
	check(GameState.profile == untouched, "a rejected class leaves the journey untouched")

	check(GameState.new_character("  Vale  ", "rogue"), "character creation accepts a name and class")
	var profile := GameState.profile
	check(profile.character_name == "Vale", "character creation trims the name")
	check(profile.class_id == "rogue" and profile.subclass_id == "rogue_fire", "character creation sets the class and fire subclass")
	check(profile.level == 1 and profile.xp == 0, "a new character starts at level one")
	check(profile.inventory.items.size() == 1, "a new character owns exactly one item")
	var primary := profile.inventory.equipped_in("primary")
	check(primary != null and primary.def_id == "paired_shivs", "the rogue starts with the paired shivs")
	for slot in ["secondary", "helmet", "chest", "arms", "legs"]:
		check(profile.inventory.equipped_in(slot) == null, "the %s slot starts empty" % slot)
	var clean_tutorial := true
	for step in profile.tutorial.keys():
		clean_tutorial = clean_tutorial and not bool(profile.tutorial[step])
	check(clean_tutorial, "a new character starts with a clean First Light list")
	check(GameState.tutorial_super_pending(), "First Light opens its super step as castable")

	check(GameState.new_character("   ", "mage"), "a blank name is accepted")
	check(GameState.profile.character_name == "Wanderer", "a blank name falls back to Wanderer")
	check(PlayerProfile.sanitize_name("1234567890123456789012345") == "12345678901234567890", "names cap at 20 characters")
	check(PlayerProfile.sanitize_name("   Vale   ") == "Vale", "names are trimmed")
	check(GameState.set_class("tank"), "a created character can change class")
	primary = GameState.profile.inventory.equipped_in("primary")
	check(primary != null and primary.def_id == "recruits_greatsword", "a class change grants the new class's basic weapon")

	GameState.profile.character_name = "Ashen"
	var restored := PlayerProfile.from_dict(JSON.parse_string(JSON.stringify(GameState.profile.to_dict())))
	check(restored.character_name == "Ashen", "the character name survives a save round trip")

	var legacy := {
		"schema": 4,
		"class_id": "rogue",
		"subclass_id": "rogue_fire",
		"inventory": {"equipped": {}, "items": [GearDB.make_weapon("whisper_daggers", 20, 3).to_dict()]},
	}
	var migrated := PlayerProfile.from_dict(legacy)
	check(migrated.inventory.items.size() == 1, "a schema-4 save is reduced to one item")
	var migrated_primary := migrated.inventory.equipped_in("primary")
	check(migrated_primary != null and migrated_primary.def_id == "paired_shivs", "the migrated save holds the class's basic weapon")
	var migration_data := SaveSystem._migrate({"class_id": "rogue"}, 4)
	check(migration_data.has("character_name"), "schema 4 -> 5 migration adds a character name")

	var hud := HUD.new()
	hud.setup(self, null)
	add_child(hud)
	await get_tree().process_frame
	GameState.profile.character_name = "Old Journey"
	GameState.profile.level = 5
	GameState.profile.settings["mouse_sensitivity"] = 0.0042
	GameState.profile.settings["bindings"] = {"jump": {"type": "key", "index": KEY_Z}}
	hud.open_screen("start")
	await get_tree().process_frame
	var start := hud.screens.get("start") as StartScreen
	check(start != null and start.visible, "the start screen mounts")
	if start != null:
		check(_find_button(start, "New Character") != null, "the title offers a new character")
		check(_find_button(start, "Quit") != null, "the title offers quit")
		var continue_button := _find_button(start, "Continue")
		check(continue_button != null, "the title offers continue when a save exists")
		check(
			continue_button != null and continue_button.text.contains("Old Journey")
			and continue_button.text.contains("Level 5") and continue_button.text.contains("Tank"),
			"continue names the character, level and class"
		)

		# A first boot writes a default profile but must not advertise Continue.
		SaveSystem.loaded_existing = false
		start.refresh()
		await get_tree().process_frame
		check(_find_button(start, "Continue") == null, "a first boot does not advertise Continue")
		check(_find_button(start, "New Character") != null, "a first boot still offers a new character")
		SaveSystem.loaded_existing = true
		start.refresh()
		await get_tree().process_frame

		start.show_creation()
		await get_tree().process_frame
		check(start.name_input() != null, "the creator has a name field")
		check(start.name_input().max_length == 20, "the name field caps at 20 characters")
		check(_find_button(start, "Begin") != null, "the creator offers Begin")
		check(_find_button(start, "Back") != null, "the creator offers Back")
		check(
			_find_button(start, "Mage") != null and _find_button(start, "Tank") != null and _find_button(start, "Rogue") != null,
			"the creator lists all three classes"
		)
		var sigils := true
		for class_def in ContentDB.all_classes():
			var card := _find_button(start, class_def.display_name)
			sigils = sigils and card != null and card.icon != null
		check(sigils, "each class card shows its sigil")
		start._pick_class("tank")
		await get_tree().process_frame
		check(
			_find_label_containing(start, ContentDB.get_class_def("tank").role) != null,
			"the detail pane lists the class role"
		)
		check(_find_label_containing(start, "Class ability") != null, "the detail pane lists the class ability")
		check(_find_label_containing(start, "Movement") != null, "the detail pane lists the movement profile")
		check(_find_label_containing(start, "Health") != null, "the detail pane lists base health, speed and jumps")
		check(_find_label_containing(start, "Favoured weapons") != null, "the detail pane lists the weapon families")
		check(_find_label_containing(start, "Starting weapon") != null, "the detail pane previews the starting weapon")
		check(_find_label_containing(start, "Recruit's Greatsword") != null, "the preview names the class's basic weapon")

		# Esc goes back to the title and never leaves the screen.
		var cancel := InputEventAction.new()
		cancel.action = "ui_cancel"
		cancel.pressed = true
		start._input(cancel)
		await get_tree().process_frame
		check(start.page == "title" and start.visible, "Esc returns to the title page")
		start._input(cancel)
		await get_tree().process_frame
		check(start.page == "title" and start.visible, "Esc on the title stays on the start screen")

		# Begin asks for a second click before erasing an existing journey.
		start.show_creation()
		await get_tree().process_frame
		start.name_input().text = "  Audit Hero  "
		start._begin()
		await get_tree().process_frame
		check(GameState.profile.character_name == "Old Journey", "the first click does not erase the journey")
		check(_find_button(start, "Click again to erase current journey") != null, "Begin asks for a confirming click")
		start._begin()
		await get_tree().process_frame
		check(GameState.profile.character_name == "Audit Hero", "the confirming click creates the named character")
		check(GameState.profile.level == 1, "the confirming click resets progression")
		check(
			str(GameState.profile.settings.get("bindings", {}).get("jump", {}).get("index", 0)) == str(KEY_Z),
			"character creation keeps the player's key bindings"
		)
		check(
			is_equal_approx(float(GameState.profile.settings.get("mouse_sensitivity", 0.0)), 0.0042),
			"character creation keeps settings"
		)
		check(GameState.profile.inventory.items.size() == 1, "a created character owns one basic weapon")
		hud._refresh_static()
		check(
			hud.level_label.text.begins_with("Audit Hero") and hud.level_label.text.contains("Level 1"),
			"the HUD shows the character name and level"
		)

		hud.open_screen("start")
		await get_tree().process_frame
		var pause_event := InputEventAction.new()
		pause_event.action = "pause"
		pause_event.pressed = true
		hud._input(pause_event)
		check(hud.current_screen == "start", "pause is suppressed while the start screen is open")
		var inventory_event := InputEventAction.new()
		inventory_event.action = "inventory"
		inventory_event.pressed = true
		hud._input(inventory_event)
		check(hud.current_screen == "start", "inventory is suppressed while the start screen is open")
	hud.close_screen()
	await get_tree().process_frame
	hud.queue_free()
	await get_tree().process_frame
	SaveSystem.save_path = previous_save_path
	SaveSystem.loaded_existing = previous_loaded
	GameState.profile = previous_profile
	GameState.location = previous_location
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://test_character_creation.json"))


## A real schema-4 file loads, loses its gear stash and keeps everything earned.
func _test_v4_migration() -> void:
	var previous_profile := GameState.profile
	var previous_save_path := SaveSystem.save_path
	var previous_loaded := SaveSystem.loaded_existing
	SaveSystem.save_path = "user://test_v4_migration.json"
	var corrupt := FileAccess.open(SaveSystem.save_path, FileAccess.WRITE)
	if corrupt != null:
		corrupt.store_string("{ not a profile")
		corrupt.close()
		check(not SaveSystem.load_game(), "a corrupt save does not load")
		check(not SaveSystem.loaded_existing, "a corrupt save does not advertise Continue")
	var legacy := PlayerProfile.new()
	legacy.character_name = "Old Guard"
	legacy.class_id = "tank"
	legacy.subclass_id = "tank_ice"
	legacy.ensure_valid()
	GearDB.full_loadout(legacy)
	legacy.level = 9
	legacy.xp = 640
	legacy.shards = 812
	legacy.marks = 27
	legacy.reputation["glassfall"] = 430
	legacy.completed_missions = ["cinder_vault", "storms_eye"]
	legacy.settings["mouse_sensitivity"] = 0.004
	var payload := {"version": 4, "profile": legacy.to_dict()}
	payload["profile"]["schema"] = 4
	var file := FileAccess.open(SaveSystem.save_path, FileAccess.WRITE)
	check(file != null, "a schema-4 save can be written")
	if file != null:
		file.store_string(JSON.stringify(payload))
		file.close()
		check(SaveSystem.load_game(), "a schema-4 save loads")
		var migrated := GameState.profile
		check(migrated.inventory.items.size() == 1, "the migrated journey owns exactly one item")
		var primary := migrated.inventory.equipped_in("primary")
		check(
			primary != null and primary.def_id == "recruits_greatsword",
			"the migrated journey holds its class's basic weapon"
		)
		var empty := true
		for slot in ["secondary", "helmet", "chest", "arms", "legs"]:
			empty = empty and migrated.inventory.equipped_in(slot) == null
		check(empty, "the migrated journey's other slots are empty")
		check(migrated.level == 9 and migrated.xp == 640, "migration keeps level and XP")
		check(migrated.shards == 812, "migration keeps shards")
		check(migrated.marks == 27, "migration keeps Marks")
		check(GameState.reputation_for("glassfall") == 430, "migration keeps Glassfall standing")
		check(
			migrated.completed_missions.size() == 2
			and "cinder_vault" in migrated.completed_missions
			and "storms_eye" in migrated.completed_missions,
			"migration keeps cleared activities"
		)
		check(
			is_equal_approx(float(migrated.settings.get("mouse_sensitivity", 0.0)), 0.004),
			"migration keeps settings"
		)
		var rewritten = JSON.parse_string(FileAccess.get_file_as_string(SaveSystem.save_path))
		check(int(rewritten.get("version", 0)) == PlayerProfile.SCHEMA_VERSION, "the migrated save is rewritten at schema 5")
		check(
			int(rewritten.get("profile", {}).get("schema", 0)) == PlayerProfile.SCHEMA_VERSION,
			"the rewritten profile carries schema 5"
		)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(SaveSystem.save_path))
	SaveSystem.save_path = previous_save_path
	SaveSystem.loaded_existing = previous_loaded
	GameState.profile = previous_profile


## Boot-time proof: the game opens on the title, not the hub, and begin_game enters it.
func _test_start_boot() -> void:
	var previous_profile := GameState.profile
	var previous_loaded := SaveSystem.loaded_existing
	var profile := PlayerProfile.new()
	profile.character_name = "Boot Check"
	profile.class_id = "rogue"
	profile.subclass_id = "rogue_fire"
	profile.ensure_valid()
	GearDB.beginner_loadout(profile)
	GameState.profile = profile
	SaveSystem.loaded_existing = false

	var main_scene := load("res://scenes/main.tscn") as PackedScene
	check(main_scene != null, "the main scene loads")
	if main_scene != null:
		var main: Variant = main_scene.instantiate()
		add_child(main)
		await get_tree().process_frame
		await get_tree().process_frame
		var hud: HUD = main.hud
		check(hud != null and hud.current_screen == "start", "the game boots into the start screen")
		check(main.level_root.get_child_count() == 0, "the hub is not built behind the title")
		check(
			hud != null and hud.level_label.text.begins_with("Boot Check") and hud.level_label.text.contains("Level 1"),
			"the HUD shows the character name and level"
		)
		var start: StartScreen = null
		if hud != null:
			start = hud.screens.get("start") as StartScreen
		check(start == null or _find_button(start, "Continue") == null, "a first boot offers no Continue on the title")
		var pause_event := InputEventAction.new()
		pause_event.action = "pause"
		pause_event.pressed = true
		if hud != null:
			hud._input(pause_event)
		check(hud != null and hud.current_screen == "start", "pause is suppressed on the boot title")

		var player: Player = main.player
		if player != null:
			player.health.setup(player.stats.max_health())
			player.health.current = 1.0
		main.begin_game()
		await get_tree().process_frame
		check(hud != null and hud.current_screen == "", "begin_game closes the start screen")
		check(GameState.location == "emberfall", "begin_game enters the Bastion")
		check(not GameState.mission_active, "begin_game does not start a mission")
		check(main.level_root.get_child_count() > 10, "begin_game builds the hub")
		check(
			player != null and player.stats != null and is_equal_approx(player.health.current, player.stats.max_health()),
			"begin_game heals to the new profile's maximum"
		)
		main.queue_free()
		await get_tree().process_frame
	SaveSystem.loaded_existing = previous_loaded
	GameState.profile = previous_profile


func _test_movesets() -> void:
	var families := [
		"staff", "scepter", "chakram", "focus", "glaive", "greatsword", "maul", "mace",
		"trident", "shield", "axe", "daggers", "katana", "spear", "knives", "bow", "default",
	]
	for family in families:
		var chain := AttackMoveset.chain_for(family)
		check(chain.has("light") and chain["light"].size() == 3, "%s has a three-hit light chain" % family)
		check(chain.has("heavy"), "%s has a heavy finisher" % family)
		for move in chain["light"]:
			check(_valid_move(move), "%s light move is authored" % family)
		check(_valid_move(chain["heavy"]), "%s heavy move is authored" % family)

	var all_covered := true
	for weapon in GearDB.weapons.values():
		if AttackMoveset.light_chain(weapon.family).size() != 3:
			all_covered = false
	check(all_covered, "every weapon resolves a three-hit family chain")
	check(
		float(AttackMoveset.light_chain("daggers")[0]["windup"]) < float(AttackMoveset.light_chain("greatsword")[0]["windup"]),
		"daggers wind up faster than greatswords"
	)
	check(AttackMoveset.light_chain("trident")[0]["kind"] == "thrust", "the trident opens with a thrust")
	check(AttackMoveset.light_chain("chakram")[2]["kind"] == "spin", "the chakram finisher spins")
	check(AttackMoveset.light_chain("maul")[2]["kind"] == "slam", "the maul finisher is a slam")
	var opening_names := {}
	for family in families:
		opening_names[str(AttackMoveset.light_chain(family)[0]["name"])] = true
	check(opening_names.size() == families.size(), "every family opens with a distinct move")
	for kind in AttackMoveset.KINDS:
		var used := false
		for family in families:
			var chain := AttackMoveset.chain_for(family)
			for move in chain["light"]:
				used = used or str(move["kind"]) == kind
			used = used or str(chain["heavy"]["kind"]) == kind
		check(used, "a family uses the %s hit shape" % kind)
	check(_has_mouse_binding("attack_light", MOUSE_BUTTON_LEFT), "left click is bound to the light chain")
	check(_has_mouse_binding("attack_heavy", MOUSE_BUTTON_RIGHT), "right click is bound to the heavy attack")


func _valid_move(move: Dictionary) -> bool:
	return (
		move.get("kind", "") in AttackMoveset.KINDS
		and float(move.get("windup", 0.0)) > 0.0
		and float(move.get("active", 0.0)) > 0.0
		and float(move.get("recovery", 0.0)) > 0.0
		and float(move.get("damage", 0.0)) > 0.0
		and float(move.get("poise", 0.0)) > 0.0
		and float(move.get("reach", 0.0)) > 0.0
		and float(move.get("arc", 0.0)) > 0.0
		and move.get("from", []).size() == 3
		and move.get("to", []).size() == 3
	)


func _test_gear() -> void:
	var profile := PlayerProfile.new()
	profile.class_id = "rogue"
	profile.subclass_id = "rogue_ice"
	profile.ensure_valid()
	GearDB.full_loadout(profile)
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
	check(GearDB.armor_for("mage").size() == 16, "four four-piece sets per mage")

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
	GearDB.full_loadout(bare)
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
	# First Light hands out a full gauge so its super step is a cast, not a wait.
	check(is_zero_approx(player.super_meter), "a new player starts with an empty super gauge")
	player.fill_super()
	check(is_equal_approx(player.super_meter, 100.0), "the First Light grant fills the super gauge outright")
	check(player.spend_super(), "a granted super is castable immediately")
	check(is_zero_approx(player.super_meter), "casting spends the granted gauge")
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


func _on_loot_dropped(_item) -> void:
	_loot_events += 1


func _stat_total(stats: PlayerStats) -> int:
	var total := 0
	for key in PlayerStats.STAT_KEYS:
		total += int(stats.values[key])
	return total


func _test_gear_progression() -> void:
	# Every planned melee family and both secondaries per class exist as data.
	var families := {
		"mage": ["staff", "scepter", "chakram"],
		"tank": ["greatsword", "maul", "mace"],
		"rogue": ["daggers", "katana", "spear"],
	}
	var normal_weapons := 0
	for class_id in families.keys():
		var known := {}
		for weapon in GearDB.weapons_for(class_id, "primary"):
			known[weapon.family] = true
		for family in families[class_id]:
			check(known.has(family), "%s has a %s primary" % [class_id, family])
		check(GearDB.weapons_for(class_id, "secondary").size() == 2, "%s has two secondaries" % class_id)
	for entry in GearDB.WEAPON_TABLE:
		if bool(entry.get("exotic", false)):
			continue
		normal_weapons += 1
		var weapon := GearDB.get_weapon(str(entry["id"]))
		check(weapon != null, "%s loads" % entry["id"])
		if weapon == null:
			continue
		check(
			weapon.damage > 0.0 and weapon.reach > 0.0 and weapon.arc > 0.0 and weapon.attacks_per_second > 0.0
			and weapon.poise > 0.0 and weapon.crit_mult > 1.0 and weapon.weight > 0.0 and weapon.element >= 0,
			"%s carries combat stats" % weapon.id
		)
	check(normal_weapons == 16, "sixteen non-exotic weapons exist")

	# Class restrictions are enforced through the profile, not just the UI.
	var mage := PlayerProfile.new()
	mage.class_id = "mage"
	mage.subclass_id = "mage_fire"
	mage.ensure_valid()
	GearDB.full_loadout(mage)
	var foreign := GearDB.make_weapon("bulwark_greatsword", 10, 0)
	mage.inventory.add(foreign)
	var before_primary := mage.inventory.equipped_in("primary")
	check(not mage.can_equip(foreign), "a mage cannot equip a tank weapon")
	check(not mage.equip_item(foreign), "foreign-class equip is refused")
	check(mage.inventory.equipped_in("primary") == before_primary, "refused equip leaves the loadout alone")

	# Armor stats aggregate and drive derived values; the class stat is favoured.
	var bare := PlayerProfile.new()
	bare.class_id = "mage"
	bare.subclass_id = "mage_fire"
	bare.ensure_valid()
	for slot in PlayerInventory.SLOTS:
		bare.inventory.unequip(slot)
	var bare_stats := PlayerStats.build(bare)
	for piece in GearDB.armor_for("mage"):
		if piece.set_id != "mage_ashweave":
			continue
		var armor_item := GearDB.make_armor(piece.id, 10, 0)
		bare.inventory.add(armor_item)
		bare.equip_item(armor_item)
	var geared_stats := PlayerStats.build(bare)
	check(bare.inventory.equipped_items().size() == 4, "a full four-piece set equips")
	check(geared_stats.values["health"] > bare_stats.values["health"], "armor health aggregates")
	check(geared_stats.values["discipline"] > bare_stats.values["discipline"], "armor discipline aggregates")
	check(geared_stats.max_health() > bare_stats.max_health(), "health feeds max health")
	check(geared_stats.damage_resist() > bare_stats.damage_resist(), "armor tier feeds resistance")
	check(geared_stats.move_speed_mult() > bare_stats.move_speed_mult(), "mobility feeds movement")
	check(geared_stats.cooldown_mult("grenade") < bare_stats.cooldown_mult("grenade"), "discipline shortens cooldowns")
	check(geared_stats.ability_energy_mult() > bare_stats.ability_energy_mult(), "stats feed ability energy")
	check(geared_stats.favoured("recovery"), "the mage's favoured stat is marked")
	check(geared_stats.tier("recovery") == geared_stats.raw_tier("recovery") + 1, "favoured stat gains a tier")

	# Weapon weight and guard change movement and resistance.
	var heavy := PlayerProfile.new()
	heavy.class_id = "tank"
	heavy.subclass_id = "tank_fire"
	heavy.inventory = PlayerInventory.new()
	heavy.ensure_valid()
	var greatsword := GearDB.make_weapon("bulwark_greatsword", 10, 0)
	var tower := GearDB.make_weapon("tower_shield", 10, 0)
	heavy.inventory.add(greatsword)
	heavy.inventory.add(tower)
	heavy.equip_item(greatsword)
	heavy.equip_item(tower)
	var heavy_stats := PlayerStats.build(heavy)
	var light := PlayerProfile.new()
	light.class_id = "tank"
	light.subclass_id = "tank_fire"
	light.inventory = PlayerInventory.new()
	light.ensure_valid()
	var mace := GearDB.make_weapon("stormcage_mace", 10, 0)
	var axe := GearDB.make_weapon("throwing_axe", 10, 0)
	light.inventory.add(mace)
	light.inventory.add(axe)
	light.equip_item(mace)
	light.equip_item(axe)
	var light_stats := PlayerStats.build(light)
	check(heavy_stats.equip_weight() > light_stats.equip_weight(), "weapon weight aggregates")
	check(heavy_stats.move_speed_mult() < light_stats.move_speed_mult(), "weight slows movement")
	check(heavy_stats.guard_value() > light_stats.guard_value(), "guard aggregates")
	check(heavy_stats.damage_resist() > light_stats.damage_resist(), "guard feeds resistance")

	# Rarity, power and perk rolls reproduce from a seed and land in the inventory.
	var mission := ContentDB.get_mission("cinder_vault")
	var rng_a := RandomNumberGenerator.new()
	rng_a.seed = 90210
	var rng_b := RandomNumberGenerator.new()
	rng_b.seed = 90210
	var rewards_a := Loot.roll_mission_reward(bare, mission, rng_a)
	var rewards_b := Loot.roll_mission_reward(bare, mission, rng_b)
	check(rewards_a.size() >= 2, "a mission pays at least two items")
	check(rewards_a.size() == rewards_b.size(), "seeded rewards have the same size")
	var identical := true
	for index in range(mini(rewards_a.size(), rewards_b.size())):
		identical = identical and rewards_a[index].def_id == rewards_b[index].def_id
		identical = identical and rewards_a[index].power == rewards_b[index].power
		identical = identical and rewards_a[index].rarity == rewards_b[index].rarity
		identical = identical and str(rewards_a[index].perk_ids) == str(rewards_b[index].perk_ids)
	check(identical, "seeded rewards reproduce def, power, rarity and perks")
	check(rewards_a[0].rarity >= 2, "mission weapon rewards roll at least epic")
	check(rewards_a[0].perk_ids.size() > 0, "rolled epics carry perks")

	var boss_rng := RandomNumberGenerator.new()
	boss_rng.seed = 77
	var boss_drop := Loot.roll_enemy_drop(bare, ContentDB.get_enemy("vault_warden"), false, boss_rng)
	check(boss_drop != null, "a boss always drops gear")

	# Infusion spends shards, raises power, and raises the equipped totals.
	var infused := PlayerProfile.new()
	infused.class_id = "mage"
	infused.subclass_id = "mage_fire"
	infused.ensure_valid()
	GearDB.full_loadout(infused)
	infused.shards = 5000
	var reward_rng := RandomNumberGenerator.new()
	reward_rng.seed = 1234
	var rewards := Loot.roll_mission_reward(infused, mission, reward_rng)
	var armor_reward: ItemInstance = null
	for item in rewards:
		infused.inventory.add(item)
		if item.kind == "armor":
			armor_reward = item
	check(infused.inventory.find(rewards[0].instance_id) != null, "dropped gear appears in the inventory")
	check(armor_reward != null and infused.equip_item(armor_reward), "a matching drop can be equipped")
	if armor_reward != null:
		var totals_before := _stat_total(PlayerStats.build(infused))
		var power_before := armor_reward.power
		var shards_before := infused.shards
		var cost := GameState.infusion_cost(armor_reward)
		var previous_profile := GameState.profile
		GameState.profile = infused
		check(GameState.infuse(armor_reward), "infusion succeeds with enough shards")
		check(armor_reward.power == power_before + 1, "infusion raises power by one")
		check(infused.shards == shards_before - cost, "infusion spends its shard cost")
		check(_stat_total(PlayerStats.build(infused)) > totals_before, "infusion raises equipped stat totals")

		var restored := PlayerProfile.from_dict(JSON.parse_string(JSON.stringify(infused.to_dict())))
		var restored_item := restored.inventory.find(armor_reward.instance_id)
		check(restored_item != null, "save round trip keeps dropped gear")
		if restored_item != null:
			check(restored_item.power == armor_reward.power, "save round trip keeps infused power")
			check(str(restored_item.perk_ids) == str(armor_reward.perk_ids), "save round trip keeps rolled perks")
			check(restored_item.rarity == armor_reward.rarity, "save round trip keeps rarity")
			var worn := restored.inventory.equipped_in(armor_reward.slot())
			check(worn != null and worn.instance_id == armor_reward.instance_id, "save round trip keeps the equipped loadout")
			check(restored.shards == infused.shards, "save round trip keeps the shard balance")
		GameState.profile = previous_profile

	# Exotic perks are real modifiers, not flavour text.
	var exotic_weapon := GearDB.make_weapon("whisperstep_blades", 20, 4)
	var set_armor := GearDB.get_armor("mage_ashweave_chest")
	check(set_armor != null and set_armor.perk_id == "", "normal armour advertises no set perk")
	var stray_set_perks := 0
	for set_data in GearDB.ARMOR_SETS:
		if set_data.has("perk"):
			stray_set_perks += 1
	check(stray_set_perks == 0, "no half-wired set perk data remains")
	var exotic_armor_def := GearDB.get_armor("exotic_sundered_halo")
	check(exotic_armor_def != null and exotic_armor_def.perk_id == "sundered_halo", "exotic armour keeps its defining perk")
	var min_rng := RandomNumberGenerator.new()
	min_rng.seed = 5
	var promoted := GearDB.random_weapon("mage", "primary", 10, min_rng, 2)
	check(promoted != null and promoted.rarity >= 2, "a requested minimum rarity is respected")
	check(promoted != null and promoted.perk_ids.size() > 0, "a promoted weapon still rolls perks")

	check(exotic_weapon.rarity == 4 and "whisper_freeze" in exotic_weapon.perk_ids, "exotic weapons carry their perk")
	var rogue := PlayerProfile.new()
	rogue.class_id = "rogue"
	rogue.subclass_id = "rogue_ice"
	rogue.ensure_valid()
	rogue.inventory.add(exotic_weapon)
	check(rogue.equip_item(exotic_weapon), "the rogue equips its exotic")
	check(PlayerStats.build(rogue).mod("backstab_freeze") > 0.0, "the exotic perk changes stats")

	var halo := GearDB.make_armor("exotic_sundered_halo", 20, 4)
	var mage_plain := PlayerProfile.new()
	mage_plain.class_id = "mage"
	mage_plain.subclass_id = "mage_fire"
	mage_plain.ensure_valid()
	GearDB.full_loadout(mage_plain)
	var mage_exotic := PlayerProfile.from_dict(JSON.parse_string(JSON.stringify(mage_plain.to_dict())))
	mage_exotic.inventory.add(halo)
	check(mage_exotic.equip_item(halo), "exotic armor equips")
	var plain_stats := PlayerStats.build(mage_plain)
	var halo_stats := PlayerStats.build(mage_exotic)
	check(halo_stats.super_gain_mult() > plain_stats.super_gain_mult(), "exotic armor raises super gain")
	check(halo_stats.max_health() < plain_stats.max_health(), "exotic armor trades max health")

	# A real save file round trip on a scratch path restores the exact loadout.
	var previous_save_profile := GameState.profile
	var previous_save_path := SaveSystem.save_path
	SaveSystem.save_path = "user://test_gear_profile.json"
	var persistent := PlayerProfile.new()
	persistent.class_id = "rogue"
	persistent.subclass_id = "rogue_ice"
	persistent.ensure_valid()
	GearDB.full_loadout(persistent)
	persistent.shards = 777
	var spear := GearDB.make_weapon("frostpoint_spear", 22, 3)
	persistent.inventory.add(spear)
	persistent.equip_item(spear)
	spear.power = 23
	GameState.profile = persistent
	check(SaveSystem.save_game(), "gear saves to disk")
	check(SaveSystem.load_game(), "gear reloads from disk")
	var reloaded_profile := GameState.profile
	var reloaded_spear := reloaded_profile.inventory.equipped_in("primary")
	check(reloaded_spear != null and reloaded_spear.def_id == "frostpoint_spear", "reload restores the equipped weapon")
	if reloaded_spear != null:
		check(reloaded_spear.power == spear.power, "reload restores infused power")
		check(str(reloaded_spear.perk_ids) == str(spear.perk_ids), "reload restores rolled perks")
	check(reloaded_profile.shards == 777, "reload restores shards")
	SaveSystem.save_path = previous_save_path
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://test_gear_profile.json"))
	GameState.boot(previous_save_profile)

	# A boss-grade kill runs the real drop path into the inventory and announces it.
	var drop_profile := PlayerProfile.new()
	drop_profile.class_id = "mage"
	drop_profile.subclass_id = "mage_fire"
	drop_profile.ensure_valid()
	GameState.profile = drop_profile
	var items_before := drop_profile.inventory.items.size()
	_loot_events = 0
	EventBus.loot_dropped.connect(_on_loot_dropped)
	var boss_kill := Enemy.new()
	boss_kill.setup(ContentDB.get_enemy("vault_warden"), 1.0)
	add_child(boss_kill)
	await get_tree().physics_frame
	boss_kill.health.apply(DamageInfo.make(99999.0, Elements.ICE, null, "test"))
	await get_tree().physics_frame
	await get_tree().physics_frame
	check(drop_profile.inventory.items.size() > items_before, "a boss-grade kill drops loot into the inventory")
	check(_loot_events >= 1, "the loot signal fires for a kill")
	if is_instance_valid(boss_kill):
		boss_kill.queue_free()
	await get_tree().physics_frame


func _make_dummy(at: Vector3) -> Enemy:
	var base := ContentDB.get_enemy("husk")
	var definition := base.duplicate() as EnemyDef
	definition.health = 5000.0
	definition.speed = 0.0
	definition.damage = 0.0
	definition.poise = 5000.0
	definition.shield = 0.0
	var dummy := Enemy.new()
	dummy.setup(definition, 1.0)
	add_child(dummy)
	dummy.global_position = at
	return dummy


func _wait_physics(frames: int) -> void:
	for index in range(frames):
		await get_tree().physics_frame


func _test_gear_in_combat() -> void:
	var profile := PlayerProfile.new()
	profile.class_id = "mage"
	profile.subclass_id = "mage_fire"
	profile.ensure_valid()
	for slot in PlayerInventory.SLOTS:
		profile.inventory.unequip(slot)
	profile.inventory.items.clear()
	GameState.profile = profile
	var staff := GearDB.make_weapon("emberwood_staff", 10, 0)
	var scepter := GearDB.make_weapon("stormglass_scepter", 10, 0)
	profile.inventory.add(staff)
	profile.inventory.add(scepter)
	check(profile.equip_item(staff), "the staff equips")

	var player := Player.new()
	player.name = "GearCombatPlayer"
	player.set_spawn_point(Vector3(0, 0.05, 0))
	add_child(player)
	await get_tree().physics_frame
	await get_tree().physics_frame
	player.rotation.y = 0.0
	player.melee.refresh_weapon()
	check(player.melee.weapon != null and player.melee.weapon.id == "emberwood_staff", "melee reads the equipped weapon")

	var staff_swing := player.melee.swing_duration(false)
	var staff_impact := player.melee.impact_seconds(false)
	var near := _make_dummy(player.global_position + Vector3(0, 0, -2.7))
	await _wait_physics(4)
	player.melee.try_attack(false)
	await _wait_physics(40)
	check(near.health.current < 5000.0, "the staff reaches a target at 2.7 m")
	var staff_strike := player.melee.last_strike.duplicate()
	near.queue_free()
	player.melee.cancel()
	await _wait_physics(2)

	check(profile.equip_item(scepter), "the scepter equips")
	player.refresh_stats()
	player.melee.refresh_weapon()
	check(player.melee.swing_duration(false) < staff_swing, "a fast weapon winds up faster")
	check(player.melee.impact_seconds(false) < staff_impact, "a light weapon has less impact")

	var far := _make_dummy(player.global_position + Vector3(0, 0, -2.7))
	await _wait_physics(4)
	player.melee.try_attack(false)
	await _wait_physics(40)
	check(far.health.current >= 5000.0, "the scepter cannot reach 2.7 m")
	var scepter_strike := player.melee.last_strike.duplicate()
	far.queue_free()
	player.melee.cancel()
	await _wait_physics(2)

	var wide := _make_dummy(player.global_position + Vector3(1.53, 0, -1.29))
	await _wait_physics(4)
	player.melee.try_attack(false)
	await _wait_physics(40)
	check(wide.health.current >= 5000.0, "the scepter's narrow arc misses a target 50° off-centre")
	wide.queue_free()
	player.melee.cancel()
	await _wait_physics(2)

	check(profile.equip_item(staff), "the staff re-equips")
	player.refresh_stats()
	player.melee.refresh_weapon()
	var wide_staff := _make_dummy(player.global_position + Vector3(1.53, 0, -1.29))
	await _wait_physics(4)
	player.melee.try_attack(false)
	await _wait_physics(40)
	check(wide_staff.health.current < 5000.0, "the staff's wide arc catches the same off-centre target")
	wide_staff.queue_free()

	check(float(staff_strike.get("reach", 0.0)) > float(scepter_strike.get("reach", 0.0)), "reach follows the weapon in combat")
	check(float(staff_strike.get("arc", 0.0)) > float(scepter_strike.get("arc", 0.0)), "arc follows the weapon in combat")
	check(float(staff_strike.get("damage", 0.0)) > float(scepter_strike.get("damage", 0.0)), "damage follows the weapon in combat")
	check(float(staff_strike.get("poise", 0.0)) > float(scepter_strike.get("poise", 0.0)), "poise follows the weapon in combat")
	check(float(staff_strike.get("swing", 0.0)) > float(scepter_strike.get("swing", 0.0)), "swing timing follows the weapon in combat")
	check(float(staff_strike.get("impact", 0.0)) > float(scepter_strike.get("impact", 0.0)), "impact follows the weapon in combat")

	player.queue_free()
	await _wait_physics(2)


func _test_melee_shapes() -> void:
	var previous_profile := GameState.profile
	var profile := PlayerProfile.new()
	profile.class_id = "tank"
	profile.subclass_id = "tank_fire"
	profile.ensure_valid()
	GameState.profile = profile
	var trident := GearDB.make_weapon("tidecallers_trident", 10, 0)
	profile.inventory.add(trident)
	check(profile.equip_item(trident), "the trident equips for the shape test")

	var player := Player.new()
	player.set_spawn_point(Vector3(0, 0.05, 0))
	add_child(player)
	# The test scene has no floor; hover keeps the body at a stable height while the
	# shape checks run, without changing the melee path itself.
	player.hover = true
	await get_tree().physics_frame
	await get_tree().physics_frame
	player.rotation.y = 0.0
	player.melee.refresh_weapon()

	var wide := _make_dummy(player.global_position + Vector3(1.9, 0, -1.6))
	await _wait_physics(4)
	var thrust_windup := maxi(int(round(player.melee.swing_duration(false) * 60.0)) - 3, 2)
	player.melee.try_attack(false)
	await _wait_physics(thrust_windup)
	# This scene has no floor; place the target at strike height right before the
	# hit resolves so the check is about the thrust arc, not falling bodies.
	wide.global_position = player.global_position + Vector3(1.9, 0, -1.6)
	await _wait_physics(8)
	check(wide.health.current >= 5000.0, "a thrust misses a target 50° off-centre")
	wide.queue_free()
	player.melee.cancel()
	await _wait_physics(2)

	# Right click resolves the family heavy, not another light step.
	var heavy_wait := maxi(int(round(player.melee.swing_duration(true) * 60.0)) - 3, 2)
	player.melee.try_attack(true)
	await _wait_physics(heavy_wait + 8)
	check(bool(player.melee.last_strike.get("heavy", false)), "right click resolves the heavy attack")
	check(
		str(player.melee.last_strike.get("kind", "")) == str(AttackMoveset.chain_for("trident")["heavy"]["kind"]),
		"the heavy uses the family's finisher"
	)
	check(float(player.melee.last_strike.get("step", 0.0)) > 0.0, "the chain carries a step-in")
	player.melee.cancel()
	await _wait_physics(2)

	player.melee.try_attack(false)
	check(player.melee.try_attack(false), "a click during the windup is buffered")
	await _wait_physics(70)
	check(player.melee.attack_count >= 2, "buffered input starts the next chain step")
	player.melee.cancel()
	await _wait_physics(2)

	profile.class_id = "mage"
	profile.subclass_id = "mage_fire"
	profile.ensure_valid()
	var chakram := GearDB.make_weapon("rimebound_chakram", 10, 0)
	profile.inventory.add(chakram)
	check(profile.equip_item(chakram), "the chakram equips for the shape test")
	player.refresh_stats()
	player.melee.refresh_weapon()
	var behind := _make_dummy(player.global_position + Vector3(0, 0, 1.8))
	await _wait_physics(4)
	player.melee.combo_index = 1
	player.melee._combo_window = 1.0
	var spin_windup := maxi(int(round(player.melee.swing_duration(false) * 60.0)) - 3, 2)
	player.melee.try_attack(false)
	await _wait_physics(spin_windup)
	behind.global_position = player.global_position + Vector3(0, 0, 1.8)
	await _wait_physics(10)
	check(player.melee.last_strike.get("kind", "") == "spin", "the third chakram move is the spin")
	check(int(player.melee.last_strike.get("targets", 0)) > 0, "the chakram spin collects a nearby target")
	check(behind.health.current < 5000.0, "the chakram finisher hits a target behind the player")
	behind.queue_free()
	player.hover = false
	player.queue_free()
	await _wait_physics(2)
	GameState.profile = previous_profile


func _push_ui(action: String) -> void:
	var press := InputEventAction.new()
	press.action = action
	press.pressed = true
	get_viewport().push_input(press)
	var release := InputEventAction.new()
	release.action = action
	release.pressed = false
	get_viewport().push_input(release)


func _test_focus_navigation() -> void:
	# Screens save on equip/infuse; tests must never touch the real profile file.
	var previous_save_path := SaveSystem.save_path
	SaveSystem.save_path = "user://test_inventory_focus.json"
	var profile := PlayerProfile.new()
	profile.class_id = "mage"
	profile.subclass_id = "mage_fire"
	profile.ensure_valid()
	GearDB.full_loadout(profile)
	profile.shards = 5000
	GameState.profile = profile
	var spare := GearDB.make_weapon("stormglass_scepter", 10, 3)
	profile.inventory.add(spare)

	var hud := HUD.new()
	hud.setup(self, null)
	add_child(hud)
	await get_tree().process_frame
	hud.open_screen("inventory")
	await get_tree().process_frame
	await get_tree().process_frame
	var screen := hud.screens.get("inventory") as InventoryScreen
	check(screen != null, "the inventory screen mounts")
	if screen == null:
		hud.queue_free()
		return
	check(screen.scroll.follow_focus, "the inventory list follows focus")

	var first := get_viewport().gui_get_focus_owner()
	check(first is Button, "the inventory focuses a control on open")
	_push_ui("ui_down")
	await get_tree().process_frame
	check(get_viewport().gui_get_focus_owner() != first, "arrow/d-pad down moves focus")

	screen.select_item(spare)
	await get_tree().process_frame
	screen.focus_equip()
	await get_tree().process_frame
	var equip_button := get_viewport().gui_get_focus_owner() as Button
	check(equip_button != null and equip_button.text.begins_with("Equip"), "the equip action takes focus")
	_push_ui("ui_accept")
	await get_tree().process_frame
	check(profile.inventory.equipped_in("primary") == spare, "gamepad accept equips the focused item")

	screen.select_item(spare)
	await get_tree().process_frame
	screen.focus_infuse()
	await get_tree().process_frame
	var infuse_button := get_viewport().gui_get_focus_owner() as Button
	check(infuse_button != null and infuse_button.text.begins_with("Infuse"), "the infusion action takes focus")
	var power_before := spare.power
	_push_ui("ui_accept")
	await get_tree().process_frame
	check(spare.power == power_before + 1, "gamepad accept infuses through the focused button")

	hud.close_screen()
	await get_tree().process_frame
	hud.queue_free()
	await get_tree().process_frame
	SaveSystem.save_path = previous_save_path
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://test_inventory_focus.json"))


func _test_screen_focus() -> void:
	var previous_save_path := SaveSystem.save_path
	SaveSystem.save_path = "user://test_screen_focus.json"
	var profile := PlayerProfile.new()
	profile.class_id = "mage"
	profile.subclass_id = "mage_fire"
	profile.ensure_valid()
	GearDB.full_loadout(profile)
	profile.shards = 5000
	GameState.profile = profile

	var hud := HUD.new()
	hud.setup(self, null)
	add_child(hud)
	await get_tree().process_frame

	hud.open_screen("pause")
	await get_tree().process_frame
	await get_tree().process_frame
	var pause := hud.screens.get("pause") as PauseScreen
	check(pause != null, "the pause screen mounts")
	var pause_focus := get_viewport().gui_get_focus_owner()
	check(pause_focus is Button, "pause focuses a control")
	_push_ui("ui_down")
	await get_tree().process_frame
	check(get_viewport().gui_get_focus_owner() != pause_focus, "pause focus moves with the d-pad")
	hud.close_screen()
	await get_tree().process_frame

	hud.open_screen("subclass")
	await get_tree().process_frame
	await get_tree().process_frame
	var subclass_screen := hud.screens.get("subclass") as SubclassScreen
	check(subclass_screen != null, "the subclass screen mounts")
	check(get_viewport().gui_get_focus_owner() is Button, "subclass focuses a control")
	subclass_screen.call("_pick_subclass", "mage_ice")
	await get_tree().process_frame
	var element_button: Button = subclass_screen._element_buttons.get("mage_ice")
	check(element_button != null and get_viewport().gui_get_focus_owner() == element_button, "subclass keeps focus after a rebuild")
	hud.close_screen()
	await get_tree().process_frame

	hud.open_screen("vendor")
	await get_tree().process_frame
	await get_tree().process_frame
	var vendor := hud.screens.get("vendor") as VendorScreen
	check(vendor != null, "the vendor screen mounts")
	var buy := get_viewport().gui_get_focus_owner() as Button
	check(buy != null and buy.text.begins_with("Buy"), "vendor focuses a purchase")
	var item_count := profile.inventory.items.size()
	_push_ui("ui_accept")
	await get_tree().process_frame
	check(profile.inventory.items.size() == item_count + 1, "gamepad accept buys from the vendor")
	check(get_viewport().gui_get_focus_owner() is Button, "vendor restores focus after a purchase")
	hud.close_screen()
	await get_tree().process_frame
	hud.queue_free()
	await get_tree().process_frame
	SaveSystem.save_path = previous_save_path
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://test_screen_focus.json"))


func _test_hub_increment() -> void:
	var previous_save_path := SaveSystem.save_path
	var previous_profile := GameState.profile
	SaveSystem.save_path = "user://test_hub_increment.json"
	var profile := PlayerProfile.new()
	profile.class_id = "mage"
	profile.subclass_id = "mage_fire"
	profile.ensure_valid()
	GearDB.full_loadout(profile)
	GameState.profile = profile

	# Dialogue data covers every trainer and service, with a real action each time.
	for trainer in ["mage", "tank", "rogue"]:
		var conversation := DialogueDB.get_conversation("%s_trainer" % trainer)
		check(not conversation.is_empty(), "%s trainer has dialogue" % trainer)
		check(conversation.get("lines", []).size() >= 2, "%s trainer says something" % trainer)
		check(str(conversation.get("action_value", "")) == trainer, "%s trainer trains the class" % trainer)
	check(DialogueDB.has_conversation("vault_keeper"), "the vault keeper has dialogue")
	check(DialogueDB.has_conversation("quest_giver"), "the quest giver has dialogue")
	check(DialogueDB.has_conversation("wayfinder"), "the wayfinder has dialogue")
	check(DialogueDB.bark("mage_trainer", 0) != "", "NPCs have barks")

	# The NPC node joins the interactable group and routes to its conversation.
	var npc := Node3D.new()
	npc.set_script(load("res://src/world/interactables/npc.gd"))
	npc.set("conversation_id", "vault_keeper")
	npc.set("display_name", "Orin")
	npc.set("role", "Keeper of the Vault")
	add_child(npc)
	await get_tree().process_frame
	check(npc.is_in_group("interactable"), "an NPC is interactable")
	var requested := {"id": ""}
	EventBus.dialogue_requested.connect(func(id: String) -> void: requested["id"] = id, CONNECT_ONE_SHOT)
	npc.call("interact", null)
	check(requested["id"] == "vault_keeper", "an NPC opens its conversation")

	var hud := HUD.new()
	hud.setup(self, null)
	add_child(hud)
	await get_tree().process_frame
	check(hud.tutorial_panel.visible, "the hub shows the First Light checklist")

	# The vault collects owned weapons and applies/clears a free cosmetic look.
	hud.open_screen("vault")
	await get_tree().process_frame
	await get_tree().process_frame
	var vault := hud.screens.get("vault") as VaultScreen
	check(vault != null and vault.visible, "the vault screen mounts")
	var vault_counts := vault._counts(profile)
	check(vault_counts["weapons"] == 2 and vault_counts["armor"] == 4, "the vault counts starter gear")
	var primary := profile.inventory.equipped_in("primary")
	var primary_def: WeaponDef = null
	if primary != null:
		primary_def = primary.definition() as WeaponDef
	if primary_def != null:
		vault.call("_apply_look", primary_def)
		await get_tree().process_frame
		check(profile.transmog.get("primary", "") == primary_def.id, "a cosmetic look is stored")
		check(profile.transmog_definition("primary") == primary_def, "an owned look resolves")
		vault.call("_clear_look", "primary")
		await get_tree().process_frame
		check(not profile.transmog.has("primary"), "a cosmetic look can be cleared")
	hud.close_screen()
	await get_tree().process_frame

	# Missions and the map both wait for the checklist.
	hud.open_screen("missions")
	await get_tree().process_frame
	var locked_deploy := _find_button(hud.screens["missions"], "Locked")
	check(locked_deploy != null and locked_deploy.disabled, "the mission board gates deployment")
	hud.close_screen()
	await get_tree().process_frame

	hud.open_screen("map")
	await get_tree().process_frame
	var map := hud.screens.get("map") as MapScreen
	check(map != null and map.visible, "the Bastion map mounts")
	check(_find_button(map, "Locked") != null, "the map shows the locked Vault")
	for step in ["move", "melee", "ability", "super"]:
		GameState.mark_tutorial(step)
	check(not GameState.tutorial_super_pending(), "casting the super closes the free gauge")
	map.refresh()
	await get_tree().process_frame
	var map_deploy := _find_button(map, "Deploy")
	check(map_deploy != null and not map_deploy.disabled, "the map unlocks after the checklist")
	hud.close_screen()
	await get_tree().process_frame

	# Talking to a trainer changes class through the dialogue action.
	hud.open_dialogue("tank_trainer")
	await get_tree().process_frame
	var dialogue := hud.screens.get("dialogue") as DialogueScreen
	check(dialogue != null and dialogue.visible, "the dialogue screen mounts")
	var first_line := dialogue._line.text
	dialogue.call("_advance")
	await get_tree().process_frame
	check(dialogue._line.text != first_line, "dialogue advances a line")
	dialogue.call("_advance")
	await get_tree().process_frame
	check(_find_button(dialogue, "Train as a Tank") != null, "the trainer offers the class action")
	dialogue.call("_run_action")
	await get_tree().process_frame
	check(profile.class_id == "tank" and profile.subclass_id == "tank_fire", "training changes class")
	check(hud.current_screen == "", "training closes the conversation")

	# Completing the checklist unlocks the board and pays once.
	GameState.mark_tutorial("deploy")
	check(GameState.tutorial_complete(), "five steps complete First Light")
	var shards_before := profile.shards
	check(GameState.claim_tutorial_reward(), "the First Light reward is claimable")
	check(profile.shards == shards_before + GameState.TUTORIAL_REWARD, "the reward pays shards")
	check(not GameState.claim_tutorial_reward(), "the reward pays only once")
	hud.open_screen("missions")
	await get_tree().process_frame
	var open_deploy := _find_button(hud.screens["missions"], "Deploy")
	check(open_deploy != null and not open_deploy.disabled, "the board opens after First Light")
	hud.close_screen()
	await get_tree().process_frame
	check(not hud.tutorial_panel.visible, "the checklist hides when complete")

	# The training range tallies damage and resets through one path.
	var range := TrainingRange.new()
	range.reset_range()
	range._on_player_damage(120.0)
	range._on_player_damage(80.0)
	check(is_equal_approx(range.total_damage, 200.0), "the training range tallies damage")
	check(range.dps() >= 0.0, "the training range reports a DPS figure")
	range.reset_range()
	check(is_zero_approx(range.total_damage), "the tally resets")
	range.free()

	# New profile fields survive the save round trip and the schema-2 migration.
	profile.tutorial["move"] = true
	profile.quest_claimed = true
	profile.transmog["primary"] = "emberwood_staff" if GearDB.get_weapon("emberwood_staff") != null else profile.transmog.get("primary", "")
	var parsed: Dictionary = JSON.parse_string(JSON.stringify(profile.to_dict()))
	var restored := PlayerProfile.from_dict(parsed)
	check(bool(restored.tutorial.get("move", false)), "save keeps tutorial progress")
	check(restored.quest_claimed, "save keeps the claimed reward")
	check(str(restored.transmog.get("primary", "")) == str(profile.transmog.get("primary", "")), "save keeps transmog")
	var migrated: Dictionary = SaveSystem._migrate({"class_id": "mage"}, 2)
	check(migrated.has("tutorial") and migrated.has("transmog"), "schema 2 -> 3 migration adds hub fields")

	hud.queue_free()
	if is_instance_valid(npc):
		npc.queue_free()
	await get_tree().process_frame
	GameState.profile = previous_profile
	SaveSystem.save_path = previous_save_path
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://test_hub_increment.json"))


func _find_button(node: Node, prefix: String) -> Button:
	for child in node.get_children():
		var button := child as Button
		if button != null and button.visible and button.text.begins_with(prefix):
			return button
		var nested := _find_button(child, prefix)
		if nested != null:
			return nested
	return null


func _test_glassfall() -> void:
	var previous_save_path := SaveSystem.save_path
	var previous_profile := GameState.profile
	var previous_location := GameState.location
	SaveSystem.save_path = "user://test_glassfall.json"

	# --- content ------------------------------------------------------------
	check(ContentDB.all_destinations().size() == 2, "two destinations exist")
	check(ContentDB.destination("glassfall").get("faction", "") == "Stormbound", "Glassfall belongs to the Stormbound")
	check(ContentDB.missions_for_destination("emberfall").size() == 1, "the Bastion still posts one activity")
	var missions := ContentDB.missions_for_destination("glassfall")
	check(missions.size() == 3, "Glassfall posts three activities")
	var by_id := {}
	for mission in missions:
		by_id[mission.id] = mission
	check(by_id.has("breakwater") and by_id.has("sunken_choir") and by_id.has("storms_eye"), "the Glassfall arc is complete")
	check(by_id["storms_eye"].boss_id == "hollow_tide", "Storm's Eye ends on the Hollow Tide")
	check(by_id["sunken_choir"].requires_mission == "breakwater", "the choir follows the landing")
	check(by_id["storms_eye"].requires_mission == "sunken_choir", "the storm follows the choir")
	check(by_id["breakwater"].marks_reward > 0 and by_id["breakwater"].rep_reward > 0, "Glassfall activities pay Marks and standing")
	var boss_def := ContentDB.get_enemy("hollow_tide")
	check(boss_def != null and boss_def.is_boss and boss_def.summon_id == "tide_marauder", "the Hollow Tide is a two-phase boss")
	check(ContentDB.get_enemy("drowned_choir").archetype == "elite", "the Drowned Choir is an elite")
	var faction_enemies := 0
	for enemy_id in ["tide_marauder", "salt_stalker", "reef_brute", "storm_herald", "drowned_choir"]:
		if ContentDB.get_enemy(enemy_id) != null:
			faction_enemies += 1
	check(faction_enemies == 5, "the Stormbound field five archetypes")
	check(GearDB.get_weapon("tidecallers_trident") != null and GearDB.get_weapon("tidecallers_trident").family == "trident", "the trident family exists")
	check(GearDB.get_armor("mage_tidecaller_chest") != null, "the Tidecaller set exists")
	check(GearDB.get_armor("tank_breakwater_helmet") != null, "the Breakwater set exists")
	check(GearDB.get_armor("rogue_saltwalker_legs") != null, "the Saltwalker set exists")

	# --- market and reputation ---------------------------------------------
	var profile := PlayerProfile.new()
	profile.class_id = "tank"
	profile.subclass_id = "tank_lightning"
	profile.ensure_valid()
	GameState.profile = profile
	GameState.location = "glassfall"
	check(TideMarket.rank_for(0) == 0 and TideMarket.rank_name(0) == "Stranded", "standing starts at Stranded")
	check(TideMarket.rank_for(150) == 1 and TideMarket.rank_name(150) == "Tidefriend", "150 standing is Tidefriend")
	check(TideMarket.rank_for(400) == 2, "400 standing is Stormsworn")
	check(TideMarket.next_rank_at(0) == 120, "the next rank threshold is exposed")
	var offers := TideMarket.offers(profile)
	check(offers.size() == 5, "a tank sees four set pieces and the trident")
	check(TideMarket.buy(profile, "tank_breakwater_chest").begins_with("Requires"), "rank gates the set")
	profile.reputation["glassfall"] = 150
	profile.marks = 200
	var items_before := profile.inventory.items.size()
	check(TideMarket.buy(profile, "tank_breakwater_chest") == "", "standing and Marks buy a set piece")
	check(profile.marks == 90, "Marks are spent")
	check(profile.inventory.items.size() == items_before + 1, "the purchase enters the inventory")
	check(TideMarket.buy(profile, "tidecallers_trident").begins_with("Requires"), "the trident waits for Stormsworn")
	profile.reputation["glassfall"] = 500
	profile.marks = 300
	check(TideMarket.buy(profile, "tidecallers_trident") == "", "Stormsworn can buy the trident")
	check(profile.inventory.owns_weapon("tidecallers_trident"), "the trident is owned")
	check(TideMarket.buy(profile, "tidecallers_trident") == "Not enough Tideglass Marks", "a second trident needs Marks")

	# --- mission gating and rewards -----------------------------------------
	profile.reputation["glassfall"] = 0
	profile.marks = 0
	profile.completed_missions.clear()
	for step in GameState.TUTORIAL_STEPS:
		profile.tutorial[str(step["id"])] = true
	check(GameState.mission_locked_reason(by_id["breakwater"]) == "", "the landing is open")
	check(GameState.mission_locked_reason(by_id["sunken_choir"]).contains("Breakwater"), "the choir waits for the landing")
	GameState.finish_mission("breakwater")
	check(profile.marks == 40, "finishing pays Marks")
	check(profile.reputation["glassfall"] == 60, "finishing pays standing")
	check(GameState.mission_completed("breakwater"), "the clear is recorded")
	check(GameState.mission_locked_reason(by_id["sunken_choir"]) == "", "clearing opens the next activity")
	check(GameState.mission_locked_reason(by_id["storms_eye"]).contains("Sunken Choir"), "the storm still waits for the choir")

	# --- persistence --------------------------------------------------------
	var parsed: Dictionary = JSON.parse_string(JSON.stringify(profile.to_dict()))
	var restored := PlayerProfile.from_dict(parsed)
	check(restored.marks == 40, "save keeps Marks")
	check(int(restored.reputation.get("glassfall", 0)) == 60, "save keeps standing")
	check("breakwater" in restored.completed_missions, "save keeps cleared activities")
	var migrated: Dictionary = SaveSystem._migrate({"class_id": "mage"}, 3)
	check(migrated.has("marks") and migrated.has("reputation") and migrated.has("completed_missions"), "schema 3 -> 4 adds Glassfall fields")
	var runner := MissionRunner.new()
	add_child(runner)
	runner.mission = by_id["breakwater"]
	runner._spawn_boss()
	check(runner.state == "complete" and runner.boss == null, "a bossless activity completes on its last wave")
	runner.queue_free()

	# --- board and vendor screens ------------------------------------------
	profile.reputation["glassfall"] = 150
	profile.marks = 200
	var hud := HUD.new()
	hud.setup(self, null)
	add_child(hud)
	await get_tree().process_frame
	check(not hud.tutorial_panel.visible, "the First Light checklist is Bastion-only")
	hud.open_screen("missions")
	await get_tree().process_frame
	var board := hud.screens.get("missions") as MissionSelectScreen
	check(board != null and board.visible, "the outpost board mounts")
	check(_find_label(board, "Breakwater Landing") != null, "the board lists the landing")
	check(_find_label(board, "Cinder Vault") == null, "the outpost board does not list the Cinder Vault")
	check(_find_button(board, "Deploy") != null, "the cleared landing is deployable")
	check(_find_button(board, "Locked") != null, "the locked storm is shown")
	hud.close_screen()
	await get_tree().process_frame
	hud.open_screen("tide_vendor")
	await get_tree().process_frame
	var vendor := hud.screens.get("tide_vendor") as TideVendorScreen
	check(vendor != null and vendor.visible, "the tide broker mounts")
	check(_find_label(vendor, "Tideglass Marks") != null, "the broker shows the currency")
	check(_find_label(vendor, "Standing") != null, "the broker shows standing")
	check(_find_button(vendor, "Buy") != null, "the broker sells to qualified players")
	hud.close_screen()
	await get_tree().process_frame
	hud.open_screen("map")
	await get_tree().process_frame
	var map := hud.screens.get("map") as MapScreen
	check(map != null and map.visible, "wayfinding mounts")
	check(_find_label(map, "Emberfall Bastion") != null, "the map lists the Bastion")
	check(_find_label(map, "Glassfall Outpost") != null, "the map lists Glassfall")
	check(_find_label(map, "Activities · Glassfall Outpost") != null, "the map lists local activities")
	check(_find_label(map, "Cinder Vault") == null, "the outpost map does not list the Cinder Vault")
	check(_find_button(map, "Current location") != null, "the map marks the current destination")
	check(_find_button(map, "Locked") != null, "the map shows the locked storm")
	hud.close_screen()
	await get_tree().process_frame

	hud.queue_free()
	await get_tree().process_frame
	GameState.profile = previous_profile
	GameState.location = previous_location
	SaveSystem.save_path = previous_save_path
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://test_glassfall.json"))


func _find_label(node: Node, prefix: String) -> Label:
	for child in node.get_children():
		var label := child as Label
		if label != null and label.visible and label.text.begins_with(prefix):
			return label
		var nested := _find_label(child, prefix)
		if nested != null:
			return nested
	return null


func _find_label_containing(node: Node, text: String) -> Label:
	for child in node.get_children():
		var label := child as Label
		if label != null and label.visible and label.text.contains(text):
			return label
		var nested := _find_label_containing(child, text)
		if nested != null:
			return nested
	return null


func _has_mouse_binding(action: String, button: int) -> bool:
	for event in InputMap.action_get_events(action):
		if event is InputEventMouseButton and (event as InputEventMouseButton).button_index == button:
			return true
	return false


func _test_save() -> void:
	var profile := PlayerProfile.new()
	profile.class_id = "tank"
	profile.subclass_id = "tank_lightning"
	profile.aspects = ["grounded", "chain_wall"]
	GearDB.full_loadout(profile)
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
		player = Player.new()
		player.set_spawn_point(Vector3.ZERO)
		add_child(player)
	check(player != null and player.camera_rig != null, "a player exists for the camera check")
	if player == null or player.camera_rig == null:
		return
	player.camera_rig.set_first_person(true)
	check(player.camera_rig.first_person, "first person mode toggles")
	player.camera_rig.set_first_person(false)
	check(not player.camera_rig.first_person, "third person mode toggles")
