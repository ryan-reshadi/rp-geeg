class_name UIKit
extends RefCounted

## Shared interface styling. One place to change the panel language of the whole game.

const BG := Color("#14121d")
const BG_SOFT := Color("#1b1727")
const BORDER := Color("#3a3550")
const TEXT := Color("#e6e1f0")
const MUTED := Color("#9a93ad")
const ACCENT := Color("#e0a94a")
const DANGER := Color("#d9596a")


static func panel_style(
	bg: Color = BG, border: Color = BORDER, border_width: int = 1, radius: int = 10, margin: int = 18
) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = bg
	style.border_color = border
	style.set_border_width_all(border_width)
	style.set_corner_radius_all(radius)
	style.set_content_margin_all(float(margin))
	return style


static func panel(bg: Color = BG, border: Color = BORDER) -> PanelContainer:
	var container := PanelContainer.new()
	container.add_theme_stylebox_override("panel", panel_style(bg, border))
	return container


static func label(text: String, size: int = 15, color: Color = TEXT) -> Label:
	var node := Label.new()
	node.text = text
	node.add_theme_font_size_override("font_size", size)
	node.add_theme_color_override("font_color", color)
	return node


static func title(text: String, size: int = 30) -> Label:
	var node := label(text, size, ACCENT)
	node.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.6))
	return node


static func muted(text: String, size: int = 13) -> Label:
	var node := label(text, size, MUTED)
	node.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return node


static func button(text: String, callback: Callable = Callable()) -> Button:
	var node := Button.new()
	node.text = text
	node.add_theme_font_size_override("font_size", 15)
	node.custom_minimum_size = Vector2(0, 36)
	var normal := panel_style(BG_SOFT, BORDER, 1, 8, 10)
	var hover := panel_style(Color("#2b2440"), ACCENT, 1, 8, 10)
	var pressed := panel_style(Color("#3a3155"), ACCENT, 2, 8, 10)
	node.add_theme_stylebox_override("normal", normal)
	node.add_theme_stylebox_override("hover", hover)
	node.add_theme_stylebox_override("pressed", pressed)
	node.add_theme_stylebox_override("focus", hover)
	node.add_theme_color_override("font_color", TEXT)
	node.add_theme_color_override("font_hover_color", ACCENT)
	if callback.is_valid():
		node.pressed.connect(callback)
	node.pressed.connect(_play_click)
	return node


static func _play_click() -> void:
	var tree := Engine.get_main_loop() as SceneTree
	if tree == null:
		return
	var audio := tree.root.get_node_or_null("Audio")
	if audio != null:
		audio.call("play_ui")


static func bar(fill_color: Color = ACCENT, height: float = 10.0) -> ProgressBar:
	var node := ProgressBar.new()
	node.show_percentage = false
	node.min_value = 0.0
	node.max_value = 100.0
	node.value = 100.0
	node.custom_minimum_size = Vector2(0, height)
	var background := StyleBoxFlat.new()
	background.bg_color = Color(0, 0, 0, 0.6)
	background.set_corner_radius_all(int(height * 0.5))
	var fill := StyleBoxFlat.new()
	fill.bg_color = fill_color
	fill.set_corner_radius_all(int(height * 0.5))
	node.add_theme_stylebox_override("background", background)
	node.add_theme_stylebox_override("fill", fill)
	return node


static func spacer(height: float) -> Control:
	var node := Control.new()
	node.custom_minimum_size = Vector2(0, height)
	return node


static func texture_rect(path: String, min_size: Vector2, alpha: float = 1.0) -> TextureRect:
	var rect := TextureRect.new()
	if ResourceLoader.exists(path):
		rect.texture = load(path) as Texture2D
	rect.custom_minimum_size = min_size
	rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	rect.modulate = Color(1, 1, 1, alpha)
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return rect


static func full_rect(node: Control) -> void:
	node.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


static func clear(node: Node) -> void:
	for child in node.get_children():
		child.queue_free()


static func scroll_list(min_height: float = 300.0) -> ScrollContainer:
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(0, min_height)
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.follow_focus = true
	return scroll
