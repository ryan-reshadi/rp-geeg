extends Node

## All class, subclass, aspect, fragment, enemy and mission data. Data lives here as
## declaration tables so balance edits never touch behaviour code and cannot break
## scene or resource references.

var classes := {}
var subclasses := {}
var fragments := {}
var enemies := {}
var _missions := {}

## Destinations the map and boards know about. Accent stays a hex string so the
## table is pure data.
const DESTINATIONS := {
	"emberfall": {
		"name": "Emberfall Bastion",
		"tagline": "Hearth, trainers, vault and the road to the Cinder Vault.",
		"accent": "#e0a94a",
		"faction": "Bastion",
	},
	"glassfall": {
		"name": "Glassfall Outpost",
		"tagline": "A salt-bitten landing on the Stormbound coast. The tide is never quiet.",
		"accent": "#6fd6c6",
		"faction": "Stormbound",
	},
}


func _ready() -> void:
	_build_classes()
	_build_fragments()
	_build_subclasses()
	_build_enemies()
	_build_missions()


# --- lookups -------------------------------------------------------------------

func get_class_def(class_id: String) -> ClassDef:
	return classes.get(class_id, null) as ClassDef


func all_classes() -> Array[ClassDef]:
	var result: Array[ClassDef] = []
	for class_id in ["mage", "tank", "rogue"]:
		var class_def := get_class_def(class_id)
		if class_def != null:
			result.append(class_def)
	return result


func get_subclass(subclass_id: String) -> SubclassDef:
	return subclasses.get(subclass_id, null) as SubclassDef


func subclasses_for_class(class_id: String) -> Array[SubclassDef]:
	var result: Array[SubclassDef] = []
	for element in Elements.all():
		var subclass := get_subclass("%s_%s" % [class_id, Elements.to_string_key(element)])
		if subclass != null:
			result.append(subclass)
	return result


func get_fragment(fragment_id: String) -> FragmentDef:
	return fragments.get(fragment_id, null) as FragmentDef


func fragments_for_element(element: int) -> Array[FragmentDef]:
	var result: Array[FragmentDef] = []
	for fragment in fragments.values():
		if (fragment as FragmentDef).element == element:
			result.append(fragment)
	return result


func get_enemy(enemy_id: String) -> EnemyDef:
	return enemies.get(enemy_id, null) as EnemyDef


func get_mission(mission_id: String) -> MissionDef:
	return _missions.get(mission_id, null) as MissionDef


func all_missions() -> Array[MissionDef]:
	var result: Array[MissionDef] = []
	for mission in _missions.values():
		result.append(mission)
	return result


func destination(destination_id: String) -> Dictionary:
	return DESTINATIONS.get(destination_id, {})


func all_destinations() -> Array[String]:
	return ["emberfall", "glassfall"]


func missions_for_destination(destination_id: String) -> Array[MissionDef]:
	var result: Array[MissionDef] = []
	for mission in _missions.values():
		var definition := mission as MissionDef
		if definition.destination_id == destination_id:
			result.append(definition)
	return result


# --- builders ------------------------------------------------------------------

func _build_classes() -> void:
	classes["mage"] = _make_class(
		"mage", "Mage", "Spellblade",
		"Fights at staff's length, weaving element into every swing.",
		"rift", "Rift",
		"Plant a 4 m field for 8 s that heals 14/s and empowers damage inside it by 15%.",
		26.0, 180.0, 6.6, 2, "recovery", Palette.ARCANE,
		["staff", "scepter", "chakram"], "hover"
	)
	classes["tank"] = _make_class(
		"tank", "Tank", "Bulwark",
		"Trades speed for space. If the party needs a wall, you are the wall.",
		"bastion", "Bastion",
		"Raise a 3 m barrier for 9 s that blocks bodies and projectiles.",
		30.0, 245.0, 5.9, 1, "armor", Palette.GOLD,
		["greatsword", "maul", "mace"], "ground"
	)
	classes["rogue"] = _make_class(
		"rogue", "Rogue", "Duelist",
		"Fastest feet in the Bastion. Hit, vanish, hit again before they turn.",
		"shift", "Shift",
		"Dash 6 m with i-frames, then 0.8 s of true stealth.",
		14.0, 170.0, 7.4, 3, "mobility", Elements.color_of(Elements.LIGHTNING),
		["daggers", "katana", "spear"], "air"
	)


func _make_class(
	id: String,
	display_name: String,
	role: String,
	tagline: String,
	ability_id: String,
	ability_name: String,
	ability_desc: String,
	ability_cooldown: float,
	base_health: float,
	base_speed: float,
	jump_count: int,
	favored_stat: String,
	accent: Color,
	families: Array,
	super_style: String
) -> ClassDef:
	var definition := ClassDef.new()
	definition.id = id
	definition.display_name = display_name
	definition.role = role
	definition.tagline = tagline
	definition.class_ability_id = ability_id
	definition.class_ability_name = ability_name
	definition.class_ability_desc = ability_desc
	definition.class_ability_cooldown = ability_cooldown
	definition.base_health = base_health
	definition.base_speed = base_speed
	definition.jump_count = jump_count
	definition.favored_stat = favored_stat
	definition.accent = accent
	definition.super_style = super_style
	for family in families:
		definition.weapon_families.append(str(family))
	return definition


func _build_fragments() -> void:
	_add_fragment("frag_ash", Elements.FIRE, "Fragment of Ash", "Ignite damage +15%.", {"ignite_damage": 0.15})
	_add_fragment("frag_heat", Elements.FIRE, "Fragment of Heat", "Recovery +8.", {"recovery": 8})
	_add_fragment("frag_fury", Elements.FIRE, "Fragment of Fury", "Weapon damage +6%.", {"weapon_damage": 0.06})

	_add_fragment("frag_current", Elements.LIGHTNING, "Fragment of Current", "Jolt buildup +15%.", {"jolt_buildup": 0.15})
	_add_fragment("frag_speed", Elements.LIGHTNING, "Fragment of Speed", "Movement speed +5%.", {"move_speed": 0.05})
	_add_fragment("frag_charge", Elements.LIGHTNING, "Fragment of Charge", "Discipline +8.", {"discipline": 8})

	_add_fragment("frag_rime", Elements.ICE, "Fragment of Rime", "Freeze lasts 15% longer.", {"freeze_duration": 0.15})
	_add_fragment("frag_stillness", Elements.ICE, "Fragment of Stillness", "Damage resist +7%.", {"damage_resist": 0.07})
	_add_fragment("frag_clarity", Elements.ICE, "Fragment of Clarity", "Intellect +8.", {"intellect": 8})


func _add_fragment(id: String, element: int, display_name: String, description: String, modifiers: Dictionary) -> void:
	var fragment := FragmentDef.new()
	fragment.id = id
	fragment.element = element
	fragment.display_name = display_name
	fragment.description = description
	fragment.modifiers = modifiers
	fragments[id] = fragment


func _build_subclasses() -> void:
	# --- Mage -----------------------------------------------------------------
	_add_subclass({
		"id": "mage_fire", "class_id": "mage", "element": Elements.FIRE,
		"display_name": "Emberwright", "title": "Fire · Mage",
		"description": "A staff of living coal. Every swing leaves a debt that eventually comes due.",
		"super_id": "cinder_crown", "super_name": "Cinder Crown",
		"super_desc": "Roam for 6 s, hovering above the fight while sweeping a 14 m beam of flame that stacks Scorch.",
		"super_duration": 6.0, "super_style": "roaming",
		"melee_name": "Searing Palm", "melee_desc": "A short palm strike that detonates for 70 and applies heavy Scorch.",
		"melee_damage": 70.0, "melee_cooldown": 12.0, "melee_buildup": 65.0,
		"grenade_name": "Cinder Grenade", "grenade_desc": "Bursts for 80 damage and 55 Scorch in 3.4 m.",
		"grenade_damage": 80.0, "grenade_cooldown": 22.0, "grenade_radius": 3.4,
		"stat_bonus": {"recovery": 10, "discipline": 6},
		"aspects": [
			_aspect("kindled_focus", "Kindled Focus", "Ignite damage +40%.", {"ignite_damage": 0.4}),
			_aspect("ashen_reserves", "Ashen Reserves", "Kills restore 12% grenade energy.", {"grenade_energy_on_kill": 0.12}),
			_aspect("cinder_reach", "Cinder Reach", "Cinder Crown beams are wider and longer.", {"super_beam": 0.25}),
		],
	})
	_add_subclass({
		"id": "mage_lightning", "class_id": "mage", "element": Elements.LIGHTNING,
		"display_name": "Stormcaller", "title": "Lightning · Mage",
		"description": "Conducts the storm through glass. Every arc is a circuit waiting to close.",
		"super_id": "arc_tempest", "super_name": "Arc Tempest",
		"super_desc": "Roam for 7 s as a storm: chain arcs to 4 nearby foes every 0.6 s and dash as a bolt.",
		"super_duration": 7.0, "super_style": "roaming",
		"melee_name": "Arc Lance", "melee_desc": "Thrust a lance of current for 62 and heavy Jolt.",
		"melee_damage": 62.0, "melee_cooldown": 11.0, "melee_buildup": 60.0,
		"grenade_name": "Storm Grenade", "grenade_desc": "Chains between four targets for 55 each.",
		"grenade_damage": 55.0, "grenade_cooldown": 20.0, "grenade_radius": 3.0,
		"stat_bonus": {"discipline": 10, "intellect": 6},
		"aspects": [
			_aspect("conductive_mind", "Conductive Mind", "Chains hit one extra target.", {"chain_targets": 1}),
			_aspect("static_charge", "Static Charge", "Super gauge fills 20% faster.", {"super_gain": 0.2}),
			_aspect("stormcall", "Stormcall", "Jolt buildup +35%.", {"jolt_buildup": 0.35}),
		],
	})
	_add_subclass({
		"id": "mage_ice", "class_id": "mage", "element": Elements.ICE,
		"display_name": "Frostweaver", "title": "Ice · Mage",
		"description": "Patience in crystal form. Freeze the room, then decide who is allowed to move.",
		"super_id": "frost_chorus", "super_name": "Frost Chorus",
		"super_desc": "Instantly freeze every foe within 12 m, then shatter them for 140 and leave a 6 s frost floor.",
		"super_duration": 2.0, "super_style": "immediate",
		"melee_name": "Frost Fist", "melee_desc": "Freeze a cone for 58 damage; frozen targets take heavy Shatter.",
		"melee_damage": 58.0, "melee_cooldown": 13.0, "melee_buildup": 70.0,
		"grenade_name": "Glacier Grenade", "grenade_desc": "Freezes the burst zone and slows anything that crosses it.",
		"grenade_damage": 45.0, "grenade_cooldown": 24.0, "grenade_radius": 4.0,
		"stat_bonus": {"recovery": 8, "intellect": 8},
		"aspects": [
			_aspect("deep_chill", "Deep Chill", "Freeze lasts 40% longer; Shatter damage +25%.", {"freeze_duration": 0.4, "shatter_damage": 0.25}),
			_aspect("rime_ward", "Rime Ward", "Damage resist +10%.", {"damage_resist": 0.1}),
			_aspect("thermal_shock", "Thermal Shock", "Shatter leaves a damaging frost field.", {"shatter_field": 1.0}),
		],
	})

	# --- Tank -----------------------------------------------------------------
	_add_subclass({
		"id": "tank_fire", "class_id": "tank", "element": Elements.FIRE,
		"display_name": "Cinderbulwark", "title": "Fire · Tank",
		"description": "The wall that walks. Standing behind you is a choice; standing in front is a mistake.",
		"super_id": "molten_colossus", "super_name": "Molten Colossus",
		"super_desc": "Roam for 8 s in lava armour with 60% damage reduction; slams send fire waves 9 m ahead.",
		"super_duration": 8.0, "super_style": "roaming",
		"melee_name": "Molten Fist", "melee_desc": "An uppercut for 85 with enormous poise damage and Ignite.",
		"melee_damage": 85.0, "melee_cooldown": 14.0, "melee_buildup": 80.0,
		"grenade_name": "Magma Charge", "grenade_desc": "Sticks, then erupts for 95 in 3.8 m.",
		"grenade_damage": 95.0, "grenade_cooldown": 24.0, "grenade_radius": 3.8,
		"stat_bonus": {"armor": 10, "strength": 6},
		"aspects": [
			_aspect("lava_blood", "Lava Blood", "During your super, damage resist +12%.", {"super_resist": 0.12}),
			_aspect("hammerfall", "Hammerfall", "Heavy attacks deal +30% damage.", {"heavy_damage": 0.3}),
			_aspect("ember_guard", "Ember Guard", "Ignites grant 15 barrier.", {"barrier_on_ignite": 15.0}),
		],
	})
	_add_subclass({
		"id": "tank_lightning", "class_id": "tank", "element": Elements.LIGHTNING,
		"display_name": "Stormwall", "title": "Lightning · Tank",
		"description": "A grounded circuit. Everything that touches the shield learns the same lesson.",
		"super_id": "voltaic_bulwark", "super_name": "Voltaic Bulwark",
		"super_desc": "Roam for 8 s with a conducting shield: blocks arc lightning to nearby foes and slams chain.",
		"super_duration": 8.0, "super_style": "roaming",
		"melee_name": "Thunderclap", "melee_desc": "Slam for 70 in a 3 m ring and Jolt everything hit.",
		"melee_damage": 70.0, "melee_cooldown": 13.0, "melee_buildup": 75.0,
		"grenade_name": "Arc Charge", "grenade_desc": "Detonates in a chaining ring for 60.",
		"grenade_damage": 60.0, "grenade_cooldown": 21.0, "grenade_radius": 3.2,
		"stat_bonus": {"armor": 8, "health": 8},
		"aspects": [
			_aspect("grounded", "Grounded", "Super gauge fills 20% faster.", {"super_gain": 0.2}),
			_aspect("chain_wall", "Chain Wall", "Your barrier arcs lightning at attackers.", {"barrier_chain": 1.0}),
			_aspect("overload", "Overload", "Grenade damage +30%.", {"grenade_damage": 0.3}),
		],
	})
	_add_subclass({
		"id": "tank_ice", "class_id": "tank", "element": Elements.ICE,
		"display_name": "Glacierborn", "title": "Ice · Tank",
		"description": "Cover is a resource. You bring your own, and you never run out.",
		"super_id": "glacier_tomb", "super_name": "Glacier Tomb",
		"super_desc": "Instantly encase the arena: ice walls as permanent cover, freeze foes, then a 160 shatterwave.",
		"super_duration": 2.5, "super_style": "immediate",
		"melee_name": "Permafrost Slam", "melee_desc": "Freezes a cone for 74 and leaves a slowing floor.",
		"melee_damage": 74.0, "melee_cooldown": 14.0, "melee_buildup": 85.0,
		"grenade_name": "Frost Charge", "grenade_desc": "Erupts into an ice wall 4 m wide.",
		"grenade_damage": 50.0, "grenade_cooldown": 23.0, "grenade_radius": 4.0,
		"stat_bonus": {"armor": 12, "strength": 6},
		"aspects": [
			_aspect("glacial_bulwark", "Glacial Bulwark", "Barrier health +50%.", {"barrier_health": 0.5}),
			_aspect("shatterguard", "Shatterguard", "Shatter damage +30%.", {"shatter_damage": 0.3}),
			_aspect("cold_comfort", "Cold Comfort", "Regeneration starts 30% sooner.", {"regen_delay": -0.3}),
		],
	})

	# --- Rogue ----------------------------------------------------------------
	_add_subclass({
		"id": "rogue_fire", "class_id": "rogue", "element": Elements.FIRE,
		"display_name": "Emberdancer", "title": "Fire · Rogue",
		"description": "A duel is a dance. Leave a trail of embers and let them follow the choreography.",
		"super_id": "solar_waltz", "super_name": "Solar Waltz",
		"super_desc": "Roam for 7 s: attacks become dashing strikes that leave igniting afterimages.",
		"super_duration": 7.0, "super_style": "roaming",
		"melee_name": "Cinder Slash", "melee_desc": "Dash-slash for 66 that scorches everything crossed.",
		"melee_damage": 66.0, "melee_cooldown": 10.0, "melee_buildup": 55.0,
		"grenade_name": "Ember Knife Fan", "grenade_desc": "Throws a cone of burning knives for 65.",
		"grenade_damage": 65.0, "grenade_cooldown": 19.0, "grenade_radius": 3.0,
		"stat_bonus": {"mobility": 10, "strength": 6},
		"aspects": [
			_aspect("dancers_tempo", "Dancer's Tempo", "Attack speed +15%.", {"attack_speed": 0.15}),
			_aspect("ignition_coating", "Ignition Coating", "Scorch buildup +40%.", {"scorch_buildup": 0.4}),
			_aspect("waltz_partner", "Waltz Partner", "Solar Waltz gains one extra dash.", {"super_dash": 1}),
		],
	})
	_add_subclass({
		"id": "rogue_lightning", "class_id": "rogue", "element": Elements.LIGHTNING,
		"display_name": "Stormstep", "title": "Lightning · Rogue",
		"description": "Between one heartbeat and the next, you are somewhere else entirely.",
		"super_id": "tempest_step", "super_name": "Tempest Step",
		"super_desc": "Roam for 6 s: dash as an arc, marking up to 3 targets and detonating them for 110 each.",
		"super_duration": 6.0, "super_style": "roaming",
		"melee_name": "Static Blink", "melee_desc": "Blink 5 m and strike for 60 with heavy Jolt.",
		"melee_damage": 60.0, "melee_cooldown": 9.0, "melee_buildup": 60.0,
		"grenade_name": "Static Knives", "grenade_desc": "Knives that chain between three foes for 50.",
		"grenade_damage": 50.0, "grenade_cooldown": 18.0, "grenade_radius": 3.0,
		"stat_bonus": {"mobility": 12, "intellect": 6},
		"aspects": [
			_aspect("arc_runner", "Arc Runner", "Movement speed +8%.", {"move_speed": 0.08}),
			_aspect("live_wire", "Live Wire", "Melee hits restore 4% super.", {"super_on_hit": 0.04}),
			_aspect("static_cloak", "Static Cloak", "Shift cooldown -25%.", {"class_ability_cooldown": -0.25}),
		],
	})
	_add_subclass({
		"id": "rogue_ice", "class_id": "rogue", "element": Elements.ICE,
		"display_name": "Shardrunner", "title": "Ice · Rogue",
		"description": "Cold is patient. You are not, but the ice makes up for it.",
		"super_id": "shatterpoint", "super_name": "Shatterpoint",
		"super_desc": "Instantly mark a 10 m area: every frozen foe detonates for 220 and the mark pulses three times.",
		"super_duration": 1.5, "super_style": "immediate",
		"melee_name": "Shiver Strike", "melee_desc": "Stab for 58; Shatters frozen targets for triple damage.",
		"melee_damage": 58.0, "melee_cooldown": 11.0, "melee_buildup": 65.0,
		"grenade_name": "Frost Knives", "grenade_desc": "Freezing knives that Shatter on impact for 60.",
		"grenade_damage": 60.0, "grenade_cooldown": 20.0, "grenade_radius": 3.2,
		"stat_bonus": {"mobility": 8, "recovery": 10},
		"aspects": [
			_aspect("cold_blooded", "Cold Blooded", "Crit chance +10%.", {"crit_chance": 0.1}),
			_aspect("shatterline", "Shatterline", "Shatter damage +35%.", {"shatter_damage": 0.35}),
			_aspect("rime_step", "Rime Step", "Gain one extra dash charge.", {"dash_charges": 1}),
		],
	})


func _aspect(id: String, display_name: String, description: String, modifiers: Dictionary) -> AspectDef:
	var aspect := AspectDef.new()
	aspect.id = id
	aspect.display_name = display_name
	aspect.description = description
	aspect.modifiers = modifiers
	return aspect


func _add_subclass(data: Dictionary) -> void:
	var subclass := SubclassDef.new()
	subclass.id = str(data["id"])
	subclass.class_id = str(data["class_id"])
	subclass.element = int(data["element"])
	subclass.display_name = str(data["display_name"])
	subclass.title = str(data["title"])
	subclass.description = str(data["description"])
	subclass.super_id = str(data["super_id"])
	subclass.super_name = str(data["super_name"])
	subclass.super_desc = str(data["super_desc"])
	subclass.super_duration = float(data["super_duration"])
	subclass.super_style = str(data["super_style"])
	subclass.melee_name = str(data["melee_name"])
	subclass.melee_desc = str(data["melee_desc"])
	subclass.melee_damage = float(data["melee_damage"])
	subclass.melee_cooldown = float(data["melee_cooldown"])
	subclass.melee_buildup = float(data["melee_buildup"])
	subclass.grenade_name = str(data["grenade_name"])
	subclass.grenade_desc = str(data["grenade_desc"])
	subclass.grenade_damage = float(data["grenade_damage"])
	subclass.grenade_cooldown = float(data["grenade_cooldown"])
	subclass.grenade_radius = float(data["grenade_radius"])
	subclass.stat_bonus = data["stat_bonus"]
	for aspect in data["aspects"]:
		subclass.aspects.append(aspect as AspectDef)
	subclasses[subclass.id] = subclass


func _build_enemies() -> void:
	_add_enemy("husk", "Vault Husk", "grunt", 110.0, 0.0, Elements.NONE, 14.0, Elements.NONE, 4.3, 2.2, 1.5, 20.0, 25, Color("#6b6480"), Color("#9a8f7a"), 1.0, false, false)
	_add_enemy("stalker", "Ash Stalker", "stalker", 85.0, 0.0, Elements.NONE, 16.0, Elements.FIRE, 6.4, 2.0, 1.1, 12.0, 35, Color("#5b4a4a"), Elements.color_of(Elements.FIRE), 0.92, false, false)
	_add_enemy("brute", "Cinder Brute", "brute", 265.0, 0.0, Elements.NONE, 27.0, Elements.FIRE, 3.1, 2.9, 2.1, 65.0, 55, Color("#7a4a35"), Elements.color_of(Elements.FIRE), 1.3, false, false)
	_add_enemy("seer", "Storm Seer", "caster", 95.0, 40.0, Elements.LIGHTNING, 18.0, Elements.LIGHTNING, 3.5, 15.0, 2.4, 10.0, 40, Color("#3f4a66"), Elements.color_of(Elements.LIGHTNING), 1.0, false, true)
	_add_enemy("elite_warden", "Glacier Warden", "elite", 430.0, 180.0, Elements.ICE, 30.0, Elements.ICE, 3.7, 2.8, 1.9, 90.0, 120, Color("#43536b"), Elements.color_of(Elements.ICE), 1.5, false, false)
	_add_enemy("vault_warden", "Vault Warden", "boss", 2400.0, 420.0, Elements.LIGHTNING, 34.0, Elements.LIGHTNING, 4.0, 3.4, 1.5, 260.0, 900, Color("#6d5f8a"), Elements.color_of(Elements.LIGHTNING), 2.6, true, false)

	# --- Glassfall: the Stormbound -----------------------------------------
	_add_enemy("tide_marauder", "Tidebound Marauder", "grunt", 150.0, 0.0, Elements.NONE, 18.0, Elements.LIGHTNING, 4.6, 2.2, 1.4, 25.0, 30, Color("#3d5c66"), Color("#6fd6c6"), 1.0, false, false)
	_add_enemy("salt_stalker", "Salt Stalker", "stalker", 110.0, 0.0, Elements.NONE, 20.0, Elements.ICE, 6.8, 2.0, 1.0, 14.0, 40, Color("#4a5f6a"), Elements.color_of(Elements.ICE), 0.94, false, false)
	_add_enemy("reef_brute", "Reefbreaker", "brute", 340.0, 90.0, Elements.LIGHTNING, 30.0, Elements.LIGHTNING, 3.3, 2.9, 2.0, 70.0, 65, Color("#33525c"), Color("#6fd6c6"), 1.32, false, false)
	_add_enemy("storm_herald", "Storm Herald", "caster", 130.0, 130.0, Elements.LIGHTNING, 24.0, Elements.LIGHTNING, 3.6, 14.0, 2.2, 12.0, 55, Color("#2f4c66"), Elements.color_of(Elements.LIGHTNING), 1.0, false, true)
	_add_enemy("drowned_choir", "Drowned Choir", "elite", 520.0, 220.0, Elements.LIGHTNING, 34.0, Elements.LIGHTNING, 3.9, 2.8, 1.8, 100.0, 150, Color("#3b5a63"), Color("#9fe8dd"), 1.5, false, false)
	_add_enemy("hollow_tide", "The Hollow Tide", "boss", 3000.0, 520.0, Elements.LIGHTNING, 40.0, Elements.LIGHTNING, 4.2, 3.6, 1.5, 300.0, 1200, Color("#2a4a55"), Color("#9fe8dd"), 2.7, true, false)
	enemies["hollow_tide"].summon_id = "tide_marauder"


func _add_enemy(
	id: String,
	display_name: String,
	archetype: String,
	health: float,
	shield: float,
	shield_element: int,
	damage: float,
	element: int,
	speed: float,
	attack_range: float,
	attack_cooldown: float,
	poise: float,
	xp: int,
	body_color: Color,
	accent_color: Color,
	body_scale: float,
	is_boss: bool,
	ranged: bool
) -> void:
	var definition := EnemyDef.new()
	definition.id = id
	definition.display_name = display_name
	definition.archetype = archetype
	definition.health = health
	definition.shield = shield
	definition.shield_element = shield_element
	definition.damage = damage
	definition.element = element
	definition.speed = speed
	definition.attack_range = attack_range
	definition.attack_cooldown = attack_cooldown
	definition.poise = poise
	definition.xp = xp
	definition.body_color = body_color
	definition.accent_color = accent_color
	definition.body_scale = body_scale
	definition.is_boss = is_boss
	definition.ranged = ranged
	enemies[id] = definition


func _build_missions() -> void:
	var mission := MissionDef.new()
	mission.id = "cinder_vault"
	mission.display_name = "Cinder Vault"
	mission.description = "Something in the old vault is still burning. Break the gate guard, survive the hall, then put the Warden back to sleep."
	mission.power = 12
	mission.xp_reward = 320
	mission.shard_reward = 140
	mission.boss_id = "vault_warden"
	mission.boss_name = "Vault Warden"
	mission.arena_radius = 24.0
	mission.accent = Elements.color_of(Elements.FIRE)
	mission.encounters = [
		{
			"id": "gate_yard",
			"name": "Gate Yard",
			"objective": "Break the gate guard",
			"waves": [["husk", "husk", "husk"], ["husk", "stalker"]],
		},
		{
			"id": "ember_hall",
			"name": "Ember Hall",
			"objective": "Survive the hall ambush",
			"waves": [["seer", "husk", "husk"], ["brute", "husk"]],
		},
		{
			"id": "warden_gallery",
			"name": "Warden Gallery",
			"objective": "Silence the gallery",
			"waves": [["stalker", "stalker", "seer"], ["elite_warden", "husk", "husk"]],
		},
	]
	mission.destination_id = "emberfall"
	_missions[mission.id] = mission

	_missions["breakwater"] = _mission_from({
		"id": "breakwater",
		"display_name": "Breakwater Landing",
		"description": "The Stormbound are dragging a reliquary out of the surf. Hit the landing before it reaches the tide line.",
		"power": 18,
		"xp_reward": 380,
		"shard_reward": 160,
		"marks_reward": 40,
		"rep_reward": 60,
		"destination_id": "glassfall",
		"arena_radius": 24.0,
		"accent": Elements.color_of(Elements.LIGHTNING),
		"encounters": [
			{"id": "surf_line", "name": "Surf Line", "objective": "Break the landing party",
				"waves": [["tide_marauder", "tide_marauder", "salt_stalker"], ["tide_marauder", "storm_herald"]]},
			{"id": "wreck_yard", "name": "Wreck Yard", "objective": "Clear the wreck yard",
				"waves": [["salt_stalker", "salt_stalker", "reef_brute"], ["storm_herald", "tide_marauder"]]},
		],
	})
	_missions["sunken_choir"] = _mission_from({
		"id": "sunken_choir",
		"display_name": "The Sunken Choir",
		"description": "The Drowned Choir is still singing under the outpost. Go down and teach them a different note.",
		"power": 24,
		"xp_reward": 460,
		"shard_reward": 200,
		"marks_reward": 60,
		"rep_reward": 90,
		"destination_id": "glassfall",
		"requires_mission": "breakwater",
		"arena_radius": 25.0,
		"accent": Elements.color_of(Elements.ICE),
		"encounters": [
			{"id": "choir_steps", "name": "Choir Steps", "objective": "Silence the choir steps",
				"waves": [["tide_marauder", "salt_stalker", "salt_stalker"], ["storm_herald", "storm_herald", "tide_marauder"]]},
			{"id": "drowned_nave", "name": "Drowned Nave", "objective": "Break the drowned nave",
				"waves": [["reef_brute", "tide_marauder", "tide_marauder"], ["drowned_choir", "salt_stalker"]]},
			{"id": "salt_altar", "name": "Salt Altar", "objective": "Clear the salt altar",
				"waves": [["drowned_choir", "storm_herald", "tide_marauder"]]},
		],
	})
	_missions["storms_eye"] = _mission_from({
		"id": "storms_eye",
		"display_name": "Storm's Eye",
		"description": "The Hollow Tide has come ashore. End it before the storm decides the outpost belongs to the sea.",
		"power": 30,
		"xp_reward": 700,
		"shard_reward": 280,
		"marks_reward": 100,
		"rep_reward": 150,
		"destination_id": "glassfall",
		"requires_mission": "sunken_choir",
		"boss_id": "hollow_tide",
		"boss_name": "Hollow Tide",
		"arena_radius": 27.0,
		"accent": Elements.color_of(Elements.LIGHTNING),
		"encounters": [
			{"id": "storm_break", "name": "Storm Break", "objective": "Hold the storm break",
				"waves": [["tide_marauder", "salt_stalker", "storm_herald"], ["reef_brute", "tide_marauder", "salt_stalker"]]},
			{"id": "tide_stair", "name": "Tide Stair", "objective": "Climb the tide stair",
				"waves": [["drowned_choir", "storm_herald", "tide_marauder"], ["reef_brute", "salt_stalker", "storm_herald"]]},
		],
	})


func _mission_from(data: Dictionary) -> MissionDef:
	var mission := MissionDef.new()
	mission.id = str(data["id"])
	mission.display_name = str(data["display_name"])
	mission.description = str(data["description"])
	mission.power = int(data["power"])
	mission.xp_reward = int(data.get("xp_reward", 250))
	mission.shard_reward = int(data.get("shard_reward", 120))
	mission.marks_reward = int(data.get("marks_reward", 0))
	mission.rep_reward = int(data.get("rep_reward", 0))
	mission.destination_id = str(data.get("destination_id", "emberfall"))
	mission.requires_mission = str(data.get("requires_mission", ""))
	mission.boss_id = str(data.get("boss_id", ""))
	mission.boss_name = str(data.get("boss_name", ""))
	mission.arena_radius = float(data.get("arena_radius", 22.0))
	mission.accent = data.get("accent", Color("#ff6a3d"))
	mission.encounters = data.get("encounters", [])
	return mission
