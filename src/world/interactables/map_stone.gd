extends Node3D

## Outpost waystone. Press E to open the map and travel back to the Bastion.


func _ready() -> void:
	add_to_group("interactable")


func interact(_player: Node) -> void:
	EventBus.screen_requested.emit("map")
