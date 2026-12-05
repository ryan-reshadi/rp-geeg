class_name PlayerInventory
extends RefCounted

## Equipped slots plus a stash. Slots: primary, secondary, helmet, chest, arms, legs.

const SLOTS := ["primary", "secondary", "helmet", "chest", "arms", "legs"]
const ARMOR_SLOTS := ["helmet", "chest", "arms", "legs"]

var equipped := {
	"primary": null,
	"secondary": null,
	"helmet": null,
	"chest": null,
	"arms": null,
	"legs": null,
}
var items: Array[ItemInstance] = []


func add(item: ItemInstance) -> void:
	if item == null:
		return
	items.append(item)


func remove(item: ItemInstance) -> void:
	items.erase(item)


func find(instance_id: int) -> ItemInstance:
	for item in items:
		if item.instance_id == instance_id:
			return item
	return null


func equipped_in(slot: String) -> ItemInstance:
	return equipped.get(slot, null) as ItemInstance


## Returns false when the item belongs to another class or the slot is unknown.
func equip(item: ItemInstance, class_id: String = "") -> bool:
	if item == null:
		return false
	if class_id != "" and item.class_id() != "" and item.class_id() != class_id:
		return false
	var slot := item.slot()
	if not equipped.has(slot):
		return false
	equipped[slot] = item
	if item not in items:
		items.append(item)
	return true


func unequip(slot: String) -> void:
	if equipped.has(slot):
		equipped[slot] = null


func equipped_items() -> Array[ItemInstance]:
	var result: Array[ItemInstance] = []
	for slot in SLOTS:
		var item := equipped_in(slot)
		if item != null:
			result.append(item)
	return result


func power_level() -> float:
	var values: Array[float] = []
	for slot in SLOTS:
		var item := equipped_in(slot)
		if item != null:
			values.append(float(item.power))
	if values.is_empty():
		return 1.0
	var total := 0.0
	for value in values:
		total += value
	return total / float(values.size())


func can_equip(item: ItemInstance, class_id: String) -> bool:
	if item == null:
		return false
	return item.class_id() == "" or item.class_id() == class_id


func best_item_for(slot: String, class_id: String) -> ItemInstance:
	var best: ItemInstance = null
	var best_score := -1.0
	for item in items:
		if item.slot() != slot:
			continue
		if item.class_id() != "" and item.class_id() != class_id:
			continue
		var value := item.score()
		if value > best_score:
			best_score = value
			best = item
	return best


## Fills any empty slot with the best owned item for the class, and swaps out gear that
## belongs to another class. Used on first boot and after a class change so the player is
## never naked and never holding another class's weapon.
func autoequip(class_id: String) -> void:
	for slot in SLOTS:
		var current := equipped_in(slot)
		if current != null and (current.class_id() == "" or current.class_id() == class_id):
			continue
		var candidate := best_item_for(slot, class_id)
		if candidate != null:
			equipped[slot] = candidate


func to_dict() -> Dictionary:
	var equipped_ids := {}
	for slot in equipped.keys():
		var item := equipped_in(slot)
		equipped_ids[slot] = item.instance_id if item != null else 0
	var item_data: Array = []
	for item in items:
		item_data.append(item.to_dict())
	return {"equipped": equipped_ids, "items": item_data}


static func from_dict(data: Dictionary) -> PlayerInventory:
	var inventory := PlayerInventory.new()
	for entry in data.get("items", []):
		inventory.items.append(ItemInstance.from_dict(entry))
	var equipped_ids: Dictionary = data.get("equipped", {})
	for slot in SLOTS:
		var wanted := int(equipped_ids.get(slot, 0))
		if wanted == 0:
			continue
		for item in inventory.items:
			if item.instance_id == wanted:
				inventory.equipped[slot] = item
				break
	return inventory
