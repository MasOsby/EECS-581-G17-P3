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
	#Connect signal slot input and hovered for each inventory slot
	pass


# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta):
	tooltip.global_position = get_global_mouse_position() + Vector2.ONE * 8
	if selected_item:
		tooltip.visible = false
		selected_item.global_position = get_global_mouse_position()	


#Add item to inventory
func add_item(item: Item, amount: int) -> void:
	var _item: Item = item.instantiate() # Duplicate
	_item.set_data(
		item.item_name, item.icon, amount
	)
	item.queue_free() # Consume the item by inventory (by the end of frame)
	for slot in slots:
		if slot.item and slot.item.item_name == _item.item_name: # if item and is of same type
			slot.item.amount += _item.amount
			return
	for slot in slots:
		slot.item = _item
		slot.update_slot()
		return

#Remove item from inventory
func remove_all(_name: String) -> void:
	for slot in slots:
		if slot.item and slot.item.item_name == _name:
			slot.remove_item()

#Clear inventory
func clear_inventory() -> void:
	for slot in slots:
		slot.remove_item()
