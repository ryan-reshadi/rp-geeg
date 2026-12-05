class_name InventoryScreen
extends UIScreen

## Loadout: browse everything owned, compare, equip, infuse. Primary and secondary
## weapons are the first two slots; armor follows.

var _list: VBoxContainer
var _detail: VBoxContainer
var _stats: VBoxContainer
var _shards: Label
var _selected: ItemInstance = null


func _build() -> void:
	body.add_child(UIKit.title("Loadout"))
	_shards = UIKit.label("", 14, UIKit.ACCENT)
	body.add_child(_shards)

	var columns := HBoxContainer.new()
	columns.add_theme_constant_override("separation", 20)
	columns.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_child(columns)

	var left := VBoxContainer.new()
	left.custom_minimum_size = Vector2(430, 0)
	left.add_theme_constant_override("separation", 8)
	columns.add_child(left)
	left.add_child(UIKit.label("Owned gear", 16, UIKit.MUTED))
	var scroll := UIKit.scroll_list(430)
	left.add_child(scroll)
	_list = VBoxContainer.new()
	_list.add_theme_constant_override("separation", 4)
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(_list)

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

	var close_button := UIKit.button("Close  ·  Esc", close)
	body.add_child(close_button)


func refresh() -> void:
	if GameState.profile == null:
		return
	_shards.text = "Ember Shards: %d   ·   Power %.0f" % [
		GameState.profile.shards, GameState.profile.power_level()
	]
	_build_list()
	_build_stats()
	if _selected == null or _selected not in GameState.profile.inventory.items:
		_selected = GameState.profile.inventory.equipped_in("primary")
	_build_detail()


func _build_list() -> void:
	UIKit.clear(_list)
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
			var button := UIKit.button(
				"%s  %s  P%d%s" % [item.rarity_name(), item.display_name(), item.power, "  ✓" if equipped else ""]
			)
			button.add_theme_color_override("font_color", item.rarity_color())
			button.pressed.connect(_select.bind(item))
			_list.add_child(button)
		if not any:
			_list.add_child(UIKit.muted("Nothing owned"))


func _build_detail() -> void:
	UIKit.clear(_detail)
	if _selected == null:
		_detail.add_child(UIKit.muted("Select a piece of gear to inspect it."))
		return
	var inventory := GameState.profile.inventory
	var equipped := inventory.equipped_in(_selected.slot()) == _selected
	var name_label := UIKit.label(_selected.display_name(), 24, _selected.rarity_color())
	_detail.add_child(name_label)
	_detail.add_child(UIKit.label(
		"%s  ·  %s  ·  Power %d" % [_selected.rarity_name(), _selected.slot().capitalize(), _selected.power],
		14, UIKit.MUTED
	))
	_detail.add_child(UIKit.muted(_selected.describe()))
	var definition := _selected.definition()
	if definition is WeaponDef:
		var weapon := definition as WeaponDef
		_detail.add_child(UIKit.muted(
			"%s · range %s · %.0f° arc · %.1f/s · poise %.0f · crit ×%.1f · guard %.0f" % [
				weapon.family.capitalize(), weapon.range_band(), weapon.arc,
				weapon.attacks_per_second, weapon.poise, weapon.crit_mult, weapon.guard
			]
		))
		if weapon.element != Elements.NONE:
			_detail.add_child(UIKit.label("Element: %s" % Elements.name_of(weapon.element), 13, Elements.color_of(weapon.element)))
		_detail.add_child(UIKit.muted(weapon.flavor))
	elif definition is ArmorDef:
		var armor := definition as ArmorDef
		_detail.add_child(UIKit.muted(armor.flavor))
		if armor.exotic:
			_detail.add_child(UIKit.label("Exotic", 13, Color("#ff8a4a")))
	for perk in _selected.perks():
		_detail.add_child(UIKit.label("• %s — %s" % [perk.display_name, perk.description], 13, UIKit.ACCENT))

	var actions := HBoxContainer.new()
	actions.add_theme_constant_override("separation", 8)
	_detail.add_child(UIKit.spacer(8))
	_detail.add_child(actions)
	var equip_button := UIKit.button("Equipped ✓" if equipped else "Equip")
	equip_button.disabled = equipped
	equip_button.pressed.connect(_equip)
	actions.add_child(equip_button)

	var cost := _upgrade_cost()
	var upgrade_button := UIKit.button("Infuse · %d shards" % cost)
	upgrade_button.disabled = _selected.power >= 60 or GameState.profile.shards < cost
	upgrade_button.pressed.connect(_upgrade)
	actions.add_child(upgrade_button)


func _build_stats() -> void:
	UIKit.clear(_stats)
	var stats := PlayerStats.build(GameState.profile)
	_stats.add_child(UIKit.label("Character stats", 16, UIKit.MUTED))
	for key in PlayerStats.STAT_KEYS:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 10)
		var label := UIKit.label("%s" % PlayerStats.STAT_LABELS[key], 13, UIKit.TEXT)
		label.custom_minimum_size = Vector2(120, 0)
		row.add_child(label)
		var bar := UIKit.bar(Palette.ARCANE, 8)
		bar.max_value = 100.0
		bar.value = clampf(float(stats.values[key]), 0.0, 100.0)
		bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(bar)
		row.add_child(UIKit.label("T%d" % stats.tier(key), 12, UIKit.ACCENT))
		_stats.add_child(row)
	_stats.add_child(UIKit.muted(
		"Health %.0f  ·  Resist %d%%  ·  Regen delay %.1fs  ·  Super gain ×%.2f" % [
			stats.max_health(), roundi(stats.damage_resist() * 100.0), stats.regen_delay(), stats.super_gain_mult()
		]
	))


func _select(item: ItemInstance) -> void:
	_selected = item
	_build_detail()


func _equip() -> void:
	if _selected == null:
		return
	GameState.profile.inventory.equip(_selected)
	GameState.profile.ensure_valid()
	if hud != null and hud.player != null:
		hud.player.refresh_stats()
	SaveSystem.save_game()
	refresh()


func _upgrade_cost() -> int:
	if _selected == null:
		return 0
	return 25 * _selected.power


func _upgrade() -> void:
	if _selected == null:
		return
	var cost := _upgrade_cost()
	if not GameState.spend_shards(cost):
		return
	_selected.power = clampi(_selected.power + 1, 1, 60)
	if hud != null and hud.player != null:
		hud.player.refresh_stats()
	SaveSystem.save_game()
	refresh()
