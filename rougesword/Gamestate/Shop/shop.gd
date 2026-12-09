extends Control
class_name Shop

var player = Player

@onready var inventory: Inventory = $InventoryWindow

@export var sell_item: PackedScene
@export var item_container: HFlowContainer
@export var stock: Array[ItemData] = []
@export var exit_button: BaseButton

# Player Gold
@onready var gold: Label = $gold_icon/player_gold

#Panel with Description Label
@onready var description_panel: PanelContainer = $DescriptionPanel
#Description Label
@onready var description_label: Label = $DescriptionPanel/Label
#Or idle prompt
var idle_prompt: String = "Hover over an item to see its effect."

func _ready() -> void:
	#Instatiate Shop
	_stock_shop()
	
	print("inventory in tree: ", inventory.is_inside_tree())
		
	#Connect signals for gold change
	if not GameState.gold_changed.is_connected(_on_gold_changed):
		GameState.gold_changed.connect(_on_gold_changed)
	
	#Connect exit button signal
	if exit_button and not exit_button.pressed.is_connected(_on_exit_button_pressed):
		exit_button.pressed.connect(_on_exit_button_pressed)
	
	#Update global player gold when an item is bought
	_on_gold_changed(GameState.player_gold)

func _stock_shop() -> void:
	for child in item_container.get_children():
		child.queue_free()

	for entry in stock:
		if not entry or not sell_item:
			continue
		var sell_item_instance := sell_item.instantiate() as SellItem
		item_container.add_child(sell_item_instance)
		sell_item_instance.setup(entry)
		sell_item_instance.item_hovered.connect(_on_sell_item_hovered)
		sell_item_instance.purchased.connect(_on_sell_item_purchased)
	

#Purchase item and place into player inventory
func _on_sell_item_purchased(bought_item: Item) -> void:
	if inventory:
		print(bought_item.item_name)
		inventory.add_item(bought_item)
	elif bought_item:
		bought_item.queue_free()

# Update Player gold in the Shop UI
func _on_gold_changed(new_gold: int) -> void:
	if gold:
		gold.text = str(new_gold)

#Text shown in menu when an item is not hovered
func _show_idle_prompt() -> void:
	if not description_label:
		return
	description_label.text = idle_prompt
	if description_panel:
		description_panel.visible = true
		
		
#Display description or idle text
func _on_sell_item_hovered(data: ItemData, is_hovering: bool) -> void:
	if not description_label:
		return

	if not is_hovering or not data:
		_show_idle_prompt()
		return

	description_label.text = "%s (%dG)\n%s" % [data.item_name, data.price, data.description]
	if description_panel:
		description_panel.visible = true

#Handling when exit button is pressed
func _on_exit_button_pressed() -> void:
	_exit_shop()
	
#
func _exit_shop() -> void:
	#_save_inventory()

	if GameState.has_method("change_state"):
		GameState.change_state(GameState.State.MAP)
	else:
		GameState.state = GameState.State.MAP

	queue_free()



		
