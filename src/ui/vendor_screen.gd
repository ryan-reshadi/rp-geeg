class_name VendorScreen
extends UIScreen

## Hub vendor: a rotating stock of gear bought with Ember Shards.

var _stock: Array[ItemInstance] = []
var _prices: Array[int] = []
var _list: VBoxContainer
var _shards: Label
var _buy_buttons: Array[Button] = []
var _focus_index := 0


func _build() -> void:
	body.add_child(UIKit.title("Quartermaster"))
	_shards = UIKit.label("", 14, UIKit.ACCENT)
	body.add_child(_shards)
	body.add_child(UIKit.muted("Everything here is salvage with a price tag. Stock rotates when you leave the Bastion."))
	_list = VBoxContainer.new()
	_list.add_theme_constant_override("separation", 8)
	body.add_child(_list)
	body.add_child(UIKit.button("Close  ·  Esc", close))


func refresh() -> void:
	if GameState.profile == null:
		return
	if _stock.is_empty():
		_roll_stock()
	_shards.text = "Ember Shards: %d" % GameState.profile.shards
	UIKit.clear(_list)
	_buy_buttons.clear()
	for index in range(_stock.size()):
		var item := _stock[index]
		var row := PanelContainer.new()
		row.add_theme_stylebox_override("panel", UIKit.panel_style(UIKit.BG_SOFT, item.rarity_color(), 1, 8, 10))
		_list.add_child(row)
		var line := HBoxContainer.new()
		line.add_theme_constant_override("separation", 12)
		row.add_child(line)
		var info := VBoxContainer.new()
		info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		line.add_child(info)
		info.add_child(UIKit.label("%s  P%d  %s" % [item.display_name(), item.power, item.rarity_name()], 16, item.rarity_color()))
		info.add_child(UIKit.muted(item.describe()))
		var price := _prices[index]
		var buy := UIKit.button("Buy · %d" % price)
		buy.disabled = GameState.profile.shards < price
		buy.pressed.connect(_buy.bind(index))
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


func _roll_stock() -> void:
	_stock.clear()
	_prices.clear()
	if GameState.profile == null:
		return
	var power := clampi(roundi(GameState.profile.power_level()) + 1, 2, 60)
	for index in range(4):
		if index % 2 == 0:
			_stock.append(GearDB.random_weapon(GameState.profile.class_id, "primary" if index == 0 else "secondary", power))
		else:
			_stock.append(GearDB.random_armor(GameState.profile.class_id, power))
		_prices.append(60 + power * 4 + index * 15)


func _buy(index: int) -> void:
	if index < 0 or index >= _stock.size():
		return
	var price := _prices[index]
	if not GameState.spend_shards(price):
		EventBus.notify.emit("Not enough shards")
		return
	GameState.profile.inventory.add(_stock[index])
	EventBus.notify.emit("Purchased %s" % _stock[index].display_name())
	_focus_index = index
	_stock.remove_at(index)
	_prices.remove_at(index)
	SaveSystem.save_game()
	refresh()
