extends Node3D

## Hub vendor. Press E to open the vendor screen.


func _ready() -> void:
	add_to_group("interactable")


func interact(_player: Node) -> void:
	EventBus.screen_requested.emit("vendor")
