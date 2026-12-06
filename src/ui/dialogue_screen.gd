class_name DialogueScreen
extends UIScreen

## One conversation at a time. Lines come from DialogueDB; the last line offers the
## conversation's action (train, open a screen, claim the tutorial reward).

var _conversation_id := ""
var _index := 0

var _speaker: Label
var _role: Label
var _line: Label
var _hint: Label
var _progress: Label
var _actions: HBoxContainer


func _build() -> void:
	_speaker = UIKit.title("", 32)
	body.add_child(_speaker)
	_role = UIKit.muted("", 13)
	body.add_child(_role)
	var separator := HSeparator.new()
	body.add_child(separator)
	_line = UIKit.label("", 18)
	_line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_line.custom_minimum_size = Vector2(0, 120)
	_line.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_child(_line)
	_hint = UIKit.muted("", 13)
	body.add_child(_hint)
	_progress = UIKit.muted("", 11)
	body.add_child(_progress)
	body.add_child(Control.new())
	_actions = HBoxContainer.new()
	_actions.add_theme_constant_override("separation", 10)
	body.add_child(_actions)
	body.add_child(UIKit.button("Close  ·  Esc", close))


## Called before the screen opens; also safe to call while it is visible.
func start(conversation_id: String) -> void:
	_conversation_id = conversation_id
	_index = 0
	if _speaker != null:
		_render()


func refresh() -> void:
	_render()


func focus_default() -> void:
	var target := _first_button(_actions)
	if target != null:
		target.grab_focus()


func _render() -> void:
	var conversation := DialogueDB.get_conversation(_conversation_id)
	if conversation.is_empty():
		_speaker.text = "No conversation"
		_role.text = ""
		_line.text = ""
		_hint.text = ""
		_progress.text = ""
		return
	var accent := Color.from_string(str(conversation.get("accent", "#ffffff")), UIKit.ACCENT)
	_speaker.text = str(conversation.get("speaker", ""))
	_speaker.add_theme_color_override("font_color", accent)
	_role.text = str(conversation.get("role", ""))
	var lines: Array = conversation.get("lines", [])
	if lines.is_empty():
		return
	_index = clampi(_index, 0, lines.size() - 1)
	_line.text = str(lines[_index])
	_progress.text = "%d / %d" % [_index + 1, lines.size()]
	_hint.text = _hint_text()
	UIKit.clear(_actions)
	if _index < lines.size() - 1:
		var next := UIKit.button("Continue")
		next.pressed.connect(_advance)
		_actions.add_child(next)
	else:
		var action := _available_action(conversation)
		if not action.is_empty():
			var button := UIKit.button(str(action["label"]))
			button.pressed.connect(_run_action)
			_actions.add_child(button)
	if visible:
		focus_default()


func _advance() -> void:
	var conversation := DialogueDB.get_conversation(_conversation_id)
	var lines: Array = conversation.get("lines", [])
	if _index < lines.size() - 1:
		_index += 1
	_render()


func _hint_text() -> String:
	if _conversation_id != "quest_giver" or GameState.profile == null:
		return ""
	if GameState.profile.quest_claimed:
		return "First Light is claimed. The board is yours."
	if GameState.tutorial_complete():
		return "Checklist complete — the purse is ready."
	return "%d of %d steps left. Watch the top-left of the HUD." % [
		GameState.tutorial_remaining(), GameState.TUTORIAL_STEPS.size()
	]


## Quest actions appear only when they can actually do something.
func _available_action(conversation: Dictionary) -> Dictionary:
	var kind := str(conversation.get("action_kind", ""))
	if kind == "":
		return {}
	if kind == "quest":
		if GameState.profile == null or GameState.profile.quest_claimed or not GameState.tutorial_complete():
			return {}
		return {"kind": kind, "label": "Claim First Light · %d Shards" % GameState.TUTORIAL_REWARD}
	return {
		"kind": kind,
		"value": str(conversation.get("action_value", "")),
		"label": str(conversation.get("action_label", "Continue")),
	}


func _run_action() -> void:
	var conversation := DialogueDB.get_conversation(_conversation_id)
	var action := _available_action(conversation)
	if action.is_empty():
		return
	match str(action.get("kind", "")):
		"class":
			_train(str(action.get("value", "")))
		"screen":
			var target := str(action.get("value", ""))
			if target != "":
				if hud != null:
					hud.open_screen(target)
		"quest":
			if GameState.claim_tutorial_reward():
				close()
		"training_reset":
			if hud != null and hud.main != null and hud.main.has_method("reset_training_range"):
				hud.main.call("reset_training_range")
			close()


func _train(class_id: String) -> void:
	if not GameState.set_class(class_id):
		return
	if hud != null and hud.main != null and hud.main.has_method("get_player"):
		var player = hud.main.call("get_player")
		if player != null:
			player.refresh_stats()
	EventBus.notify.emit("Trained as %s" % ContentDB.get_class_def(class_id).display_name)
	close()
