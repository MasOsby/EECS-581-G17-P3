extends Control
class_name Inventory

var item = preload("res://UI/HUD/Inventory/item.tscn")

@export var inventory_slot_scene: PackedScene
var slots: Array[inventory_slot]

@export var tooltip: ColorRect

static var selected_item: Item = null


func _on_slot_input(which: inventory_slot, action: inventory_slot.InventorySlotAction):
	print(action)
	# Select/deselect items
	if not selected_item:
		# Spliting only occurs if not item selected already
		if action == inventory_slot.InventorySlotAction.SELECT:
			selected_item = which.select_item()
		
	else:
		selected_item = which.deselect_item(selected_item)
		


func _on_slot_hovered(which: inventory_slot, is_hovering: bool):
	if which.item:
		tooltip.set_text(which.item.item_name)
		tooltip.visible = is_hovering
		
# Called when the node enters the scene tree for the first time.
func _ready():
	slots.clear()
	for child in get_children():
		if child is inventory_slot:
			var slot := child as inventory_slot
			slots.append(slot)
			if not slot.slot_input.is_connected(_on_slot_input):
				slot.slot_input.connect(_on_slot_input)
			if not slot.slot_hovered.is_connected(_on_slot_hovered):
				slot.slot_hovered.connect(_on_slot_hovered)


# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta):
	tooltip.global_position = get_global_mouse_position() + Vector2.ONE * 8
	if selected_item:
		tooltip.visible = false
		selected_item.global_position = get_global_mouse_position()	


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
