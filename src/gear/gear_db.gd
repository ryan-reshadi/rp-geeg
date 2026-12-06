extends Node

## Weapon, armor and perk definitions plus rolls. Everything here is a declaration
## table: families, stats, perks, and the exotic pieces that key off class keywords.

var weapons := {}
var armor := {}
var perks := {}

const ARMOR_SLOTS := ["helmet", "chest", "arms", "legs"]
const SLOT_WEIGHTS := {"helmet": 0.55, "chest": 1.0, "arms": 0.45, "legs": 0.6}

const WEAPON_TABLE := [
	# --- Mage ---------------------------------------------------------------
	{"id": "emberwood_staff", "name": "Emberwood Staff", "family": "staff", "class": "mage", "slot": "primary",
		"damage": 26.0, "reach": 3.3, "arc": 120.0, "aps": 1.1, "poise": 30.0, "crit": 1.6, "guard": 0.0, "weight": 4.0,
		"element": 1, "model": "staff", "flavor": "Cut from a tree that refused to finish burning."},
	{"id": "stormglass_scepter", "name": "Stormglass Scepter", "family": "scepter", "class": "mage", "slot": "primary",
		"damage": 15.0, "reach": 2.1, "arc": 70.0, "aps": 2.1, "poise": 12.0, "crit": 1.9, "guard": 0.0, "weight": 2.5,
		"element": 2, "model": "scepter", "flavor": "The glass hums before the strike, not after."},
	{"id": "rimebound_chakram", "name": "Rimebound Chakram", "family": "chakram", "class": "mage", "slot": "primary",
		"damage": 20.0, "reach": 2.7, "arc": 210.0, "aps": 1.4, "poise": 22.0, "crit": 1.5, "guard": 0.0, "weight": 3.0,
		"element": 3, "model": "chakram", "flavor": "A circle of winter that never quite closes."},
	{"id": "aether_focus", "name": "Aether Focus", "family": "focus", "class": "mage", "slot": "secondary",
		"damage": 30.0, "reach": 5.5, "arc": 45.0, "aps": 0.9, "poise": 14.0, "crit": 1.7, "guard": 0.0, "weight": 2.0,
		"element": 0, "model": "focus", "flavor": "Short range, sharp answer."},
	{"id": "returning_glaive", "name": "Glaive of Return", "family": "glaive", "class": "mage", "slot": "secondary",
		"damage": 38.0, "reach": 9.0, "arc": 30.0, "aps": 0.8, "poise": 20.0, "crit": 1.6, "guard": 0.0, "weight": 3.5,
		"element": 0, "model": "glaive", "flavor": "It always comes back. That is the threat."},
	# --- Tank ---------------------------------------------------------------
	{"id": "bulwark_greatsword", "name": "Bulwark Greatsword", "family": "greatsword", "class": "tank", "slot": "primary",
		"damage": 34.0, "reach": 3.0, "arc": 100.0, "aps": 0.95, "poise": 55.0, "crit": 1.5, "guard": 25.0, "weight": 7.0,
		"element": 0, "model": "greatsword", "flavor": "Standard issue for people who hold doors shut."},
	{"id": "cinderfall_maul", "name": "Cinderfall Maul", "family": "maul", "class": "tank", "slot": "primary",
		"damage": 44.0, "reach": 2.9, "arc": 90.0, "aps": 0.75, "poise": 75.0, "crit": 1.4, "guard": 15.0, "weight": 8.0,
		"element": 1, "model": "maul", "flavor": "The head is still warm from the forge it fell into."},
	{"id": "stormcage_mace", "name": "Stormcage Mace", "family": "mace", "class": "tank", "slot": "primary",
		"damage": 22.0, "reach": 2.2, "arc": 85.0, "aps": 1.25, "poise": 40.0, "crit": 1.6, "guard": 60.0, "weight": 5.0,
		"element": 2, "model": "mace", "flavor": "A cage with a handle. The cage is usually empty."},
	{"id": "tidecallers_trident", "name": "Tidecaller's Trident", "family": "trident", "class": "tank", "slot": "primary",
		"damage": 30.0, "reach": 3.8, "arc": 60.0, "aps": 1.05, "poise": 50.0, "crit": 1.6, "guard": 10.0, "weight": 6.0,
		"element": 2, "model": "trident", "flavor": "Three points for the sea, one handle for the land."},
	{"id": "tower_shield", "name": "Tower Shield", "family": "shield", "class": "tank", "slot": "secondary",
		"damage": 28.0, "reach": 1.8, "arc": 60.0, "aps": 0.9, "poise": 50.0, "crit": 1.3, "guard": 90.0, "weight": 9.0,
		"element": 0, "model": "shield", "flavor": "A door you can swing."},
	{"id": "throwing_axe", "name": "Throwing Axe", "family": "axe", "class": "tank", "slot": "secondary",
		"damage": 42.0, "reach": 8.0, "arc": 25.0, "aps": 0.7, "poise": 35.0, "crit": 1.5, "guard": 0.0, "weight": 4.0,
		"element": 0, "model": "axe", "flavor": "Two axes. One comes back."},
	# --- Rogue --------------------------------------------------------------
	{"id": "whisper_daggers", "name": "Whisper Daggers", "family": "daggers", "class": "rogue", "slot": "primary",
		"damage": 12.0, "reach": 1.9, "arc": 60.0, "aps": 2.6, "poise": 8.0, "crit": 2.4, "guard": 0.0, "weight": 2.0,
		"element": 0, "model": "daggers", "flavor": "You hear them once."},
	{"id": "keen_katana", "name": "Keen Katana", "family": "katana", "class": "rogue", "slot": "primary",
		"damage": 24.0, "reach": 2.6, "arc": 110.0, "aps": 1.6, "poise": 25.0, "crit": 2.0, "guard": 10.0, "weight": 3.5,
		"element": 0, "model": "katana", "flavor": "One clean line solves most arguments."},
	{"id": "frostpoint_spear", "name": "Frostpoint Spear", "family": "spear", "class": "rogue", "slot": "primary",
		"damage": 28.0, "reach": 3.6, "arc": 45.0, "aps": 1.2, "poise": 35.0, "crit": 1.8, "guard": 5.0, "weight": 4.5,
		"element": 3, "model": "spear", "flavor": "Reach is a kind of armour."},
	{"id": "throwing_knives", "name": "Throwing Knives", "family": "knives", "class": "rogue", "slot": "secondary",
		"damage": 24.0, "reach": 8.0, "arc": 30.0, "aps": 1.4, "poise": 10.0, "crit": 2.0, "guard": 0.0, "weight": 1.5,
		"element": 0, "model": "knives", "flavor": "Six of them. You only need one."},
	{"id": "wristbow", "name": "Wristbow", "family": "bow", "class": "rogue", "slot": "secondary",
		"damage": 30.0, "reach": 12.0, "arc": 20.0, "aps": 1.0, "poise": 12.0, "crit": 2.2, "guard": 0.0, "weight": 2.0,
		"element": 0, "model": "bow", "flavor": "For the one conversation you would rather end early."},
	# --- Exotic weapons -----------------------------------------------------
	{"id": "sundered_crown_staff", "name": "Sundered Crown", "family": "staff", "class": "mage", "slot": "primary",
		"damage": 30.0, "reach": 3.4, "arc": 125.0, "aps": 1.15, "poise": 32.0, "crit": 1.7, "guard": 0.0, "weight": 4.0,
		"element": 1, "model": "staff", "perk": "ignite_spread", "exotic": true,
		"flavor": "Every Ignite you cause spreads Scorch to whoever is standing too close."},
	{"id": "wardens_verdict", "name": "Warden's Verdict", "family": "maul", "class": "tank", "slot": "primary",
		"damage": 48.0, "reach": 3.0, "arc": 95.0, "aps": 0.8, "poise": 85.0, "crit": 1.5, "guard": 20.0, "weight": 8.5,
		"element": 2, "model": "maul", "perk": "verdict_refund", "exotic": true,
		"flavor": "Heavy kills refund charged melee energy."},
	{"id": "whisperstep_blades", "name": "Whisperstep", "family": "daggers", "class": "rogue", "slot": "primary",
		"damage": 14.0, "reach": 2.0, "arc": 65.0, "aps": 2.7, "poise": 9.0, "crit": 2.5, "guard": 0.0, "weight": 2.0,
		"element": 3, "model": "daggers", "perk": "whisper_freeze", "exotic": true,
		"flavor": "Backstabs freeze the target solid."},
]

## One plain tool per class. These are never part of the loot pool: a fresh
## character owns exactly one of them and nothing else.
const BASIC_WEAPONS := [
	{"id": "ashwood_staff", "name": "Ashwood Staff", "family": "staff", "class": "mage", "slot": "primary",
		"damage": 16.0, "reach": 2.9, "arc": 105.0, "aps": 1.2, "poise": 18.0, "crit": 1.5, "guard": 0.0, "weight": 3.0,
		"element": 0, "model": "staff", "basic": true,
		"flavor": "A plain walking staff with a fire-hardened tip. It has seen more doors than duels."},
	{"id": "recruits_greatsword", "name": "Recruit's Greatsword", "family": "greatsword", "class": "tank", "slot": "primary",
		"damage": 24.0, "reach": 2.7, "arc": 90.0, "aps": 1.0, "poise": 40.0, "crit": 1.5, "guard": 10.0, "weight": 6.5,
		"element": 0, "model": "greatsword", "basic": true,
		"flavor": "Bastion issue. Notched at the guard, honest at the edge."},
	{"id": "paired_shivs", "name": "Paired Shivs", "family": "daggers", "class": "rogue", "slot": "primary",
		"damage": 10.0, "reach": 1.7, "arc": 55.0, "aps": 2.4, "poise": 8.0, "crit": 2.0, "guard": 0.0, "weight": 1.5,
		"element": 0, "model": "daggers", "basic": true,
		"flavor": "Two short blades and a great deal of confidence."},
]

const ARMOR_SETS := [
	{"id": "mage_ashweave", "name": "Ashweave", 		"class": "mage", "accent": "#ff6a3d",
		"stats": {"health": 12, "armor": 8, "mobility": 10, "recovery": 20, "discipline": 16, "strength": 4, "intellect": 10}},
	{"id": "mage_stormweave", "name": "Stormweave", 		"class": "mage", "accent": "#7fd0ff",
		"stats": {"health": 10, "armor": 10, "mobility": 12, "recovery": 10, "discipline": 20, "strength": 4, "intellect": 16}},
	{"id": "mage_rimeweave", "name": "Rimeweave", 		"class": "mage", "accent": "#a8e9ff",
		"stats": {"health": 14, "armor": 12, "mobility": 8, "recovery": 18, "discipline": 10, "strength": 4, "intellect": 18}},
	{"id": "tank_cinderplate", "name": "Cinderplate", 		"class": "tank", "accent": "#ff6a3d",
		"stats": {"health": 22, "armor": 24, "mobility": 4, "recovery": 8, "discipline": 8, "strength": 18, "intellect": 6}},
	{"id": "tank_voltplate", "name": "Voltplate", 		"class": "tank", "accent": "#7fd0ff",
		"stats": {"health": 26, "armor": 20, "mobility": 6, "recovery": 6, "discipline": 14, "strength": 14, "intellect": 6}},
	{"id": "tank_glacierplate", "name": "Glacierplate", 		"class": "tank", "accent": "#a8e9ff",
		"stats": {"health": 20, "armor": 26, "mobility": 4, "recovery": 10, "discipline": 6, "strength": 20, "intellect": 6}},
	{"id": "rogue_embergarb", "name": "Embergarb", 		"class": "rogue", "accent": "#ff6a3d",
		"stats": {"health": 8, "armor": 6, "mobility": 22, "recovery": 10, "discipline": 8, "strength": 18, "intellect": 8}},
	{"id": "rogue_sparkgarb", "name": "Sparkgarb", 		"class": "rogue", "accent": "#7fd0ff",
		"stats": {"health": 8, "armor": 8, "mobility": 20, "recovery": 8, "discipline": 18, "strength": 10, "intellect": 14}},
	{"id": "rogue_frostgarb", "name": "Frostgarb", 		"class": "rogue", "accent": "#a8e9ff",
		"stats": {"health": 10, "armor": 8, "mobility": 20, "recovery": 16, "discipline": 8, "strength": 14, "intellect": 8}},
	{"id": "mage_tidecaller", "name": "Tidecaller", 		"class": "mage", "accent": "#6fd6c6",
		"stats": {"health": 12, "armor": 10, "mobility": 12, "recovery": 14, "discipline": 22, "strength": 4, "intellect": 18}},
	{"id": "tank_breakwater", "name": "Breakwater", 		"class": "tank", "accent": "#6fd6c6",
		"stats": {"health": 28, "armor": 26, "mobility": 6, "recovery": 8, "discipline": 12, "strength": 16, "intellect": 6}},
	{"id": "rogue_saltwalker", "name": "Saltwalker", 		"class": "rogue", "accent": "#6fd6c6",
		"stats": {"health": 10, "armor": 10, "mobility": 24, "recovery": 12, "discipline": 16, "strength": 12, "intellect": 8}},
]

const PIECE_NAMES := {
	"mage": {"helmet": "Hood", "chest": "Robes", "arms": "Gloves", "legs": "Boots"},
	"tank": {"helmet": "Helm", "chest": "Plate", "arms": "Gauntlets", "legs": "Greaves"},
	"rogue": {"helmet": "Cowl", "chest": "Vest", "arms": "Grips", "legs": "Strides"},
}

const PERK_TABLE := [
	{"id": "kindling_grip", "name": "Kindling Grip", "desc": "Scorch buildup +20%.", "mods": {"scorch_buildup": 0.2}},
	{"id": "conductors_mark", "name": "Conductor's Mark", "desc": "Jolt buildup +20%.", "mods": {"jolt_buildup": 0.2}},
	{"id": "rime_harvest", "name": "Rime Harvest", "desc": "Freeze buildup +20%.", "mods": {"freeze_buildup": 0.2}},
	{"id": "vitality_weave", "name": "Vitality Weave", "desc": "+14 max health.", "mods": {"max_health": 14}},
	{"id": "swiftstep", "name": "Swiftstep", "desc": "Movement speed +6%.", "mods": {"move_speed": 0.06}},
	{"id": "emberblood", "name": "Emberblood", "desc": "Kills restore 8 health.", "mods": {"heal_on_kill": 8}},
	{"id": "arc_battery", "name": "Arc Battery", "desc": "Kills restore 8% grenade energy.", "mods": {"grenade_energy_on_kill": 0.08}},
	{"id": "bulwark_plate", "name": "Bulwark Plate", "desc": "Damage resist +8%.", "mods": {"damage_resist": 0.08}},
	{"id": "shatterglass", "name": "Shatterglass", "desc": "Shatter damage +25%.", "mods": {"shatter_damage": 0.25}},
	{"id": "overcharge_core", "name": "Overcharge Core", "desc": "Super gauge fills 15% faster.", "mods": {"super_gain": 0.15}},
	{"id": "ignite_spread", "name": "Crown of Ash", "desc": "Ignites spread Scorch to foes within 5 m.", "mods": {"ignite_spread": 1.0}},
	{"id": "verdict_refund", "name": "Verdict", "desc": "Heavy kills refund 50% charged melee energy.", "mods": {"heavy_kill_refund": 1.0}},
	{"id": "whisper_freeze", "name": "Whisper", "desc": "Backstabs freeze the target.", "mods": {"backstab_freeze": 1.0}},
	{"id": "cinder_choir", "name": "Cinder Choir", "desc": "Ignite damage +60%, but Scorch decays faster.", "mods": {"ignite_damage": 0.6, "scorch_decay": 0.25}},
	{"id": "tempest_mantle", "name": "Tempest Mantle", "desc": "Chains hit 2 extra targets.", "mods": {"chain_targets": 2}},
	{"id": "glacier_carapace", "name": "Glacier Carapace", "desc": "Shatter +50%, Freeze 50% longer.", "mods": {"shatter_damage": 0.5, "freeze_duration": 0.5}},
	{"id": "voltaic_aegis", "name": "Voltaic Aegis", "desc": "Barriers arc lightning and gain 50% health.", "mods": {"barrier_health": 0.5, "barrier_chain": 1.0}},
	{"id": "ninth_step", "name": "Ninth Step", "desc": "Gain an extra dash charge.", "mods": {"dash_charges": 1.0}},
	{"id": "emberdancer_wraps", "name": "Emberdancer Wraps", "desc": "Solar Waltz afterimages ignite.", "mods": {"waltz_ignite": 1.0}},
	{"id": "sundered_halo", "name": "Sundered Halo", "desc": "Super +20%, max health -10.", "mods": {"super_gain": 0.2, "max_health": -10}},
	{"id": "wardens_oath", "name": "Warden's Oath", "desc": "Damage resist +15% below 35% health.", "mods": {"low_health_resist": 0.15}},
]

const EXOTIC_ARMOR := [
	{"id": "exotic_cinder_choir_helm", "name": "Crown of the Cinder Choir", "slot": "helmet", "class": "mage",
		"set": "exotic", "perk": "cinder_choir", "accent": "#ff6a3d",
		"stats": {"recovery": 14, "discipline": 12, "intellect": 8},
		"flavor": "They sing the fire into shape. You are the shape."},
	{"id": "exotic_tempest_mantle", "name": "Tempest Mantle", "slot": "chest", "class": "mage",
		"set": "exotic", "perk": "tempest_mantle", "accent": "#7fd0ff",
		"stats": {"discipline": 18, "intellect": 12, "armor": 10},
		"flavor": "Wear the storm long enough and it starts wearing you."},
	{"id": "exotic_glacier_carapace", "name": "Glacier Carapace", "slot": "chest", "class": "tank",
		"set": "exotic", "perk": "glacier_carapace", "accent": "#a8e9ff",
		"stats": {"armor": 22, "strength": 14, "health": 12},
		"flavor": "It does not melt. It waits."},
	{"id": "exotic_voltaic_aegis", "name": "Voltaic Aegis", "slot": "arms", "class": "tank",
		"set": "exotic", "perk": "voltaic_aegis", "accent": "#7fd0ff",
		"stats": {"armor": 18, "discipline": 16},
		"flavor": "The shield is the conductor. You are the ground."},
	{"id": "exotic_ninth_step", "name": "Whisper of the Ninth Step", "slot": "legs", "class": "rogue",
		"set": "exotic", "perk": "ninth_step", "accent": "#e0a94a",
		"stats": {"mobility": 24, "recovery": 12},
		"flavor": "The ninth step is the one that leaves no print."},
	{"id": "exotic_emberdancer_wraps", "name": "Emberdancer Wraps", "slot": "arms", "class": "rogue",
		"set": "exotic", "perk": "emberdancer_wraps", "accent": "#ff6a3d",
		"stats": {"mobility": 16, "strength": 16},
		"flavor": "Every step is a wick."},
	{"id": "exotic_sundered_halo", "name": "Sundered Halo", "slot": "helmet", "class": "",
		"set": "exotic", "perk": "sundered_halo", "accent": "#8a6bff",
		"stats": {"intellect": 22, "discipline": 10},
		"flavor": "A broken ring that still knows where north is."},
	{"id": "exotic_wardens_oath", "name": "Warden's Oath", "slot": "chest", "class": "",
		"set": "exotic", "perk": "wardens_oath", "accent": "#e0a94a",
		"stats": {"armor": 20, "health": 18, "recovery": 8},
		"flavor": "Sworn to the vault, not to whoever is currently holding it."},
]


func _ready() -> void:
	_build_perks()
	_build_weapons()
	_build_armor()


func _build_perks() -> void:
	for entry in PERK_TABLE:
		var perk := PerkDef.new()
		perk.id = str(entry["id"])
		perk.display_name = str(entry["name"])
		perk.description = str(entry["desc"])
		perk.trigger = str(entry.get("trigger", "always"))
		perk.modifiers = entry["mods"]
		perks[perk.id] = perk


func _build_weapons() -> void:
	for entry in WEAPON_TABLE:
		_add_weapon_entry(entry)
	for entry in BASIC_WEAPONS:
		_add_weapon_entry(entry)


func _add_weapon_entry(entry: Dictionary) -> void:
	var weapon := WeaponDef.new()
	weapon.id = str(entry["id"])
	weapon.display_name = str(entry["name"])
	weapon.family = str(entry["family"])
	weapon.class_id = str(entry["class"])
	weapon.slot = str(entry["slot"])
	weapon.flavor = str(entry.get("flavor", ""))
	weapon.damage = float(entry["damage"])
	weapon.reach = float(entry["reach"])
	weapon.arc = float(entry["arc"])
	weapon.attacks_per_second = float(entry["aps"])
	weapon.poise = float(entry["poise"])
	weapon.crit_mult = float(entry["crit"])
	weapon.guard = float(entry["guard"])
	weapon.weight = float(entry["weight"])
	weapon.element = int(entry["element"])
	weapon.model_kind = str(entry["model"])
	weapon.perk_id = str(entry.get("perk", ""))
	weapon.basic = bool(entry.get("basic", false))
	weapons[weapon.id] = weapon


func _build_armor() -> void:
	for set_data in ARMOR_SETS:
		var class_id := str(set_data["class"])
		var set_name := str(set_data["name"])
		var set_id := str(set_data["id"])
		var piece_names: Dictionary = PIECE_NAMES[class_id]
		for slot in ARMOR_SLOTS:
			var stats := {}
			var set_stats: Dictionary = set_data["stats"]
			for key in set_stats.keys():
				stats[key] = maxi(1, roundi(float(set_stats[key]) * float(SLOT_WEIGHTS[slot])))
			var piece := ArmorDef.new()
			piece.id = "%s_%s" % [set_id, slot]
			piece.display_name = "%s %s" % [set_name, str(piece_names[slot])]
			piece.slot = slot
			piece.class_id = class_id
			piece.set_id = set_id
			piece.stats = stats
			# Set bonuses are their own increment; a piece does not advertise one yet.
			piece.perk_id = ""
			piece.accent = Color(str(set_data["accent"]))
			piece.flavor = "%s set. Favoured by %s of the Emberfall Bastion." % [set_name, class_id.capitalize()]
			armor[piece.id] = piece

	for entry in EXOTIC_ARMOR:
		var piece := ArmorDef.new()
		piece.id = str(entry["id"])
		piece.display_name = str(entry["name"])
		piece.slot = str(entry["slot"])
		piece.class_id = str(entry["class"])
		piece.set_id = str(entry["set"])
		piece.stats = entry["stats"]
		piece.perk_id = str(entry["perk"])
		piece.exotic = true
		piece.accent = Color(str(entry["accent"]))
		piece.flavor = str(entry["flavor"])
		armor[piece.id] = piece


func get_weapon(weapon_id: String) -> WeaponDef:
	return weapons.get(weapon_id, null) as WeaponDef


func get_armor(armor_id: String) -> ArmorDef:
	return armor.get(armor_id, null) as ArmorDef


func get_perk(perk_id: String) -> PerkDef:
	return perks.get(perk_id, null) as PerkDef


func weapons_for(class_id: String, slot: String) -> Array[WeaponDef]:
	var result: Array[WeaponDef] = []
	for weapon in weapons.values():
		var definition := weapon as WeaponDef
		if definition.basic:
			continue
		if definition.class_id == class_id and definition.slot == slot and definition.perk_id == "":
			result.append(definition)
	return result


func armor_for(class_id: String) -> Array[ArmorDef]:
	var result: Array[ArmorDef] = []
	for piece in armor.values():
		var definition := piece as ArmorDef
		if definition.class_id == class_id and not definition.exotic:
			result.append(definition)
	return result


func _randf(rng: RandomNumberGenerator) -> float:
	return rng.randf() if rng != null else randf()


func _randi(rng: RandomNumberGenerator, from: int, to: int) -> int:
	return rng.randi_range(from, to) if rng != null else randi_range(from, to)


func roll_rarity(power: int, rng: RandomNumberGenerator = null) -> int:
	var roll := _randf(rng)
	var exotic_chance := 0.02 if power >= 20 else 0.0
	if roll < exotic_chance:
		return 4
	if roll < 0.10:
		return 3
	if roll < 0.26:
		return 2
	if roll < 0.58:
		return 1
	return 0


func make_weapon(
	weapon_id: String, power: int, rarity: int = -1, rng: RandomNumberGenerator = null
) -> ItemInstance:
	var definition := get_weapon(weapon_id)
	var item := ItemInstance.roll(
		weapon_id, "weapon", power, rarity if rarity >= 0 else roll_rarity(power, rng), rng
	)
	if definition != null and definition.perk_id != "":
		item.rarity = 4
		item.perk_ids.append(definition.perk_id)
	else:
		_roll_perks(item)
	return item


func make_armor(
	armor_id: String, power: int, rarity: int = -1, rng: RandomNumberGenerator = null
) -> ItemInstance:
	var definition := get_armor(armor_id)
	var item := ItemInstance.roll(
		armor_id, "armor", power, rarity if rarity >= 0 else roll_rarity(power, rng), rng
	)
	if definition != null and definition.exotic and definition.perk_id != "":
		# An exotic's defining perk is the reason to wear it; it is never a random roll.
		item.rarity = 4
		item.perk_ids.append(definition.perk_id)
	elif item.rarity >= 1 and item.perk_ids.is_empty():
		var pool := ["vitality_weave", "bulwark_plate", "arc_battery", "emberblood", "swiftstep"]
		item.perk_ids.append(pool[item.instance_id % pool.size()])
	return item


## The one random-affix path; exotics instead carry their defining perk.
func _roll_perks(item: ItemInstance) -> void:
	if item == null or item.rarity < 1 or not item.perk_ids.is_empty():
		return
	var pool := ["kindling_grip", "conductors_mark", "rime_harvest", "swiftstep", "overcharge_core", "shatterglass"]
	var count := 1 if item.rarity < 3 else 2
	for index in range(count):
		var perk_id: String = pool[(item.instance_id + index) % pool.size()]
		if perk_id not in item.perk_ids:
			item.perk_ids.append(perk_id)


func random_weapon(
	class_id: String,
	slot: String,
	power: int,
	rng: RandomNumberGenerator = null,
	min_rarity: int = -1
) -> ItemInstance:
	var options := weapons_for(class_id, slot)
	if options.is_empty():
		return null
	var definition: WeaponDef = options[_randi(rng, 0, options.size() - 1)]
	var target_power := clampi(power + _randi(rng, -2, 2), 1, 60)
	var rarity := roll_rarity(target_power, rng)
	if min_rarity >= 0:
		rarity = maxi(rarity, min_rarity)
	return make_weapon(definition.id, target_power, rarity, rng)


func random_armor(class_id: String, power: int, rng: RandomNumberGenerator = null) -> ItemInstance:
	var options := armor_for(class_id)
	if options.is_empty():
		return null
	var definition: ArmorDef = options[_randi(rng, 0, options.size() - 1)]
	return make_armor(definition.id, clampi(power + _randi(rng, -2, 2), 1, 60), -1, rng)


func exotic_for(class_id: String, rng: RandomNumberGenerator = null) -> ItemInstance:
	var options: Array[ArmorDef] = []
	for piece in armor.values():
		var definition := piece as ArmorDef
		if definition.exotic and (definition.class_id == "" or definition.class_id == class_id):
			options.append(definition)
	if options.is_empty():
		return null
	var chosen: ArmorDef = options[_randi(rng, 0, options.size() - 1)]
	return make_armor(chosen.id, _randi(rng, 18, 30), 4, rng)


## The single basic weapon a fresh character owns. Clears whatever was there first.
func beginner_loadout(profile: PlayerProfile) -> void:
	if profile == null:
		return
	profile.inventory = PlayerInventory.new()
	profile.transmog.clear()
	var item := make_basic_weapon(profile.class_id)
	if item != null:
		profile.inventory.add(item)
		profile.inventory.equip(item)


func basic_weapon_for(class_id: String) -> WeaponDef:
	for entry in BASIC_WEAPONS:
		if str(entry["class"]) == class_id:
			return get_weapon(str(entry["id"]))
	return null


func make_basic_weapon(class_id: String) -> ItemInstance:
	var definition := basic_weapon_for(class_id)
	if definition == null:
		return null
	return make_weapon(definition.id, 1, 0)


## A class change may leave a player holding gear for the old class. Never leave them
## without a primary: grant the new class's plain tool first.
func ensure_basic_weapon(profile: PlayerProfile) -> void:
	if profile == null:
		return
	var current := profile.inventory.equipped_in("primary")
	if current != null and profile.can_equip(current):
		return
	if profile.inventory.best_item_for("primary", profile.class_id) == null:
		var item := make_basic_weapon(profile.class_id)
		if item != null:
			profile.inventory.add(item)
	profile.inventory.autoequip(profile.class_id)


## Test and gallery kit: one primary, one secondary and four pieces of class armor.
## Player-facing starts use beginner_loadout.
func full_loadout(profile: PlayerProfile) -> void:
	var class_id := profile.class_id
	var primaries := weapons_for(class_id, "primary")
	var secondaries := weapons_for(class_id, "secondary")
	if not primaries.is_empty():
		profile.inventory.add(make_weapon(primaries[0].id, 4, 0))
	if not secondaries.is_empty():
		profile.inventory.add(make_weapon(secondaries[0].id, 4, 0))
	var class_armor := armor_for(class_id)
	for piece in class_armor:
		if piece.slot in ["helmet", "chest", "arms", "legs"] and piece.set_id.ends_with("_%s" % _first_set_suffix(class_id)):
			profile.inventory.add(make_armor(piece.id, 4, 0))
	profile.inventory.autoequip(class_id)


func _first_set_suffix(class_id: String) -> String:
	match class_id:
		"mage":
			return "ashweave"
		"tank":
			return "cinderplate"
		"rogue":
			return "embergarb"
		_:
			return "ashweave"
