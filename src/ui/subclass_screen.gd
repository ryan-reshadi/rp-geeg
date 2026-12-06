class_name SubclassScreen
extends UIScreen

## Class and subclass customisation: pick the class, pick the element, then choose two
## aspects and two fragments from that element's pool. Class abilities never change.

var _class_id := "mage"
var _subclass_id := "mage_fire"
var _aspects: Array[String] = []
var _fragments: Array[String] = []

var _class_column: VBoxContainer
var _element_column: VBoxContainer
var _detail_column: VBoxContainer
var _summary: VBoxContainer
var _class_buttons := {}
var _element_buttons := {}
var _aspect_buttons := {}
var _fragment_buttons := {}
var _focus_hint := ""


func _build() -> void:
	body.add_child(UIKit.title("Subclass"))
	body.add_child(UIKit.muted("Classes own one class ability that never changes. Elements rebuild the super, the charged melee, the grenade, the aspects and the fragments."))

	var columns := HBoxContainer.new()
	columns.add_theme_constant_override("separation", 18)
	columns.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_child(columns)

	_class_column = VBoxContainer.new()
	_class_column.custom_minimum_size = Vector2(220, 0)
	_class_column.add_theme_constant_override("separation", 8)
	columns.add_child(_class_column)

	_element_column = VBoxContainer.new()
	_element_column.custom_minimum_size = Vector2(300, 0)
	_element_column.add_theme_constant_override("separation", 8)
	columns.add_child(_element_column)

	_detail_column = VBoxContainer.new()
	_detail_column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_detail_column.add_theme_constant_override("separation", 8)
	columns.add_child(_detail_column)

	_summary = VBoxContainer.new()
	body.add_child(_summary)

	var footer := HBoxContainer.new()
	footer.add_theme_constant_override("separation", 8)
	body.add_child(footer)
	footer.add_child(UIKit.button("Apply", _apply))
	footer.add_child(UIKit.button("Close  ·  Esc", close))


func refresh() -> void:
	if GameState.profile != null:
		_class_id = GameState.profile.class_id
		_subclass_id = GameState.profile.subclass_id
		_aspects = GameState.profile.aspects.duplicate()
		_fragments = GameState.profile.fragments.duplicate()
	if _focus_hint == "":
		_focus_hint = "class:%s" % _class_id
	_rebuild()


func focus_default() -> void:
	_apply_focus_hint()
	if get_viewport().gui_get_focus_owner() == null:
		super.focus_default()


func _rebuild() -> void:
	_build_classes()
	_build_elements()
	_build_detail()
	_build_summary()
	_apply_focus_hint()


## Rebuilds replace every button, so focus is restored by logical target instead.
func _apply_focus_hint() -> void:
	if _focus_hint == "":
		return
	var parts := _focus_hint.split(":", true, 1)
	var kind := parts[0]
	var id := parts[1] if parts.size() > 1 else ""
	var button: Button = null
	match kind:
		"class":
			button = _class_buttons.get(id)
		"element":
			button = _element_buttons.get(id)
		"aspect":
			button = _aspect_buttons.get(id)
		"fragment":
			button = _fragment_buttons.get(id)
	if button != null and is_instance_valid(button) and not button.disabled:
		button.grab_focus()


func _build_classes() -> void:
	UIKit.clear(_class_column)
	_class_buttons.clear()
	var sigil := UIKit.texture_rect("res://assets/ui/sigil_%s.jpg" % _class_id, Vector2(0, 150), 0.85)
	_class_column.add_child(sigil)
	_class_column.add_child(UIKit.label("Class", 16, UIKit.MUTED))
	for class_def in ContentDB.all_classes():
		var button := UIKit.button("%s · %s" % [class_def.display_name, class_def.role])
		button.add_theme_color_override("font_color", class_def.accent)
		button.pressed.connect(_pick_class.bind(class_def.id))
		_class_column.add_child(button)
		_class_buttons[class_def.id] = button
	var current := ContentDB.get_class_def(_class_id)
	if current != null:
		_class_column.add_child(UIKit.spacer(6))
		_class_column.add_child(UIKit.label(current.class_ability_name, 15, UIKit.ACCENT))
		_class_column.add_child(UIKit.muted(current.class_ability_desc))
		_class_column.add_child(UIKit.muted("Movement: %s" % _movement_blurb(current.id)))


func _movement_blurb(class_id: String) -> String:
	match class_id:
		"mage":
			return "blink dash, hover glide, double jump"
		"tank":
			return "heavy momentum, fall tolerance, single jump"
		"rogue":
			return "triple jump, wall-kick, fastest base speed"
		_:
			return ""


func _build_elements() -> void:
	UIKit.clear(_element_column)
	_element_buttons.clear()
	_element_column.add_child(UIKit.label("Element", 16, UIKit.MUTED))
	for subclass in ContentDB.subclasses_for_class(_class_id):
		var button := UIKit.button(subclass.display_name)
		button.add_theme_color_override("font_color", subclass.color())
		if subclass.id == _subclass_id:
			button.add_theme_color_override("font_color", UIKit.ACCENT)
			button.text = "%s  ✓" % subclass.display_name
		button.pressed.connect(_pick_subclass.bind(subclass.id))
		_element_column.add_child(button)
		_element_buttons[subclass.id] = button


func _build_detail() -> void:
	UIKit.clear(_detail_column)
	_aspect_buttons.clear()
	_fragment_buttons.clear()
	var subclass := ContentDB.get_subclass(_subclass_id)
	if subclass == null:
		return
	_detail_column.add_child(UIKit.label(
		"%s  ·  %s" % [subclass.display_name, Elements.name_of(subclass.element)],
		22, subclass.color()
	))
	_detail_column.add_child(UIKit.muted(subclass.description))

	_add_block("Super — %s" % subclass.super_name, subclass.super_desc)
	_add_block("Charged melee — %s" % subclass.melee_name, subclass.melee_desc)
	_add_block("Grenade — %s" % subclass.grenade_name, subclass.grenade_desc)

	_detail_column.add_child(UIKit.spacer(4))
	# Two pools side by side keep the whole screen above the fold.
	var pools := HBoxContainer.new()
	pools.add_theme_constant_override("separation", 24)
	_detail_column.add_child(pools)

	var aspect_column := VBoxContainer.new()
	aspect_column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	aspect_column.add_theme_constant_override("separation", 6)
	pools.add_child(aspect_column)
	aspect_column.add_child(UIKit.label("Aspects · pick 2 of 3", 15, UIKit.MUTED))
	for aspect in subclass.aspects:
		var button := UIKit.button(aspect.display_name)
		button.toggle_mode = true
		button.button_pressed = aspect.id in _aspects
		button.tooltip_text = aspect.description
		button.pressed.connect(_toggle_aspect.bind(aspect.id))
		aspect_column.add_child(button)
		_aspect_buttons[aspect.id] = button
		aspect_column.add_child(UIKit.muted(aspect.description))

	var fragment_column := VBoxContainer.new()
	fragment_column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	fragment_column.add_theme_constant_override("separation", 6)
	pools.add_child(fragment_column)
	fragment_column.add_child(UIKit.label("Fragments · pick 2 of 3", 15, UIKit.MUTED))
	for fragment in ContentDB.fragments_for_element(subclass.element):
		var fragment_button := UIKit.button(fragment.display_name)
		fragment_button.toggle_mode = true
		fragment_button.button_pressed = fragment.id in _fragments
		fragment_button.pressed.connect(_toggle_fragment.bind(fragment.id))
		fragment_column.add_child(fragment_button)
		_fragment_buttons[fragment.id] = fragment_button
		fragment_column.add_child(UIKit.muted(fragment.description))


func _add_block(title: String, description: String) -> void:
	_detail_column.add_child(UIKit.label(title, 14, UIKit.ACCENT))
	_detail_column.add_child(UIKit.muted(description))


func _build_summary() -> void:
	UIKit.clear(_summary)
	var preview := PlayerProfile.new()
	preview.class_id = _class_id
	preview.subclass_id = _subclass_id
	preview.aspects = _aspects.duplicate()
	preview.fragments = _fragments.duplicate()
	preview.inventory = GameState.profile.inventory if GameState.profile != null else PlayerInventory.new()
	preview.ensure_valid()
	var stats := PlayerStats.build(preview)
	var parts: Array[String] = []
	for key in PlayerStats.STAT_KEYS:
		parts.append("%s %d" % [PlayerStats.STAT_LABELS[key], int(stats.values[key])])
	var class_def := ContentDB.get_class_def(_class_id)
	_summary.add_child(UIKit.muted(
		"Health %.0f · Resist %d%% · Move ×%.2f  |  %s" % [
			stats.max_health(), roundi(stats.damage_resist() * 100.0), stats.move_speed_mult(), ", ".join(parts)
		]
	))
	if class_def != null:
		_summary.add_child(UIKit.muted(
			"Class ability stays %s on every element." % class_def.class_ability_name
		))


func _pick_class(class_id: String) -> void:
	_focus_hint = "class:%s" % class_id
	_class_id = class_id
	_subclass_id = "%s_%s" % [class_id, Elements.to_string_key(_current_element())]
	var target := ContentDB.get_subclass(_subclass_id)
	if target == null:
		var options := ContentDB.subclasses_for_class(class_id)
		if not options.is_empty():
			_subclass_id = options[0].id
	_aspects.clear()
	_fragments.clear()
	_sync_defaults()
	_rebuild()


func _pick_subclass(subclass_id: String) -> void:
	_focus_hint = "element:%s" % subclass_id
	_subclass_id = subclass_id
	var subclass := ContentDB.get_subclass(subclass_id)
	if subclass != null:
		_class_id = subclass.class_id
	_aspects.clear()
	_fragments.clear()
	_sync_defaults()
	_rebuild()


func _sync_defaults() -> void:
	var subclass := ContentDB.get_subclass(_subclass_id)
	if subclass == null:
		return
	if _aspects.is_empty():
		for aspect in subclass.aspects.slice(0, 2):
			_aspects.append(aspect.id)
	var fragment_ids: Array[String] = []
	for fragment in ContentDB.fragments_for_element(subclass.element):
		fragment_ids.append(fragment.id)
	if _fragments.is_empty():
		for fragment_id in fragment_ids.slice(0, 2):
			_fragments.append(fragment_id)


func _current_element() -> int:
	var subclass := ContentDB.get_subclass(_subclass_id)
	return subclass.element if subclass != null else Elements.FIRE


func _toggle_aspect(aspect_id: String) -> void:
	_focus_hint = "aspect:%s" % aspect_id
	if aspect_id in _aspects:
		_aspects.erase(aspect_id)
	elif _aspects.size() < 2:
		_aspects.append(aspect_id)
	else:
		_aspects.pop_front()
		_aspects.append(aspect_id)
	_rebuild()


func _toggle_fragment(fragment_id: String) -> void:
	_focus_hint = "fragment:%s" % fragment_id
	if fragment_id in _fragments:
		_fragments.erase(fragment_id)
	elif _fragments.size() < 2:
		_fragments.append(fragment_id)
	else:
		_fragments.pop_front()
		_fragments.append(fragment_id)
	_rebuild()


func _apply() -> void:
	if GameState.profile == null:
		return
	GameState.profile.class_id = _class_id
	GameState.profile.subclass_id = _subclass_id
	GameState.profile.aspects = _aspects.duplicate()
	GameState.profile.fragments = _fragments.duplicate()
	GameState.profile.ensure_valid()
	GameState.profile.inventory.autoequip(GameState.profile.class_id)
	GearDB.ensure_basic_weapon(GameState.profile)
	if hud != null and hud.player != null:
		hud.player.refresh_stats()
		hud.player.rebuild_weapon_mesh()
	SaveSystem.save_game()
	EventBus.notify.emit("Subclass updated: %s" % ContentDB.get_subclass(_subclass_id).display_name)
	close()
