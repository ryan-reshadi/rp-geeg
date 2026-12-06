class_name TideMarket
extends RefCounted

## Glassfall's fixed stock and the reputation ranks that unlock it. Pure data plus one
## purchase path so the vendor screen and tests cannot disagree about price or gating.

const FACTION := "glassfall"
const RANKS := [
	{"name": "Stranded", "at": 0},
	{"name": "Tidefriend", "at": 120},
	{"name": "Stormsworn", "at": 400},
	{"name": "Eye of the Storm", "at": 900},
]
const SET_IDS := {
	"mage": "mage_tidecaller",
	"tank": "tank_breakwater",
	"rogue": "rogue_saltwalker",
}
const PIECES := [
	{"slot": "helmet", "price": 70},
	{"slot": "chest", "price": 110},
	{"slot": "arms", "price": 60},
	{"slot": "legs", "price": 80},
]
const TRIDENT_PRICE := 240


static func rank_for(reputation: int) -> int:
	var rank := 0
	for index in range(RANKS.size()):
		if reputation >= int(RANKS[index]["at"]):
			rank = index
	return rank


static func rank_name(reputation: int) -> String:
	return str(RANKS[rank_for(reputation)]["name"])


static func next_rank_at(reputation: int) -> int:
	var rank := rank_for(reputation)
	if rank + 1 >= RANKS.size():
		return -1
	return int(RANKS[rank + 1]["at"])


## Offers for the player's class. Rank and price are checked by buy(), never the screen.
static func offers(profile: PlayerProfile) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	if profile == null:
		return result
	var set_id := str(SET_IDS.get(profile.class_id, ""))
	for piece in PIECES:
		var def_id := "%s_%s" % [set_id, str(piece["slot"])]
		var definition := GearDB.get_armor(def_id)
		if definition == null:
			continue
		result.append({
			"id": def_id,
			"kind": "armor",
			"title": definition.display_name,
			"detail": "Part of the %s set · power 16" % definition.set_id.split("_")[1].capitalize(),
			"price": int(piece["price"]),
			"rank": 1,
			"power": 16,
		})
	if profile.class_id == "tank":
		var trident := GearDB.get_weapon("tidecallers_trident")
		if trident != null:
			result.append({
				"id": trident.id,
				"kind": "weapon",
				"title": trident.display_name,
				"detail": "Trident · lightning · power 18",
				"price": TRIDENT_PRICE,
				"rank": 2,
				"power": 18,
			})
	return result


## Returns an empty string on success, otherwise the reason the purchase was refused.
static func buy(profile: PlayerProfile, offer_id: String) -> String:
	if profile == null:
		return "No profile loaded"
	var offer := {}
	for candidate in offers(profile):
		if str(candidate["id"]) == offer_id:
			offer = candidate
			break
	if offer.is_empty():
		return "That offer is not available to this class"
	var reputation := int(profile.reputation.get(FACTION, 0))
	if rank_for(reputation) < int(offer["rank"]):
		return "Requires %s standing" % str(RANKS[int(offer["rank"])]["name"])
	var price := int(offer["price"])
	if profile.marks < price:
		return "Not enough Tideglass Marks"
	var item: ItemInstance = null
	if str(offer["kind"]) == "weapon":
		item = GearDB.make_weapon(offer_id, int(offer["power"]), 3)
	else:
		item = GearDB.make_armor(offer_id, int(offer["power"]), 2)
	if item == null:
		return "That item could not be forged"
	profile.marks -= price
	profile.inventory.add(item)
	return ""
