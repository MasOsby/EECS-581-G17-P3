class_name Inventory
extends Container
## The consumable slots. This is only a *view* of GameState.player_inventory, so
## the HUD and the shop can each have their own copy and always agree.
##
## Left-clicking an item opens a small Use / Discard menu. What "Use" does depends
## on where the inventory is shown, so the screen that owns it decides:
##   use_filter        Callable(item: ItemData) -> bool: can this item be used right now?
##   use_requested     emitted with the slot index when the player picks Use
##   discard_allowed   whether Discard is offered (combat and shop only)
## An inventory with no filter and discard_allowed == false is read-only.

signal use_requested(slot: int)

var slots: Array[inventory_slot] = []
var use_filter: Callable
var discard_allowed: bool = false

var _menu: PanelContainer
var _use_button: Button
var _discard_button: Button
var _menu_slot: int = -1

func _ready() -> void:
	var index := 0
	for child in get_node("VBoxContainer").get_children():
		var slot := child as inventory_slot
		if slot == null or index >= GameState.INVENTORY_SIZE:
			continue
		slot.inventory = self
		slot.index = index
		slots.append(slot)
		index += 1
	_build_menu()
	GameState.inventory_changed.connect(refresh)
	refresh()

func refresh() -> void:
	for slot in slots:
		slot.show_item(GameState.player_inventory[slot.index])
	if _menu_slot != -1 and GameState.player_inventory[_menu_slot] == null:
		close_menu()

func can_use(item: ItemData) -> bool:
	return item != null and use_filter.is_valid() and bool(use_filter.call(item))

# Menu

func _build_menu() -> void:
	_menu = PanelContainer.new()
	_menu.top_level = true   # positioned in screen space, drawn above everything
	_menu.z_index = 100
	_menu.visible = false
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 2)
	_menu.add_child(column)
	_use_button = Button.new()
	_use_button.text = "Use"
	_use_button.focus_mode = Control.FOCUS_NONE
	_use_button.custom_minimum_size = Vector2(64, 0)
	_use_button.pressed.connect(_on_use_pressed)
	column.add_child(_use_button)
	_discard_button = Button.new()
	_discard_button.text = "Discard"
	_discard_button.focus_mode = Control.FOCUS_NONE
	_discard_button.custom_minimum_size = Vector2(64, 0)
	_discard_button.pressed.connect(_on_discard_pressed)
	column.add_child(_discard_button)
	add_child(_menu)

## Called by a slot when it is clicked.
func slot_pressed(slot: inventory_slot) -> void:
	var item := GameState.player_inventory[slot.index]
	if item == null or (_menu.visible and _menu_slot == slot.index):
		close_menu()
		return
	var usable := can_use(item)
	if not usable and not discard_allowed:
		close_menu()
		return
	_menu_slot = slot.index
	_use_button.disabled = not usable
	_discard_button.disabled = not discard_allowed
	_menu.visible = true
	_menu.size = _menu.get_combined_minimum_size()
	# Right of the slot, or left of it if that would run off the 640x480 screen.
	var x := slot.global_position.x + slot.size.x + 4.0
	if x + _menu.size.x > 636.0:
		x = slot.global_position.x - _menu.size.x - 4.0
	_menu.global_position = Vector2(x, slot.global_position.y)

func close_menu() -> void:
	_menu_slot = -1
	if _menu:
		_menu.visible = false

func _on_use_pressed() -> void:
	var slot := _menu_slot
	close_menu()
	if slot != -1 and can_use(GameState.player_inventory[slot]):
		use_requested.emit(slot)

func _on_discard_pressed() -> void:
	var slot := _menu_slot
	close_menu()
	if slot != -1 and discard_allowed:
		GameState.remove_item_at(slot)

## Clicking anywhere that isn't the menu or a slot closes the menu.
func _input(event: InputEvent) -> void:
	if not _menu.visible:
		return
	if event is InputEventMouseButton and event.pressed:
		var mouse := get_global_mouse_position()
		if _menu.get_global_rect().has_point(mouse):
			return
		for slot in slots:
			if slot.get_global_rect().has_point(mouse):
				return
		close_menu()
