class_name StartScreen
extends UIScreen

## The first surface of the game: title, continue, and a small character creator.
## Name and class are the only character choices here; element and build live in the
## existing subclass screen once the journey has begun.

const MAX_NAME_LENGTH := 20

var page := "title"

var _selected_class := "mage"
var _pending_name := "Wanderer"
var _confirm_overwrite := false
var _page_root: VBoxContainer = null
var _name_field: LineEdit = null
var _class_buttons := {}


func _build() -> void:
	_page_root = VBoxContainer.new()
	_page_root.add_theme_constant_override("separation", 12)
	_page_root.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.add_child(_page_root)
	_render()


func refresh() -> void:
	page = "title"
	_confirm_overwrite = false
	if GameState.profile != null:
		_pending_name = GameState.profile.character_name
		_selected_class = GameState.profile.class_id
	_render()


func focus_default() -> void:
	if page == "creation" and _name_field != null and is_instance_valid(_name_field):
		_name_field.grab_focus()
		return
	super.focus_default()


func name_input() -> LineEdit:
	return _name_field


func show_creation() -> void:
	_pending_name = _current_name()
	page = "creation"
	_confirm_overwrite = false
	_render()


func show_title() -> void:
	_pending_name = _current_name()
	page = "title"
	_confirm_overwrite = false
	_render()


func _render() -> void:
	if _page_root == null:
		return
	UIKit.clear(_page_root)
	_name_field = null
	_class_buttons.clear()
	if page == "creation":
		_build_creation()
	else:
		_build_title()
	if page == "creation" and _name_field != null:
		_name_field.call_deferred("grab_focus")


func _build_title() -> void:
	_page_root.add_child(UIKit.spacer(36))
	_page_root.add_child(UIKit.title("EMBERFALL", 54))
	_page_root.add_child(UIKit.label("A Bastion on the edge of the Cinder Vault", 18, UIKit.MUTED))
	_page_root.add_child(UIKit.spacer(20))

	var profile := GameState.profile
	if SaveSystem.loaded_existing and profile != null:
		var class_def := ContentDB.get_class_def(profile.class_id)
		var class_label := class_def.display_name if class_def != null else profile.class_id.capitalize()
		var continue_button := UIKit.button(
			"Continue  ·  %s  ·  Level %d  ·  %s" % [
				profile.character_name, profile.level, class_label
			]
		)
		continue_button.pressed.connect(_continue_game)
		_page_root.add_child(continue_button)

	var new_button := UIKit.button("New Character")
	new_button.pressed.connect(show_creation)
	_page_root.add_child(new_button)

	var quit_button := UIKit.button("Quit")
	quit_button.pressed.connect(_quit)
	_page_root.add_child(quit_button)

	_page_root.add_child(UIKit.spacer(24))
	_page_root.add_child(UIKit.muted(
		"New characters begin with a single basic weapon and nothing else. "
		+ "Gear is found in activities and bought with what you earn there."
	))
	_page_root.add_child(UIKit.spacer(8))
	_page_root.add_child(UIKit.muted(
		"WASD move  ·  Mouse look  ·  LMB light chain  ·  RMB heavy  ·  Space jump  ·  Shift sprint"
	))
	_page_root.add_child(UIKit.muted("Esc / B goes back. Settings and controls are kept between characters."))


func _build_creation() -> void:
	_page_root.add_child(UIKit.title("Create your character", 36))
	_page_root.add_child(UIKit.muted(
		"Choose a name and a class. Your class fixes the class ability and movement; "
		+ "its element is chosen later in the Subclass screen."
	))

	var columns := HBoxContainer.new()
	columns.add_theme_constant_override("separation", 24)
	columns.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_page_root.add_child(columns)

	var left := VBoxContainer.new()
	left.custom_minimum_size = Vector2(380, 0)
	left.add_theme_constant_override("separation", 8)
	columns.add_child(left)

	left.add_child(UIKit.label("Name", 16, UIKit.MUTED))
	_name_field = LineEdit.new()
	_name_field.text = _pending_name
	_name_field.placeholder_text = "Wanderer"
	_name_field.max_length = MAX_NAME_LENGTH
	_name_field.custom_minimum_size = Vector2(340, 40)
	_name_field.add_theme_font_size_override("font_size", 18)
	_name_field.add_theme_color_override("font_color", UIKit.TEXT)
	_name_field.text_changed.connect(_on_name_changed)
	left.add_child(_name_field)

	left.add_child(UIKit.spacer(8))
	left.add_child(UIKit.label("Class", 16, UIKit.MUTED))
	for class_def in ContentDB.all_classes():
		var button := UIKit.button(_class_button_text(class_def))
		button.add_theme_color_override("font_color", class_def.accent)
		# Each class card carries its own sigil, not just the selected one's.
		var sigil_path := "res://assets/ui/sigil_%s.jpg" % class_def.id
		if ResourceLoader.exists(sigil_path):
			button.icon = load(sigil_path) as Texture2D
			button.add_theme_constant_override("icon_max_width", 120)
			button.custom_minimum_size = Vector2(0, 64)
		button.pressed.connect(_pick_class.bind(class_def.id))
		left.add_child(button)
		_class_buttons[class_def.id] = button
	left.add_child(UIKit.muted(
		"You can change class later from the Subclass screen, but your starting weapon "
		+ "will always be the plain tool for the class you pick now."
	))

	var right := VBoxContainer.new()
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right.add_theme_constant_override("separation", 8)
	columns.add_child(right)

	var class_def := ContentDB.get_class_def(_selected_class)
	if class_def != null:
		var sigil := UIKit.texture_rect(
			"res://assets/ui/sigil_%s.jpg" % class_def.id, Vector2(420, 190), 0.9
		)
		sigil.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		right.add_child(sigil)
		right.add_child(UIKit.label(
			"%s  ·  %s" % [class_def.display_name, class_def.role], 30, class_def.accent
		))
		right.add_child(UIKit.muted(class_def.tagline))
		_add_detail(right, "Class ability — %s" % class_def.class_ability_name, class_def.class_ability_desc)
		_add_detail(right, "Movement", _movement_blurb(class_def.id))
		right.add_child(UIKit.muted(
			"Health %.0f  ·  Base speed %.1f  ·  %d jump%s  ·  Favoured stat %s" % [
				class_def.base_health, class_def.base_speed, class_def.jump_count,
				"" if class_def.jump_count == 1 else "s", class_def.favored_stat.capitalize()
			]
		))
		right.add_child(UIKit.muted(
			"Favoured weapons: %s" % ", ".join(class_def.weapon_families).capitalize()
		))

	var basic := GearDB.basic_weapon_for(_selected_class)
	if basic != null:
		right.add_child(UIKit.spacer(4))
		right.add_child(UIKit.label("Starting weapon — %s" % basic.display_name, 17, UIKit.ACCENT))
		right.add_child(UIKit.muted(
			"%s · %.0f damage · %.1f m reach · %.0f° arc · %.2f/s · poise %.0f" % [
				basic.family.capitalize(), basic.damage, basic.reach, basic.arc,
				basic.attacks_per_second, basic.poise
			]
		))
		right.add_child(UIKit.muted(basic.flavor))
		right.add_child(UIKit.muted(
			"You begin with this one weapon and no armour. Everything else is earned."
		))

	_page_root.add_child(UIKit.spacer(6))
	var footer := HBoxContainer.new()
	footer.add_theme_constant_override("separation", 10)
	_page_root.add_child(footer)

	var begin := UIKit.button(_begin_text())
	begin.pressed.connect(_begin)
	footer.add_child(begin)
	footer.add_child(UIKit.button("Back  ·  Esc", _back))
	if _confirm_overwrite:
		_page_root.add_child(UIKit.label(
			"Beginning again erases the current journey's gear and progress. Settings stay.",
			13, UIKit.DANGER
		))


func _add_detail(parent: VBoxContainer, title: String, body_text: String) -> void:
	parent.add_child(UIKit.label(title, 15, UIKit.ACCENT))
	parent.add_child(UIKit.muted(body_text))


func _class_button_text(class_def: ClassDef) -> String:
	var mark := "  ✓" if class_def.id == _selected_class else ""
	return "%s  ·  %s%s" % [class_def.display_name, class_def.role, mark]


func _begin_text() -> String:
	if SaveSystem.loaded_existing and not _confirm_overwrite:
		return "Begin  ·  replaces current journey"
	if _confirm_overwrite:
		return "Click again to erase current journey"
	return "Begin journey"


func _movement_blurb(class_id: String) -> String:
	match class_id:
		"mage":
			return "Blink dash, hover glide, double jump."
		"tank":
			return "Heavy momentum, fall tolerance, single jump."
		"rogue":
			return "Triple jump, wall-kick, fastest base speed."
		_:
			return ""


func _current_name() -> String:
	if _name_field != null and is_instance_valid(_name_field):
		return _name_field.text
	return _pending_name


func _on_name_changed(value: String) -> void:
	_pending_name = value


func _pick_class(class_id: String) -> void:
	_pending_name = _current_name()
	_selected_class = class_id
	_confirm_overwrite = false
	_render()


func _back() -> void:
	_pending_name = _current_name()
	page = "title"
	_confirm_overwrite = false
	_render()


func _begin() -> void:
	var cleaned := PlayerProfile.sanitize_name(_current_name())
	_pending_name = cleaned
	if SaveSystem.loaded_existing and not _confirm_overwrite:
		_confirm_overwrite = true
		_render()
		return
	if not GameState.new_character(cleaned, _selected_class):
		return
	if not SaveSystem.save_game():
		EventBus.notify.emit("Could not write the save")
	SaveSystem.loaded_existing = true
	if hud != null and hud.main != null and hud.main.has_method("begin_game"):
		hud.main.call("begin_game")
	elif hud != null:
		hud.close_screen()


func _continue_game() -> void:
	if GameState.profile == null:
		return
	if hud != null and hud.main != null and hud.main.has_method("begin_game"):
		hud.main.call("begin_game")


func _quit() -> void:
	get_tree().quit()


func _input(event: InputEvent) -> void:
	if not visible:
		return
	if event.is_action_pressed("ui_cancel"):
		if page == "creation":
			_back()
		get_viewport().set_input_as_handled()
