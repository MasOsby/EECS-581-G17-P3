extends Control
class_name inventory_slot

@export var inventory_item : PackedScene = preload("res://UI/HUD/Inventory/item.tscn")

@export var item: Item

enum InventorySlotAction {
	SELECT
}

signal slot_input(which: inventory_slot, action: InventorySlotAction)
signal slot_hovered(which: inventory_slot, is_hovering: bool)

func _ready():
	add_to_group("inventory_slots")
	mouse_filter = Control.MOUSE_FILTER_STOP   # make sure the slot receives clicks
	mouse_entered.connect(func(): slot_hovered.emit(self, true))
	mouse_exited.connect(func(): slot_hovered.emit(self, false))
	
func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed:
		print("slot clicked: ", event.button_index, " item = ", item)   # TEMP
		if event.button_index == MOUSE_BUTTON_LEFT:
			slot_input.emit(self, InventorySlotAction.SELECT)
	
#Removes item from slot and returns it
func select_item() -> Item:
	var inventory = self.get_parent().get_parent()
	var tmp_item := self.item
	
	if tmp_item:
		tmp_item.reparent(inventory)
		self.item = null
		tmp_item.z_index = 128
		
	return tmp_item
	

# If swap, then returb swapped item, else return null and add new item
func deselect_item(new_item: Item) -> Item:
	var inventory = self.get_parent().get_parent() # Inventory
	if self.is_empty():
		new_item.reparent(self)
		self.item = new_item
		self.item.z_index = 64
		return null
	else:
		if self.has_same_item(new_item): # if both items are same
			print("Has same item")
			self.item.amount += new_item.amount
			new_item.free()
			return null
		else: # if different type, swap
			new_item.reparent(self) # Make new thing our child
			self.item.reparent(inventory) # make old thing inventory child
			var tmp_item = self.item
			self.item = new_item
			new_item.z_index = 64 # Reset its z index
			tmp_item.z_index = 128 # Update swapped item's z index
			return tmp_item
			
# Is slot empty (has no item)
func is_empty():
	return self.item == null

# Removes item from slot
func remove_item():
	if item == null:
		return
	self.remove_child(item)
	item.queue_free()
	item = null
	update_slot()

# Has same kind of item? (same name)
func has_same_item(_item: Item):
	return _item.item_name == self.item.item_name

func update_slot():
	if item:
		if item.amount <= 0:
			remove_item()
			return
		if not self.get_children().has(item):
			add_child(item)
			
		#Update Stack count
		if has_node("ItemStack"):
			var count_label := get_node("ItemStack") as Label
			count_label.text = str(item.amount) if item.amount > 1 else ""
			count_label.visible = item.amount > 1
	else:
		if has_node("AmountLabel"):
			var count_label := get_node("ItemStack") as Label
			count_label.text = ""
			count_label.visible = false
				
			
