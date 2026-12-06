class_name HUD
extends CanvasLayer

## In-world HUD plus the screen router. Everything is built in code so there is one
## place to read the whole interface.

var main: Node = null
var player: Player = null
var mission: MissionDef = null

var screens := {}
var current_screen := ""

var health_bar: ProgressBar
var shield_bar: ProgressBar
var shield_label: Label
var health_label: Label
var objective_label: Label
var super_bar: ProgressBar
var ability_bars := {}
var ability_labels := {}
var boss_panel: PanelContainer
var boss_bar: ProgressBar
var boss_label: Label
var toast_box: VBoxContainer
var crosshair: Label
var death_overlay: Control
var damage_flash: ColorRect
var level_label: Label
var power_label: Label
var loot_label: Label
var tutorial_panel: PanelContainer
var tutorial_list: VBoxContainer

var _root: Control
var _ability_row: HBoxContainer
var _flash_alpha := 0.0
var _last_health := 0.0


func _ready() -> void:
	layer = 10
	process_mode = Node.PROCESS_MODE_ALWAYS
	_build()
	_connect_signals()
	_refresh_static()


func setup(main_ref: Node, player_ref: Player) -> void:
	main = main_ref
	player = player_ref


func _build() -> void:
	_root = Control.new()
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UIKit.full_rect(_root)
	add_child(_root)

	# Sits under the HUD text so a hit tints the world, not the interface.
	damage_flash = ColorRect.new()
	damage_flash.color = Color(0.55, 0.03, 0.06, 0.0)
	damage_flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UIKit.full_rect(damage_flash)
	_root.add_child(damage_flash)

	# --- Health (bottom left) ------------------------------------------------
	var health_panel := VBoxContainer.new()
	health_panel.add_theme_constant_override("separation", 4)
	health_panel.position = Vector2(28, 0)
	health_panel.anchor_top = 1.0
	health_panel.anchor_bottom = 1.0
	health_panel.offset_top = -150
	health_panel.offset_bottom = -28
	health_panel.offset_left = 28
	health_panel.custom_minimum_size = Vector2(320, 0)
	_root.add_child(health_panel)

	health_label = UIKit.label("190 / 190", 14, UIKit.TEXT)
	health_panel.add_child(health_label)
	health_bar = UIKit.bar(Color("#d9596a"), 16)
	health_panel.add_child(health_bar)
	shield_bar = UIKit.bar(Elements.color_of(Elements.ICE), 7)
	shield_bar.value = 0
	health_panel.add_child(shield_bar)
	# Element shields are colour-coded; the name keeps them readable without colour.
	shield_label = UIKit.label("Shield", 10, UIKit.MUTED)
	shield_label.visible = false
	health_panel.add_child(shield_label)
	var regen_hint := UIKit.muted("Regenerates after a few seconds out of combat", 11)
	health_panel.add_child(regen_hint)

	# --- Abilities (bottom centre) -------------------------------------------
	_ability_row = HBoxContainer.new()
	_ability_row.add_theme_constant_override("separation", 10)
	_ability_row.anchor_left = 0.5
	_ability_row.anchor_right = 0.5
	_ability_row.anchor_top = 1.0
	_ability_row.anchor_bottom = 1.0
	_ability_row.offset_top = -104
	_ability_row.offset_bottom = -32
	_ability_row.offset_left = -170
	_ability_row.offset_right = 170
	_root.add_child(_ability_row)
	for entry in [["grenade", "G · GRENADE"], ["melee", "Q · MELEE"], ["class", "F · CLASS"], ["super", "R · SUPER"]]:
		var box := VBoxContainer.new()
		box.add_theme_constant_override("separation", 3)
		box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var label := UIKit.label(str(entry[1]), 10, UIKit.MUTED)
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		box.add_child(label)
		var bar := UIKit.bar(UIKit.ACCENT, 9)
		bar.value = 0.0 if entry[0] == "super" else 100.0
		box.add_child(bar)
		ability_bars[str(entry[0])] = bar
		ability_labels[str(entry[0])] = label
		_ability_row.add_child(box)

	# --- Objective (top centre) ---------------------------------------------
	objective_label = UIKit.label("Emberfall Bastion", 17, UIKit.TEXT)
	objective_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	objective_label.anchor_left = 0.5
	objective_label.anchor_right = 0.5
	objective_label.offset_left = -320
	objective_label.offset_right = 320
	objective_label.offset_top = 22
	objective_label.offset_bottom = 52
	_root.add_child(objective_label)

	# --- Boss bar (under objective) -----------------------------------------
	boss_panel = UIKit.panel(Color(0.05, 0.03, 0.06, 0.82), UIKit.DANGER)
	boss_panel.anchor_left = 0.5
	boss_panel.anchor_right = 0.5
	boss_panel.offset_left = -300
	boss_panel.offset_right = 300
	boss_panel.offset_top = 58
	boss_panel.offset_bottom = 120
	boss_panel.visible = false
	_root.add_child(boss_panel)
	var boss_box := VBoxContainer.new()
	boss_panel.add_child(boss_box)
	boss_label = UIKit.label("Vault Warden", 15, UIKit.DANGER)
	boss_box.add_child(boss_label)
	boss_bar = UIKit.bar(UIKit.DANGER, 12)
	boss_bar.value = 100
	boss_box.add_child(boss_bar)

	# --- Level / power (top right) ------------------------------------------
	var stats_box := VBoxContainer.new()
	stats_box.anchor_left = 1.0
	stats_box.anchor_right = 1.0
	stats_box.offset_left = -260
	stats_box.offset_right = -28
	stats_box.offset_top = 22
	stats_box.offset_bottom = 120
	_root.add_child(stats_box)
	level_label = UIKit.label("Level 1", 15, UIKit.TEXT)
	level_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	stats_box.add_child(level_label)
	power_label = UIKit.label("Power 1", 13, UIKit.MUTED)
	power_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	stats_box.add_child(power_label)

	# --- Toasts (right) -----------------------------------------------------
	toast_box = VBoxContainer.new()
	toast_box.anchor_left = 1.0
	toast_box.anchor_right = 1.0
	toast_box.offset_left = -340
	toast_box.offset_right = -28
	toast_box.offset_top = 168
	toast_box.offset_bottom = 460
	toast_box.alignment = BoxContainer.ALIGNMENT_BEGIN
	toast_box.add_theme_constant_override("separation", 6)
	_root.add_child(toast_box)

	loot_label = UIKit.label("", 12, UIKit.ACCENT)
	loot_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	stats_box.add_child(loot_label)

	# --- First Light checklist (top left, hub only) --------------------------
	tutorial_panel = PanelContainer.new()
	tutorial_panel.add_theme_stylebox_override(
		"panel", UIKit.panel_style(Color(0.03, 0.02, 0.05, 0.8), UIKit.ACCENT, 1, 8, 12)
	)
	tutorial_panel.position = Vector2(28, 96)
	tutorial_panel.custom_minimum_size = Vector2(340, 0)
	tutorial_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(tutorial_panel)
	var tutorial_margin := MarginContainer.new()
	tutorial_margin.add_theme_constant_override("margin_left", 12)
	tutorial_margin.add_theme_constant_override("margin_right", 12)
	tutorial_margin.add_theme_constant_override("margin_top", 10)
	tutorial_margin.add_theme_constant_override("margin_bottom", 10)
	tutorial_panel.add_child(tutorial_margin)
	tutorial_list = VBoxContainer.new()
	tutorial_list.add_theme_constant_override("separation", 3)
	tutorial_margin.add_child(tutorial_list)

	# --- Crosshair ----------------------------------------------------------
	crosshair = UIKit.label("+", 22, Color(1, 1, 1, 0.55))
	crosshair.anchor_left = 0.5
	crosshair.anchor_right = 0.5
	crosshair.anchor_top = 0.5
	crosshair.anchor_bottom = 0.5
	crosshair.offset_left = -8
	crosshair.offset_right = 8
	crosshair.offset_top = -16
	crosshair.offset_bottom = 8
	crosshair.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(crosshair)

	# --- Death overlay ------------------------------------------------------
	death_overlay = Control.new()
	death_overlay.visible = false
	death_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UIKit.full_rect(death_overlay)
	_root.add_child(death_overlay)
	var death_dim := ColorRect.new()
	death_dim.color = Color(0.25, 0.02, 0.04, 0.45)
	UIKit.full_rect(death_dim)
	death_overlay.add_child(death_dim)
	var death_text := UIKit.title("YOU DIED", 52)
	death_text.add_theme_color_override("font_color", UIKit.DANGER)
	death_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	death_text.anchor_left = 0.0
	death_text.anchor_right = 1.0
	death_text.anchor_top = 0.45
	death_text.anchor_bottom = 0.55
	death_overlay.add_child(death_text)
	var death_hint := UIKit.muted("Respawning at the last checkpoint", 16)
	death_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	death_hint.anchor_left = 0.0
	death_hint.anchor_right = 1.0
	death_hint.anchor_top = 0.56
	death_hint.anchor_bottom = 0.6
	death_overlay.add_child(death_hint)

	# --- Screens ------------------------------------------------------------
	screens["start"] = _mount_screen(StartScreen.new())
	screens["inventory"] = _mount_screen(InventoryScreen.new())
	screens["subclass"] = _mount_screen(SubclassScreen.new())
	screens["pause"] = _mount_screen(PauseScreen.new())
	screens["missions"] = _mount_screen(MissionSelectScreen.new())
	screens["vendor"] = _mount_screen(VendorScreen.new())
	screens["dialogue"] = _mount_screen(DialogueScreen.new())
	screens["vault"] = _mount_screen(VaultScreen.new())
	screens["map"] = _mount_screen(MapScreen.new())
	screens["tide_vendor"] = _mount_screen(TideVendorScreen.new())


func _mount_screen(screen: UIScreen) -> UIScreen:
	add_child(screen)
	screen.setup(self)
	return screen


func _connect_signals() -> void:
	EventBus.player_health_changed.connect(_on_health_changed)
	EventBus.cooldown_changed.connect(_on_cooldown_changed)
	EventBus.super_gained.connect(_on_super_gained)
	EventBus.objective_changed.connect(_on_objective_changed)
	EventBus.boss_spawned.connect(_on_boss_spawned)
	EventBus.boss_health_changed.connect(_on_boss_health_changed)
	EventBus.boss_defeated.connect(_on_boss_defeated)
	EventBus.notify.connect(_toast)
	EventBus.loot_dropped.connect(_on_loot_dropped)
	EventBus.player_leveled.connect(_on_level_up)
	EventBus.player_died.connect(_on_player_died)
	EventBus.player_respawned.connect(_on_player_respawned)
	EventBus.player_stats_changed.connect(_refresh_static)
	EventBus.screen_requested.connect(open_screen)
	EventBus.dialogue_requested.connect(open_dialogue)
	EventBus.tutorial_changed.connect(_on_tutorial_changed)
	EventBus.mission_completed.connect(_on_mission_completed)


func _refresh_static() -> void:
	if player == null:
		player = _resolve_player()
	if GameState.profile == null:
		return
	var hero_name := GameState.profile.character_name.strip_edges()
	if hero_name == "":
		hero_name = "Wanderer"
	level_label.text = "%s · Level %d" % [hero_name, GameState.profile.level]
	power_label.text = "Power %.0f" % GameState.profile.power_level()
	if player != null:
		health_label.text = "%d / %d" % [roundi(player.health.current), roundi(player.health.max_health)]
		health_bar.value = player.health.fraction() * 100.0
	refresh_tutorial()


func _resolve_player() -> Player:
	if main != null and main.has_method("get_player"):
		return main.call("get_player") as Player
	return null


func set_mission(mission_def: MissionDef) -> void:
	mission = mission_def
	boss_panel.visible = false
	refresh_tutorial()


func refresh_tutorial() -> void:
	if tutorial_panel == null or tutorial_list == null:
		return
	var profile := GameState.profile
	var complete := GameState.tutorial_complete()
	tutorial_panel.visible = (
		mission == null and profile != null and not complete and GameState.location == "emberfall"
	)
	if not tutorial_panel.visible:
		return
	UIKit.clear(tutorial_list)
	tutorial_list.add_child(UIKit.label("First Light", 14, UIKit.ACCENT))
	for step in GameState.TUTORIAL_STEPS:
		var done := bool(profile.tutorial.get(str(step["id"]), false))
		tutorial_list.add_child(UIKit.label(
			"%s %s" % ["✓" if done else "•", step["text"]],
			12,
			UIKit.ACCENT if done else UIKit.MUTED
		))
	tutorial_list.add_child(UIKit.muted(
		"The board is open. Deploy to finish First Light." if GameState.tutorial_ready_to_deploy()
		else "Mara waits by the board. It opens when the list is done.",
		11
	))


func open_dialogue(conversation_id: String) -> void:
	var screen := screens.get("dialogue") as DialogueScreen
	if screen == null or not DialogueDB.has_conversation(conversation_id):
		return
	screen.start(conversation_id)
	open_screen("dialogue")


func _on_tutorial_changed(step: String) -> void:
	refresh_tutorial()
	for entry in GameState.TUTORIAL_STEPS:
		if str(entry["id"]) == step:
			_toast("First Light: %s" % entry["text"], UIKit.ACCENT)
			return


func _on_health_changed(current: float, maximum: float, shield: float, shield_element: int) -> void:
	var intensity := clampf(float(GameState.settings().get("hit_flash", 0.6)), 0.0, 1.0)
	if _last_health > 0.0 and current < _last_health:
		var fraction := clampf((_last_health - current) / maxf(maximum, 1.0), 0.0, 1.0)
		_flash_alpha = maxf(_flash_alpha, clampf(fraction * 2.2, 0.0, 1.0) * intensity)
	_last_health = current
	health_bar.value = clampf(current / maxf(maximum, 0.001), 0.0, 1.0) * 100.0
	health_label.text = "%d / %d" % [roundi(current), roundi(maximum)]
	shield_bar.value = clampf(shield, 0.0, 100.0)
	shield_bar.visible = shield > 0.0
	shield_label.visible = shield > 0.0
	shield_label.text = "Shield · %s" % Elements.name_of(shield_element)
	var fill := shield_bar.get_theme_stylebox("fill") as StyleBoxFlat
	if fill != null and shield_element != Elements.NONE:
		fill.bg_color = Elements.color_of(shield_element)


func _on_cooldown_changed(ability_id: String, remaining: float, total: float) -> void:
	if not ability_bars.has(ability_id):
		return
	var bar: ProgressBar = ability_bars[ability_id]
	bar.value = clampf(1.0 - remaining / maxf(total, 0.001), 0.0, 1.0) * 100.0


func _on_super_gained(amount: float) -> void:
	if ability_bars.has("super"):
		var bar: ProgressBar = ability_bars["super"]
		bar.value = amount
		var fill := bar.get_theme_stylebox("fill") as StyleBoxFlat
		if fill != null:
			fill.bg_color = UIKit.ACCENT if amount >= 100.0 else Palette.ARCANE


func _process(delta: float) -> void:
	if damage_flash == null:
		return
	if _flash_alpha > 0.0:
		_flash_alpha = maxf(_flash_alpha - delta * 2.6, 0.0)
		damage_flash.color.a = _flash_alpha * 0.5


func _on_objective_changed(text: String) -> void:
	objective_label.text = text


func _on_boss_spawned(_boss: Node, display_name: String) -> void:
	boss_panel.visible = true
	boss_label.text = display_name
	boss_bar.value = 100.0


func _on_boss_health_changed(current: float, maximum: float, phase: int) -> void:
	boss_bar.value = clampf(current / maxf(maximum, 0.001), 0.0, 1.0) * 100.0
	boss_label.text = "%s%s" % [mission.boss_name if mission != null else "Boss", "" if phase == 1 else " · PHASE II"]


func _on_boss_defeated() -> void:
	boss_panel.visible = false


func _on_mission_completed(_mission_id: String) -> void:
	_toast("Mission complete — returning to the Bastion", UIKit.ACCENT)


func _toast(text: String, color: Color = UIKit.TEXT) -> void:
	if toast_box == null:
		return
	while toast_box.get_child_count() >= 4:
		var oldest := toast_box.get_child(0)
		toast_box.remove_child(oldest)
		oldest.queue_free()
	var label := UIKit.label(text, 14, color)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	toast_box.add_child(label)
	var timer := get_tree().create_timer(3.6)
	timer.timeout.connect(_expire_toast.bind(label))


func _expire_toast(node) -> void:
	# The label may already have been dropped by the cap, so this cannot be typed.
	if is_instance_valid(node):
		node.queue_free()


func _on_loot_dropped(item) -> void:
	var instance := item as ItemInstance
	if instance == null:
		return
	loot_label.text = "Loot: %s (P%d %s)" % [instance.display_name(), instance.power, instance.rarity_name()]
	loot_label.add_theme_color_override("font_color", instance.rarity_color())
	_toast(
		"%s found — %s P%d" % [instance.rarity_name(), instance.display_name(), instance.power],
		instance.rarity_color()
	)


func _on_level_up(level: int) -> void:
	_toast("Level %d" % level, UIKit.ACCENT)
	_refresh_static()


func _on_player_died() -> void:
	death_overlay.visible = true


func _on_player_respawned() -> void:
	death_overlay.visible = false


# --- screen router -------------------------------------------------------------

func open_screen(name: String) -> void:
	if not screens.has(name):
		return
	if current_screen == name:
		close_screen()
		return
	for key in screens.keys():
		(screens[key] as UIScreen).visible = false
	var screen: UIScreen = screens[name]
	screen.visible = true
	# The in-world HUD must not show through the dimmed backdrop.
	_root.visible = false
	current_screen = name
	GameState.set_ui_open(true)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	screen.refresh()
	screen.focus_default()


func close_screen() -> void:
	for key in screens.keys():
		(screens[key] as UIScreen).visible = false
	current_screen = ""
	_root.visible = true
	GameState.set_ui_open(false)
	if not GameState.ui_open and GameState.wants_mouse_capture():
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func toggle_screen(name: String) -> void:
	if current_screen == name:
		close_screen()
	else:
		open_screen(name)


func _input(event: InputEvent) -> void:
	if GameState.binding_capture:
		return
	# The title screen owns Escape and the game shortcuts until a journey starts.
	if current_screen == "start":
		return
	if event.is_action_pressed("pause"):
		if current_screen != "":
			close_screen()
		else:
			open_screen("pause")
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("inventory") and (current_screen == "" or current_screen == "inventory"):
		toggle_screen("inventory")
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("subclass") and (current_screen == "" or current_screen == "subclass"):
		toggle_screen("subclass")
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("mission_board") and (current_screen == "" or current_screen == "missions"):
		toggle_screen("missions")
		get_viewport().set_input_as_handled()
