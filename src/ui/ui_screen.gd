class_name UIScreen
extends Control

## Base for every full-screen interface: dimmed backdrop, centred panel, close handling.

const BACKDROP_PATH := "res://assets/ui/key_art.jpg"

var hud: HUD = null
var body: VBoxContainer = null
var scroll: ScrollContainer = null


func setup(hud_ref: HUD) -> void:
	hud = hud_ref
	UIKit.full_rect(self)
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false

	var backdrop := UIKit.texture_rect(BACKDROP_PATH, Vector2.ZERO, 0.5)
	UIKit.full_rect(backdrop)
	add_child(backdrop)

	var dim := ColorRect.new()
	dim.color = Color(0.02, 0.015, 0.04, 0.78)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	UIKit.full_rect(dim)
	add_child(dim)

	var margin := MarginContainer.new()
	margin.mouse_filter = Control.MOUSE_FILTER_PASS
	margin.add_theme_constant_override("margin_left", 48)
	margin.add_theme_constant_override("margin_right", 48)
	margin.add_theme_constant_override("margin_top", 36)
	margin.add_theme_constant_override("margin_bottom", 36)
	UIKit.full_rect(margin)
	add_child(margin)

	var panel := UIKit.panel()
	margin.add_child(panel)

	# Screens taller than the window scroll instead of clipping their footer away.
	scroll = ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	# Keyboard and gamepad focus keep their target on screen without a mouse.
	scroll.follow_focus = true
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	panel.add_child(scroll)

	body = VBoxContainer.new()
	body.add_theme_constant_override("separation", 12)
	body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(body)
	_build()
	mouse_filter = Control.MOUSE_FILTER_STOP


func _build() -> void:
	pass


func refresh() -> void:
	pass


## Focus the first usable control so arrow keys and the d-pad work immediately.
## Gamepad back closes the screen; keyboard Esc is handled by the HUD's pause action.
func _input(event: InputEvent) -> void:
	if visible and event is InputEventJoypadButton and event.is_action_pressed("ui_cancel"):
		close()
		get_viewport().set_input_as_handled()


func focus_default() -> void:
	var target := _first_button(body)
	if target != null:
		target.grab_focus()


func _first_button(node: Node) -> Button:
	for child in node.get_children():
		var button := child as Button
		if button != null and button.visible and not button.disabled:
			return button
		var nested := _first_button(child)
		if nested != null:
			return nested
	return null


func close() -> void:
	if hud != null:
		hud.close_screen()
