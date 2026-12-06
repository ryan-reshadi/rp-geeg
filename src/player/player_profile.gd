class_name PlayerProfile
extends RefCounted

## Everything the player owns and has chosen. Serialized by SaveSystem with a schema
## version so older saves migrate instead of being thrown away.

const SCHEMA_VERSION := 5

var character_name := "Wanderer"
var class_id := "mage"
var subclass_id := "mage_fire"
var aspects: Array[String] = []
var fragments: Array[String] = []
var level := 1
var xp := 0
var shards := 250
var power_hint := 1
var inventory := PlayerInventory.new()
## First-run checklist. Keys mirror GameState.TUTORIAL_STEPS.
var tutorial := {"move": false, "melee": false, "ability": false, "super": false, "deploy": false}
var quest_claimed := false
## Glassfall's currency and per-faction standing.
var marks := 0
var reputation := {"glassfall": 0}
var completed_missions: Array[String] = []
## Cosmetic weapon looks: slot -> weapon definition id. Free once the weapon is owned.
var transmog := {}
var settings := {
	"fov": 82.0,
	"mouse_sensitivity": 0.0022,
	"invert_y": false,
	"camera_default_first_person": false,
	"screen_shake": true,
	"damage_numbers": true,
	"master_volume": 0.8,
	"music_volume": 0.6,
	"sfx_volume": 0.8,
	"reduce_motion": false,
	"hit_flash": 0.6,
	"stick_sensitivity": 2.6,
	"bindings": {},
}


func can_equip(item: ItemInstance) -> bool:
	if item == null:
		return false
	return item.class_id() == "" or item.class_id() == class_id


## Equipping through the profile enforces class restrictions in one place.
func equip_item(item: ItemInstance) -> bool:
	if not can_equip(item):
		return false
	if not inventory.equip(item):
		return false
	ensure_valid()
	return true


func subclass_def() -> SubclassDef:
	return ContentDB.get_subclass(subclass_id)


func class_def() -> ClassDef:
	return ContentDB.get_class_def(class_id)


func power_level() -> float:
	return inventory.power_level()


## The weapon definition whose look is worn in a slot, or null when the real weapon shows.
func transmog_definition(slot: String) -> WeaponDef:
	var def_id := str(transmog.get(slot, ""))
	if def_id == "":
		return null
	var definition := GearDB.get_weapon(def_id)
	if definition == null or not inventory.owns_weapon(def_id):
		return null
	return definition


func xp_to_next() -> int:
	return 120 + level * 90


func add_xp(amount: int) -> int:
	xp += maxi(amount, 0)
	var levels := 0
	while xp >= xp_to_next():
		xp -= xp_to_next()
		level += 1
		levels += 1
	return levels


func ensure_valid() -> void:
	character_name = sanitize_name(character_name)
	var class_def_value := ContentDB.get_class_def(class_id)
	if class_def_value == null:
		class_id = "mage"
	var subclass := ContentDB.get_subclass(subclass_id)
	if subclass == null or subclass.class_id != class_id:
		subclass_id = class_id + "_fire"
		subclass = ContentDB.get_subclass(subclass_id)
	if subclass != null:
		var aspect_ids: Array[String] = []
		for aspect in subclass.aspects:
			aspect_ids.append(aspect.id)
		aspects = _sanitize(aspects, aspect_ids, 2)
		var fragment_ids: Array[String] = []
		for fragment in ContentDB.fragments_for_element(subclass.element):
			fragment_ids.append(fragment.id)
		fragments = _sanitize(fragments, fragment_ids, 2)
	for slot in transmog.keys():
		if transmog_definition(slot) == null:
			transmog.erase(slot)
	# Gear from another class cannot stay equipped after a class swap.
	for slot in PlayerInventory.SLOTS:
		var item := inventory.equipped_in(slot)
		if item != null and item.class_id() != "" and item.class_id() != class_id:
			inventory.unequip(slot)
	inventory.autoequip(class_id)


func _sanitize(chosen: Array[String], allowed: Array[String], required: int) -> Array[String]:
	var result: Array[String] = []
	for entry in chosen:
		if entry in allowed and entry not in result:
			result.append(entry)
	for entry in allowed:
		if result.size() >= required:
			break
		if entry not in result:
			result.append(entry)
	return result


func to_dict() -> Dictionary:
	return {
		"schema": SCHEMA_VERSION,
		"character_name": character_name,
		"class_id": class_id,
		"subclass_id": subclass_id,
		"aspects": aspects,
		"fragments": fragments,
		"level": level,
		"xp": xp,
		"shards": shards,
		"inventory": inventory.to_dict(),
		"tutorial": tutorial,
		"quest_claimed": quest_claimed,
		"marks": marks,
		"reputation": reputation,
		"completed_missions": completed_missions,
		"transmog": transmog,
		"settings": settings,
	}


static func from_dict(data: Dictionary) -> PlayerProfile:
	var profile := PlayerProfile.new()
	# Schema 1 had no fragments/aspects arrays; defaults fill them during ensure_valid().
	profile.character_name = sanitize_name(str(data.get("character_name", "Wanderer")))
	profile.class_id = str(data.get("class_id", "mage"))
	profile.subclass_id = str(data.get("subclass_id", "mage_fire"))
	profile.aspects.clear()
	for aspect_id in data.get("aspects", []):
		profile.aspects.append(str(aspect_id))
	profile.fragments.clear()
	for fragment_id in data.get("fragments", []):
		profile.fragments.append(str(fragment_id))
	profile.level = maxi(int(data.get("level", 1)), 1)
	profile.xp = maxi(int(data.get("xp", 0)), 0)
	profile.shards = maxi(int(data.get("shards", 250)), 0)
	profile.inventory = PlayerInventory.from_dict(data.get("inventory", {}))
	var tutorial_data: Dictionary = data.get("tutorial", {})
	for step in profile.tutorial.keys():
		profile.tutorial[step] = bool(tutorial_data.get(step, false))
	profile.quest_claimed = bool(data.get("quest_claimed", false))
	profile.marks = maxi(int(data.get("marks", 0)), 0)
	profile.reputation = {"glassfall": 0}
	var reputation_data: Dictionary = data.get("reputation", {})
	for faction in profile.reputation.keys():
		profile.reputation[faction] = maxi(int(reputation_data.get(faction, 0)), 0)
	profile.completed_missions.clear()
	for mission_id in data.get("completed_missions", []):
		var id := str(mission_id)
		if ContentDB.get_mission(id) != null and id not in profile.completed_missions:
			profile.completed_missions.append(id)
	profile.transmog = {}
	var transmog_data: Dictionary = data.get("transmog", {})
	for slot in PlayerInventory.SLOTS:
		var def_id := str(transmog_data.get(slot, ""))
		if def_id != "" and GearDB.get_weapon(def_id) != null:
			profile.transmog[slot] = def_id
	var loaded_settings: Dictionary = data.get("settings", {})
	for key in loaded_settings.keys():
		if profile.settings.has(key):
			profile.settings[key] = loaded_settings[key]
	profile.ensure_valid()
	# Schema 5 replaces every legacy gear stash with the single basic weapon. This is
	# deliberately destructive: the old starter kit no longer exists.
	if int(data.get("schema", 1)) < 5:
		GearDB.beginner_loadout(profile)
	return profile


static func sanitize_name(value: String) -> String:
	var cleaned := value.strip_edges().left(20).strip_edges()
	if cleaned == "":
		return "Wanderer"
	return cleaned
