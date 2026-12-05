extends Control
class_name Shop

@export var sell_item: PackedScene
@export var item_container: HFlowContainer
@export var stock: Array[ShopItemData] = []

# Player Gold
@onready var gold: Label = $gold_icon/player_gold

#Panel with Description Label
@onready var description_panel: PanelContainer = $DescriptionPanel
#Description Label
@onready var description_label: Label = $DescriptionPanel/Label
#Or idle prompt
var idle_prompt: String = "Hover over an item to see its effect."

func _ready() -> void:
	_stock_shop()
	
	if not GameState.gold_changed.is_connected(_on_gold_changed):
		GameState.gold_changed.connect(_on_gold_changed)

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
		# connect sell_item_instance.purchased here if needed

func _exit_tree() -> void:
	if GameState.gold_changed.is_connected(_on_gold_changed):
		GameState.gold_changed.disconnect(_on_gold_changed)

# Update Player gold in the Shop UI
func _on_gold_changed(new_gold: int) -> void:
	if gold:
		gold.text = str(new_gold)

func _show_idle_prompt() -> void:
	if not description_label:
		return
	description_label.text = idle_prompt
	if description_panel:
		description_panel.visible = true
		
		
#Display description or idle text
func _on_sell_item_hovered(data: ShopItemData, is_hovering: bool) -> void:
	if not description_label:
		return

	if not is_hovering or not data:
		_show_idle_prompt()
		return

	description_label.text = "%s (%dG)\n%s" % [data.item_name, data.price, data.description]
	if description_panel:
		description_panel.visible = true
