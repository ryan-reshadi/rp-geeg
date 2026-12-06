class_name TideVendorScreen
extends UIScreen

## Glassfall's destination broker. Stock is fixed, priced in Tideglass Marks, and
## gated by standing; all of that lives in TideMarket.

var _list: VBoxContainer
var _marks: Label
var _standing: Label
var _buy_buttons: Array[Button] = []
var _focus_index := 0


func _build() -> void:
	var accent := Color("#6fd6c6")
	body.add_child(UIKit.title("The Tide Broker"))
	_marks = UIKit.label("", 14, accent)
	body.add_child(_marks)
	_standing = UIKit.label("", 13, UIKit.MUTED)
	body.add_child(_standing)
	body.add_child(UIKit.muted("Marks are earned on Glassfall activities. Standing unlocks the shelf; it is never spent."))
	_list = VBoxContainer.new()
	_list.add_theme_constant_override("separation", 8)
	body.add_child(_list)
	body.add_child(UIKit.button("Close  ·  Esc", close))


func refresh() -> void:
	var profile := GameState.profile
	if profile == null:
		return
	var accent := Color("#6fd6c6")
	_marks.text = "Tideglass Marks: %d" % profile.marks
	var reputation := int(profile.reputation.get(TideMarket.FACTION, 0))
	var next := TideMarket.next_rank_at(reputation)
	_standing.text = "Standing: %s · %d" % [TideMarket.rank_name(reputation), reputation]
	if next > 0:
		_standing.text += "  (%d to next rank)" % maxi(next - reputation, 0)
	UIKit.clear(_list)
	_buy_buttons.clear()
	var rank := TideMarket.rank_for(reputation)
	for offer in TideMarket.offers(profile):
		var row := PanelContainer.new()
		row.add_theme_stylebox_override("panel", UIKit.panel_style(UIKit.BG_SOFT, accent, 1, 8, 10))
		_list.add_child(row)
		var line := HBoxContainer.new()
		line.add_theme_constant_override("separation", 12)
		row.add_child(line)
		var info := VBoxContainer.new()
		info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		line.add_child(info)
		info.add_child(UIKit.label(str(offer["title"]), 16, accent))
		info.add_child(UIKit.muted(str(offer["detail"])))
		var required := int(offer["rank"])
		if rank < required:
			info.add_child(UIKit.muted("Requires %s" % str(TideMarket.RANKS[required]["name"])))
		var price := int(offer["price"])
		var affordable := profile.marks >= price and rank >= required
		var buy := UIKit.button("Buy · %d" % price)
		buy.disabled = not affordable
		if rank < required:
			buy.text = "Locked"
		buy.pressed.connect(_buy.bind(str(offer["id"])))
		line.add_child(buy)
		_buy_buttons.append(buy)
	if visible:
		focus_default()


func focus_default() -> void:
	var enabled: Array[Button] = []
	for button in _buy_buttons:
		if is_instance_valid(button) and not button.disabled:
			enabled.append(button)
	if enabled.is_empty():
		super.focus_default()
		return
	enabled[clampi(_focus_index, 0, enabled.size() - 1)].grab_focus()


func _buy(offer_id: String) -> void:
	var title := offer_id
	for offer in TideMarket.offers(GameState.profile):
		if str(offer["id"]) == offer_id:
			title = str(offer["title"])
			break
	var error := TideMarket.buy(GameState.profile, offer_id)
	if error != "":
		EventBus.notify.emit(error)
		return
	SaveSystem.save_game()
	EventBus.notify.emit("Purchased %s" % title)
	refresh()
