class_name InventoryScreen
extends UIScreen

## Loadout: browse everything owned, compare against the worn piece, equip, infuse.
## Every row and action is reachable with the d-pad or arrow keys as well as the mouse.

var _list: VBoxContainer
var _detail: VBoxContainer
var _stats: VBoxContainer
var _shards: Label
var _selected: ItemInstance = null

var _list_buttons: Array[Button] = []
var _select_buttons := {}
var _equip_button: Button = null
var _infuse_button: Button = null


func _build() -> void:
	body.add_child(UIKit.title("Loadout"))
	_shards = UIKit.label("", 14, UIKit.ACCENT)
	body.add_child(_shards)
	body.add_child(UIKit.muted(
		"Arrows / D-pad move focus · Enter / A select · Esc / Start close. Compare reads against the piece worn in the same slot."
	))

	var columns := HBoxContainer.new()
	columns.add_theme_constant_override("separation", 20)
	columns.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_child(columns)

	var left := VBoxContainer.new()
	left.custom_minimum_size = Vector2(430, 0)
	left.add_theme_constant_override("separation", 8)
	columns.add_child(left)
	left.add_child(UIKit.label("Owned gear", 16, UIKit.MUTED))
	var list_scroll := UIKit.scroll_list(430)
	left.add_child(list_scroll)
	_list = VBoxContainer.new()
	_list.add_theme_constant_override("separation", 4)
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list_scroll.add_child(_list)

	var right := VBoxContainer.new()
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right.add_theme_constant_override("separation", 8)
	columns.add_child(right)
	_detail = VBoxContainer.new()
	_detail.add_theme_constant_override("separation", 6)
	right.add_child(_detail)
	right.add_child(UIKit.spacer(10))
	_stats = VBoxContainer.new()
	_stats.add_theme_constant_override("separation", 4)
	right.add_child(_stats)

	body.add_child(UIKit.button("Close  ·  Esc", close))


func refresh() -> void:
	if GameState.profile == null:
		return
	var had_focus := _equip_button != null and is_instance_valid(_equip_button) and _equip_button.has_focus()
	_shards.text = "Ember Shards: %d   ·   Power %.0f" % [
		GameState.profile.shards, GameState.profile.power_level()
	]
	_build_list()
	_build_stats()
	if _selected == null or _selected not in GameState.profile.inventory.items:
		_selected = GameState.profile.inventory.equipped_in("primary")
	_build_detail()
	_wire_focus()
	if had_focus:
		_focus_selected()


func focus_default() -> void:
	_focus_selected()
	if get_viewport().gui_get_focus_owner() == null:
		if not _list_buttons.is_empty() and is_instance_valid(_list_buttons[0]):
			_list_buttons[0].grab_focus()
		else:
			super.focus_default()


func focus_equip() -> void:
	if _equip_button != null and is_instance_valid(_equip_button) and not _equip_button.disabled:
		_equip_button.grab_focus()


func focus_infuse() -> void:
	if _infuse_button != null and is_instance_valid(_infuse_button) and not _infuse_button.disabled:
		_infuse_button.grab_focus()


func select_item(item: ItemInstance) -> void:
	if item == null:
		return
	_selected = item
	_build_detail()
	_wire_focus()


func selected_item() -> ItemInstance:
	return _selected


func _build_list() -> void:
	UIKit.clear(_list)
	_list_buttons.clear()
	_select_buttons.clear()
	var inventory := GameState.profile.inventory
	var grouped := {
		"primary": "Primary",
		"secondary": "Secondary",
		"helmet": "Helmet",
		"chest": "Chest",
		"arms": "Arms",
		"legs": "Legs",
	}
	for slot in grouped.keys():
		_list.add_child(UIKit.label("— %s —" % grouped[slot], 12, UIKit.MUTED))
		var any := false
		for item in inventory.items:
			if item.slot() != slot:
				continue
			any = true
			var equipped := inventory.equipped_in(slot) == item
			var locked := not GameState.profile.can_equip(item)
			var button := UIKit.button(
				"%s  %s  P%d%s%s" % [
					item.rarity_name(), item.display_name(), item.power,
					"  ✓" if equipped else "", "  ·  locked" if locked else ""
				]
			)
			button.add_theme_color_override("font_color", item.rarity_color())
			button.pressed.connect(_select.bind(item))
			_list.add_child(button)
			_list_buttons.append(button)
			_select_buttons[item.instance_id] = button
		if not any:
			_list.add_child(UIKit.muted("Nothing owned"))


func _build_detail() -> void:
	UIKit.clear(_detail)
	_equip_button = null
	_infuse_button = null
	if _selected == null:
		_detail.add_child(UIKit.muted("Select a piece of gear to inspect it."))
		return
	var profile := GameState.profile
	var inventory := profile.inventory
	var equipped := inventory.equipped_in(_selected.slot()) == _selected
	var allowed := profile.can_equip(_selected)
	_detail.add_child(UIKit.label(_selected.display_name(), 24, _selected.rarity_color()))
	_detail.add_child(UIKit.label(
		"%s  ·  %s  ·  Power %d" % [_selected.rarity_name(), _selected.slot().capitalize(), _selected.power],
		14, UIKit.MUTED
	))
	_detail.add_child(UIKit.muted(_selected.describe()))
	var definition := _selected.definition()
	if definition is WeaponDef:
		var weapon := definition as WeaponDef
		_detail.add_child(UIKit.muted(
			"%s · range %s · %.0f° arc · %.2f/s · poise %.0f · crit ×%.1f · guard %.0f · weight %.1f" % [
				weapon.family.capitalize(), weapon.range_band(), weapon.arc, weapon.attacks_per_second,
				weapon.poise, weapon.crit_mult, weapon.guard, weapon.weight
			]
		))
		if weapon.element != Elements.NONE:
			_detail.add_child(UIKit.label("Element: %s" % Elements.name_of(weapon.element), 13, Elements.color_of(weapon.element)))
		_detail.add_child(UIKit.muted(weapon.flavor))
	elif definition is ArmorDef:
		var armor := definition as ArmorDef
		_detail.add_child(UIKit.muted(armor.flavor))
		if armor.exotic:
			_detail.add_child(UIKit.label("Exotic armor", 13, Color("#ff8a4a")))
	for perk in _selected.perks():
		_detail.add_child(UIKit.label("• %s — %s" % [perk.display_name, perk.description], 13, UIKit.ACCENT))

	if not allowed:
		_detail.add_child(UIKit.label(
			"Belongs to the %s class — cannot be equipped by a %s." % [
				_selected.class_id().capitalize(), profile.class_id.capitalize()
			],
			13, UIKit.DANGER
		))

	_build_compare()

	_detail.add_child(UIKit.spacer(8))
	var actions := HBoxContainer.new()
	actions.add_theme_constant_override("separation", 8)
	_detail.add_child(actions)

	_equip_button = UIKit.button(
		"Equipped ✓" if equipped else ("Equip" if allowed else "Wrong class")
	)
	_equip_button.disabled = equipped or not allowed
	_equip_button.pressed.connect(_equip)
	actions.add_child(_equip_button)

	var cost := GameState.infusion_cost(_selected)
	if _selected.power >= 60:
		_infuse_button = UIKit.button("Max power")
		_infuse_button.disabled = true
	else:
		_infuse_button = UIKit.button("Infuse → P%d · %d shards" % [_selected.power + 1, cost])
		_infuse_button.disabled = profile.shards < cost
	_infuse_button.pressed.connect(_upgrade)
	actions.add_child(_infuse_button)


func _build_compare() -> void:
	if _selected == null:
		return
	var equipped := GameState.profile.inventory.equipped_in(_selected.slot())
	_detail.add_child(UIKit.spacer(4))
	if equipped == null:
		_detail.add_child(UIKit.muted("Nothing worn in this slot — any piece is an upgrade."))
		return
	_detail.add_child(UIKit.label(
		"Compare with worn · %s  P%d  %s" % [equipped.display_name(), equipped.power, equipped.rarity_name()],
		14, UIKit.MUTED
	))
	if equipped == _selected:
		_detail.add_child(UIKit.muted("This is the equipped piece."))
		return
	var difference := _selected.score() - equipped.score()
	_detail.add_child(UIKit.label(
		"Rating %+.1f  (%s)" % [difference, _diff_word(difference)],
		14, _diff_color(difference)
	))
	var definition := _selected.definition()
	var worn := equipped.definition()
	if definition is WeaponDef and worn is WeaponDef:
		var current := definition as WeaponDef
		var old := worn as WeaponDef
		_detail.add_child(UIKit.muted("Damage %s · Reach %s · Arc %s · Speed %s" % [
			_delta(current.damage * _selected.power_scale(), old.damage * equipped.power_scale(), 1),
			_delta(current.reach, old.reach, 2),
			_delta(current.arc, old.arc, 0),
			_delta(current.attacks_per_second, old.attacks_per_second, 2),
		]))
		_detail.add_child(UIKit.muted("Poise %s · Crit %s · Guard %s · Weight %s" % [
			_delta(current.poise, old.poise, 0),
			_delta(current.crit_mult, old.crit_mult, 2),
			_delta(current.guard, old.guard, 0),
			_delta(current.weight, old.weight, 1),
		]))
	elif definition is ArmorDef and worn is ArmorDef:
		var current := definition as ArmorDef
		var old := worn as ArmorDef
		var parts: Array[String] = []
		for key in PlayerStats.STAT_KEYS:
			var before := float(old.stats.get(key, 0)) * _armor_power_scale(equipped)
			var after := float(current.stats.get(key, 0)) * _armor_power_scale(_selected)
			parts.append("%s %s" % [PlayerStats.STAT_LABELS[key], _delta(after, before, 0)])
		_detail.add_child(UIKit.muted("  ·  ".join(parts)))


func _build_stats() -> void:
	UIKit.clear(_stats)
	var stats := PlayerStats.build(GameState.profile)
	var favoured := stats.class_def.favored_stat if stats.class_def != null else ""
	_stats.add_child(UIKit.label("Character stats", 16, UIKit.MUTED))
	for key in PlayerStats.STAT_KEYS:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 10)
		var label := UIKit.label(
			"%s%s" % [PlayerStats.STAT_LABELS[key], "  ★ favoured" if key == favoured else ""],
			13, UIKit.TEXT
		)
		label.custom_minimum_size = Vector2(170, 0)
		row.add_child(label)
		var bar := UIKit.bar(Palette.ARCANE, 8)
		bar.max_value = 100.0
		bar.value = clampf(float(stats.values[key]), 0.0, 100.0)
		bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(bar)
		row.add_child(UIKit.label("T%d" % stats.tier(key), 12, UIKit.ACCENT))
		_stats.add_child(row)
	_stats.add_child(UIKit.muted(
		"Health %.0f · Resist %d%% · Regen %.1fs · Move ×%.2f · Ability energy ×%.2f" % [
			stats.max_health(), roundi(stats.damage_resist() * 100.0), stats.regen_delay(),
			stats.move_speed_mult(), stats.ability_energy_mult()
		]
	))
	_stats.add_child(UIKit.muted(
		"Load %.1f · Guard %.0f · Super gain ×%.2f" % [
			stats.equip_weight(), stats.guard_value(), stats.super_gain_mult()
		]
	))


func _wire_focus() -> void:
	for index in range(_list_buttons.size()):
		var button := _list_buttons[index]
		if index > 0:
			button.focus_neighbor_top = button.get_path_to(_list_buttons[index - 1])
		if index < _list_buttons.size() - 1:
			button.focus_neighbor_bottom = button.get_path_to(_list_buttons[index + 1])
	var selected_button: Button = null
	if _selected != null:
		selected_button = _select_buttons.get(_selected.instance_id)
	if selected_button != null:
		var right_target := _equip_button if _equip_button != null and not _equip_button.disabled else _infuse_button
		if right_target != null:
			selected_button.focus_neighbor_right = selected_button.get_path_to(right_target)
			right_target.focus_neighbor_left = right_target.get_path_to(selected_button)
	if _equip_button != null and _infuse_button != null:
		if not _equip_button.disabled:
			_equip_button.focus_neighbor_right = _equip_button.get_path_to(_infuse_button)
		_infuse_button.focus_neighbor_left = _infuse_button.get_path_to(_equip_button)


func _focus_selected() -> void:
	if _selected == null:
		return
	var button: Button = _select_buttons.get(_selected.instance_id)
	if button != null and is_instance_valid(button) and button.visible:
		button.grab_focus()


func _select(item: ItemInstance) -> void:
	_selected = item
	_build_detail()
	_wire_focus()


func _equip() -> void:
	if _selected == null:
		return
	if not GameState.profile.equip_item(_selected):
		EventBus.notify.emit("That gear belongs to another class")
		return
	if hud != null and hud.player != null:
		hud.player.refresh_stats()
		hud.player.rebuild_weapon_mesh()
	SaveSystem.save_game()
	EventBus.notify.emit("Equipped %s" % _selected.display_name())
	refresh()


func _upgrade() -> void:
	if _selected == null:
		return
	if not GameState.infuse(_selected):
		EventBus.notify.emit("Cannot infuse that piece")
		return
	if hud != null and hud.player != null:
		hud.player.refresh_stats()
	SaveSystem.save_game()
	EventBus.notify.emit("%s infused to power %d" % [_selected.display_name(), _selected.power])
	refresh()


func _delta(value: float, other: float, decimals: int) -> String:
	var difference := value - other
	if absf(difference) < 0.005:
		return "="
	return "%+.0f" % difference if decimals == 0 else ("%+." + str(decimals) + "f") % difference


func _diff_word(difference: float) -> String:
	if difference > 0.5:
		return "upgrade"
	if difference < -0.5:
		return "downgrade"
	return "sidegrade"


func _diff_color(difference: float) -> Color:
	if difference > 0.5:
		return Color("#7fd08a")
	if difference < -0.5:
		return UIKit.DANGER
	return UIKit.MUTED


func _armor_power_scale(item: ItemInstance) -> float:
	return 1.0 + float(item.power - 1) * 0.04
