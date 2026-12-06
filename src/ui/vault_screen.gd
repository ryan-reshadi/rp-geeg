class_name VaultScreen
extends UIScreen

## Collections and weapon cosmetics. Owning a weapon once unlocks its look for that hand;
## transmog is free and only changes the model, never the stats.


func _build() -> void:
	_populate()


func refresh() -> void:
	if body == null:
		return
	UIKit.clear(body)
	_populate()
	if visible:
		focus_default()


func _populate() -> void:
	var profile := GameState.profile
	if profile == null:
		body.add_child(UIKit.title("The Vault"))
		body.add_child(UIKit.muted("No profile loaded."))
		body.add_child(UIKit.button("Close  ·  Esc", close))
		return
	body.add_child(UIKit.title("The Vault"))
	body.add_child(UIKit.muted("Collections and cosmetics. Owning a weapon once unlocks its look forever."))

	var owned := _owned_weapons(profile)
	var counts := _counts(profile)
	body.add_child(UIKit.label(
		"Weapons %d / %d · Armour %d / %d · Exotics %d" % [
			counts["weapons"], GearDB.weapons.size(),
			counts["armor"], GearDB.armor.size(),
			counts["exotics"],
		], 15, UIKit.ACCENT))

	body.add_child(UIKit.label("Primary weapon looks", 18, UIKit.TEXT))
	if owned.is_empty():
		body.add_child(UIKit.muted("No primaries collected yet. The vendor has a counter."))
	for definition in owned:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 10)
		body.add_child(row)
		var text := "%s  ·  %s %s" % [definition.display_name, definition.slot.capitalize(), definition.family]
		var label := UIKit.label(text, 15, UIKit.TEXT)
		label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(label)
		var worn := str(profile.transmog.get(definition.slot, "")) == definition.id
		var wear := UIKit.button("Worn" if worn else "Wear")
		wear.disabled = worn
		wear.pressed.connect(_apply_look.bind(definition))
		row.add_child(wear)

	var clear := UIKit.button("Clear primary look")
	clear.disabled = str(profile.transmog.get("primary", "")) == ""
	clear.pressed.connect(_clear_look.bind("primary"))
	body.add_child(clear)

	body.add_child(UIKit.button("Close  ·  Esc", close))


func _apply_look(definition: WeaponDef) -> void:
	var profile := GameState.profile
	if profile == null or definition == null:
		return
	if definition.slot != "primary" or not profile.inventory.owns_weapon(definition.id):
		EventBus.notify.emit("Only collected primaries can change your look")
		return
	profile.transmog[definition.slot] = definition.id
	SaveSystem.save_game()
	_refresh_player_visual()
	EventBus.notify.emit("Cosmetic applied: %s" % definition.display_name)
	refresh()


func _clear_look(slot: String) -> void:
	var profile := GameState.profile
	if profile == null:
		return
	profile.transmog.erase(slot)
	SaveSystem.save_game()
	_refresh_player_visual()
	EventBus.notify.emit("Cosmetic cleared: %s" % slot)
	refresh()


func _refresh_player_visual() -> void:
	if hud == null or hud.main == null or not hud.main.has_method("get_player"):
		return
	var player = hud.main.call("get_player")
	if player != null:
		player.rebuild_weapon_mesh()


func _owned_weapons(profile: PlayerProfile) -> Array[WeaponDef]:
	var seen := {}
	var result: Array[WeaponDef] = []
	for item in profile.inventory.items:
		if item.kind != "weapon" or item.slot() != "primary" or seen.has(item.def_id):
			continue
		var definition := GearDB.get_weapon(item.def_id)
		if definition == null:
			continue
		seen[definition.id] = true
		result.append(definition)
	result.sort_custom(func(a: WeaponDef, b: WeaponDef) -> bool: return a.display_name < b.display_name)
	return result


func _counts(profile: PlayerProfile) -> Dictionary:
	var weapons := {}
	var armor := {}
	var exotics := {}
	for item in profile.inventory.items:
		if item.kind == "weapon":
			weapons[item.def_id] = true
			if item.rarity == 4:
				exotics[item.def_id] = true
		else:
			armor[item.def_id] = true
			if item.rarity == 4:
				exotics[item.def_id] = true
	return {"weapons": weapons.size(), "armor": armor.size(), "exotics": exotics.size()}
