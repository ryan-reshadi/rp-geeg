extends Node3D

## Hub mission board. Press E to open the mission select screen.


func _ready() -> void:
	add_to_group("interactable")


func interact(_player: Node) -> void:
	EventBus.screen_requested.emit("missions")
