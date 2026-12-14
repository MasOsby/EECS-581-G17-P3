extends Button
class_name inventory_slot
## One inventory slot: shows the potion in GameState.player_inventory[index].
## Clicking it asks the Inventory to open its Use / Discard menu.

var inventory: Inventory
var index: int = -1

@onready var item_icon: TextureRect = $ItemIcon
@onready var item_stack: Label = $ItemStack   # unused: potions don't stack

func _ready() -> void:
	pressed.connect(_on_pressed)

## Shows a potion, or empties the slot when `item` is null.
func show_item(item: ItemData) -> void:
	if item == null:
		item_icon.visible = false
		tooltip_text = ""
		return
	item_icon.texture = item.icon
	item_icon.visible = true
	item_icon.move_to_front()
	tooltip_text = "%s\n%s" % [item.item_name, item.description]

func _on_pressed() -> void:
	if inventory:
		inventory.slot_pressed(self)
