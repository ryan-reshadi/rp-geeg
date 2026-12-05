extends Node

## Impact freeze measured in real time. Kept as an autoload so every hit in the game
## pauses the same amount, and so a super that slows time does not break the timer.

var _remaining := 0.0
var _active_scale := 1.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS


func request(duration: float, scale: float = 0.12) -> void:
	if duration <= 0.0 or bool(GameState.settings().get("reduce_motion", false)):
		return
	_remaining = maxf(_remaining, duration)
	_active_scale = clampf(scale, 0.01, 1.0)
	Engine.time_scale = _active_scale


func clear() -> void:
	_remaining = 0.0
	Engine.time_scale = 1.0


func _process(delta: float) -> void:
	if _remaining <= 0.0:
		return
	var scaled := maxf(Engine.time_scale, 0.001)
	_remaining -= delta / scaled
	if _remaining <= 0.0:
		Engine.time_scale = 1.0
