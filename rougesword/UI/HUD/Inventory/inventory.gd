extends Node
class_name Inventory

#Setup inventory slots
var slots : Array[inventory_slot]

@onready var starter_items : Array[Item]

func _ready() -> void:
	#Assign blank slots to inventory
	for child in get_node("VBoxContainer").get_children():
		slots.append(child)
		child.set_item(null)
		child.inventory = self
		
	#DEBUG: Adding starter items
	for item in starter_items:
		add_item(item)
	

func _process(delta: float) -> void:
	pass

func add_item(item : Item):
	print("Slots: ", slots.size())
	
	#Select inventory slot
	var slot = get_slot_to_add(item)
	print("Chosen slot: ", slot)
	
	#Return if there are no slots available
	if slot == null:
		return
	
	#Set item if there is an empty slot
	if slot.item == null:
		slot.set_item(item)
	#If the item exists in the inventory, add it to an existing stack
	elif slot.item == item:
		slot.add_item()

func remove_item(item : Item):
	var slot = get_slot_to_remove(item)
	
	#If slot doesn't have an item
	if slot == null or slot.item == item:
		return
	
	slot.remove_item()

#Helper functions to interact with inventory slot
func get_slot_to_add(item : Item): 
	#Check slots for existing item stack
	for slot in slots:
		if slot.item == item:
			return slot
	
	#Or add item into an empty slot
	for slot in slots:
		if slot.item == null:
			return slot
	
	#Otherwise allow add_item() to exit
	return null

func get_slot_to_remove(item : Item):
	
	#Check if slot has items to remove
	for slot in slots:
		if slot.item == item:
			return slots
	
	#Otherwise allow remove_item() to exit
	return null

func get_number_of_items(item : Item) -> int:
	#Track item total
	var total = 0
	
	#if item found, increase by slot quantity total and return total
	for slot in slots:
		if slot.item == item:
			total += slot.quantity
			
	return total

	
