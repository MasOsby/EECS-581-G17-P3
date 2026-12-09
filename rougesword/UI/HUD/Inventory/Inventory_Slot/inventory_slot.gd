extends Button
class_name inventory_slot

#@export var inventory_item : PackedScene = preload("res://UI/HUD/Inventory/Item/item.tscn")

var inventory : Inventory

var item: Item
var inventory_item: PackedScene = preload("res://UI/HUD/Inventory/Item/item.tscn")

var quantity: int

@onready var item_icon : TextureRect = $ItemIcon
@onready var item_stack : Label = $ItemStack

func _ready() -> void:
	pressed.connect(_on_pressed)

func set_item(new_item : Item):
	item = new_item
	quantity = 1
	
	#Empty the slot
	if item == null:
		item_icon.visible = false
		
	#Otherwise put new item into slot
	else:
		item_icon.texture = item.icon
		item_icon.visible = true
		item_icon.move_to_front()
		print("tex: ", item_icon.texture, " | icon node: ", item_icon.get_path(), " | size: ", item_icon.size)
		
	update_item_stack()
	
func add_item():
	quantity += 1
	update_item_stack()

func remove_item():
	quantity -= 1
	update_item_stack()
	
	#Remove item from inventory if quantity == 0
	if quantity == 0:
		set_item(null)

func update_item_stack():
	#Only display item count if more than one in inventory
	if quantity <= 1:
		item_stack.text = ""
	else:
		item_stack.text = str(quantity)
		 
#Mouse Handling Function
func _on_pressed():
		print("Slot pressed")

		#Do nothing if there is no item in slot
		if item == null:
			return
	
		#If there is an item in the slot, use it when clicked
		_use_item(item)
		

func _use_item(item: Item) -> void:
	pass
	match item.type:
		ItemData.PotionType.HEALTH:
			print("Gain health")
		ItemData.PotionType.ENERGY:
			print("Gain energy")
			GameState.add_energy(item.energy_gain)
		ItemData.PotionType.BLOCK:
			print("Gain block")
			
