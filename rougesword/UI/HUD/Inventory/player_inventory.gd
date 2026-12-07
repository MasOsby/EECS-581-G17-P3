extends Control
class_name Inventory

var item = preload("res://UI/HUD/Inventory/item.tscn")

@export var inventory_slot_scene: PackedScene
var slots: Array[inventory_slot]

@export var tooltip: ColorRect
@onready var tooltip_label: Label = tooltip.get_node("Label")

static var selected_item: Item = null

signal item_used(item_name: String)

var user = null   # the combat scene sets this; leave null elsewhere

var action_menu: PanelContainer
var menu_title: Label
var menu_slot: inventory_slot = null

# Called when the node enters the scene tree for the first time.
func _ready():
	print("Player Inventory Ready")
	_build_action_menu()
	
	slots.clear()
	for child in get_children():
		if child is inventory_slot:
			var slot := child as inventory_slot
			slots.append(slot)
			if not slot.slot_input.is_connected(_on_slot_input):
				slot.slot_input.connect(_on_slot_input)
			if not slot.slot_hovered.is_connected(_on_slot_hovered):
				slot.slot_hovered.connect(_on_slot_hovered)
	import_data(GameState.player_inventory)

		
#Add item to inventory
func add_item(bought_item: Item, amount: int) -> void:
	if not bought_item:
		return

	var stack_amount := amount if amount > 0 else bought_item.amount

	# 1. Stack onto an existing matching item slot
	for slot in slots:
		if slot.item and slot.item.item_name == bought_item.item_name:
			slot.item.amount += stack_amount
			slot.update_slot()
			bought_item.queue_free()
			return

	# 2. Otherwise place into the first empty slot
	bought_item.amount = stack_amount
	for slot in slots:
		if not slot.item:
			slot.item = bought_item
			slot.update_slot()
			return

	# Inventory is full: clean up the unplaced item node
	bought_item.queue_free()

#Remove item from inventory
func remove_all(_name: String) -> void:
	for slot in slots:
		if slot.item and slot.item.item_name == _name:
			slot.remove_item()

#Clear inventory
func clear_inventory() -> void:
	for slot in slots:
		slot.remove_item()
		
# Snapshot slots into plain data that survives scene changes
func export_data() -> Array[Dictionary]:
	var data: Array[Dictionary] = []
	for i in slots.size():
		var slot_item: Item = slots[i].item
		if slot_item:
			data.append({
				"slot": i,
				"name": slot_item.item_name,
				"amount": slot_item.amount,
				"icon": slot_item.icon.resource_path if slot_item.icon else "",
			})
	return data


func import_data(data: Array[Dictionary]) -> void:
	clear_inventory()
	for entry in data:
		var idx: int = entry["slot"]
		if idx < 0 or idx >= slots.size():
			continue

		var new_item := item.instantiate() as Item   # the preloaded item.tscn at the top of inventory.gd
		var tex: Texture2D = null
		if entry["icon"] != "":
			tex = load(entry["icon"]) as Texture2D

		new_item.set_data(entry["name"], tex, entry["amount"])
		slots[idx].item = new_item
		slots[idx].update_slot()
		
# --- Action menu -------------------------------------------------------

func _build_action_menu() -> void:
	action_menu = PanelContainer.new()
	action_menu.top_level = true
	action_menu.visible = false
	action_menu.z_index = 200
	action_menu.mouse_filter = Control.MOUSE_FILTER_STOP

	var box := VBoxContainer.new()
	action_menu.add_child(box)

	menu_title = Label.new()
	menu_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(menu_title)

	var use_btn := Button.new()
	use_btn.text = "Use"
	use_btn.pressed.connect(_on_use_pressed)
	box.add_child(use_btn)

	var discard_btn := Button.new()
	discard_btn.text = "Discard"
	discard_btn.pressed.connect(_on_discard_pressed)
	box.add_child(discard_btn)

	var cancel_btn := Button.new()
	cancel_btn.text = "Cancel"
	cancel_btn.pressed.connect(close_action_menu)
	box.add_child(cancel_btn)

	add_child(action_menu)


func open_action_menu(slot: inventory_slot) -> void:
	menu_slot = slot
	menu_title.text = slot.item.item_name
	tooltip.visible = false

	action_menu.visible = true
	action_menu.reset_size()

	# Place it beside the slot, kept on screen
	var pos := slot.global_position + Vector2(slot.size.x + 4, 0)
	var limit := get_viewport_rect().size - action_menu.size
	pos.x = clamp(pos.x, 0, max(limit.x, 0))
	pos.y = clamp(pos.y, 0, max(limit.y, 0))
	action_menu.global_position = pos


func close_action_menu() -> void:
	action_menu.visible = false
	menu_slot = null


# Clicking anywhere outside the menu closes it (and doesn't click through)
func _input(event: InputEvent) -> void:
	if not action_menu.visible:
		return
	if event is InputEventMouseButton and event.pressed:
		print("click at ", event.global_position, " hovered: ", get_viewport().gui_get_hovered_control())
		if not action_menu.get_global_rect().has_point(event.global_position):
			close_action_menu()
			get_viewport().set_input_as_handled()


func _on_use_pressed() -> void:
	if menu_slot and menu_slot.item:
		use_item(menu_slot)
	close_action_menu()


func _on_discard_pressed() -> void:
	if menu_slot and menu_slot.item:
		menu_slot.remove_item()   # discards the whole stack
		GameState.player_inventory = export_data()
	close_action_menu()


# --- Slot events -------------------------------------------------------

func _on_slot_input(which: inventory_slot, action: inventory_slot.InventorySlotAction):
	if action == inventory_slot.InventorySlotAction.SELECT and which.item:
		open_action_menu(which)

func _on_slot_hovered(which: inventory_slot, is_hovering: bool):
	if which.item and not action_menu.visible:
		tooltip.set_text(which.item.item_name)
		tooltip.visible = is_hovering
	elif not is_hovering:
		tooltip.visible = false


func _process(_delta):
	tooltip.global_position = get_global_mouse_position() + Vector2.ONE * 8


# --- Using items -------------------------------------------------------

func use_item(slot: inventory_slot) -> void:
	if not slot.item:
		return

	var used_name := slot.item.item_name
	if not ItemEffects.use(used_name, user):
		return   # e.g. potion at full HP: nothing consumed

	slot.item.amount -= 1
	slot.update_slot()   # removes the item automatically at 0
	GameState.player_inventory = export_data()
	item_used.emit(used_name)
