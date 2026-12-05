class_name PlayerCamera
extends Node3D

## Third-person spring arm and first-person shoulder camera over one rig. The player
## body owns yaw; this node owns pitch, distance, FOV and shake.

var spring: SpringArm3D
var camera: Camera3D

var first_person := false
var default_fov := 82.0
var shake_enabled := true
var shake_strength := 0.0
var _fov_kick := 0.0
var _shake_offset := Vector2.ZERO


func _ready() -> void:
	spring = SpringArm3D.new()
	spring.name = "SpringArm"
	spring.spring_length = 4.2
	spring.margin = 0.3
	spring.collision_mask = 1
	spring.position = Vector3(0.0, 0.1, 0.0)
	add_child(spring)

	camera = Camera3D.new()
	camera.name = "Camera"
	camera.fov = default_fov
	camera.near = 0.05
	camera.far = 400.0
	camera.current = true
	spring.add_child(camera)


func setup(fov: float, start_first_person: bool, shake: bool) -> void:
	default_fov = fov
	shake_enabled = shake
	set_first_person(start_first_person)


func set_first_person(value: bool) -> void:
	first_person = value
	if spring == null:
		return
	spring.spring_length = 0.05 if first_person else 4.2
	camera.position = Vector3.ZERO
	camera.fov = default_fov


func toggle_view() -> void:
	set_first_person(not first_person)
	EventBus.notify.emit("Camera: %s" % ("First person" if first_person else "Third person"))


func set_pitch(pitch: float) -> void:
	rotation.x = pitch


## True when the spring arm has been pushed onto the body, so the model must be hidden
## instead of filling the frame with the back of a head.
func is_too_close() -> bool:
	if first_person:
		return true
	if camera == null:
		return false
	return camera.global_position.distance_to(global_position) < 1.05


func kick(amount: float) -> void:
	if bool(GameState.settings().get("reduce_motion", false)):
		return
	_fov_kick = maxf(_fov_kick, amount)


func shake(amount: float) -> void:
	if not shake_enabled or bool(GameState.settings().get("reduce_motion", false)):
		return
	shake_strength = minf(shake_strength + amount, 0.45)


func _process(delta: float) -> void:
	_fov_kick = move_toward(_fov_kick, 0.0, delta * 55.0)
	if camera != null:
		var target := default_fov + _fov_kick
		camera.fov = lerpf(camera.fov, target, clampf(delta * 8.0, 0.0, 1.0))
	if shake_strength > 0.0:
		shake_strength = move_toward(shake_strength, 0.0, delta * 1.4)
		_shake_offset = Vector2(randf_range(-1.0, 1.0), randf_range(-1.0, 1.0)) * shake_strength
	else:
		_shake_offset = _shake_offset.lerp(Vector2.ZERO, clampf(delta * 12.0, 0.0, 1.0))
	if camera != null:
		camera.h_offset = _shake_offset.x
		camera.v_offset = _shake_offset.y
