extends Node3D

## Glassfall broker. Press E to open the destination market.


func _ready() -> void:
	add_to_group("interactable")


func interact(_player: Node) -> void:
	EventBus.screen_requested.emit("tide_vendor")
