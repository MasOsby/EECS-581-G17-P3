extends Control
class_name SellItem

#Cosmetic
@export var item : TextureRect
@onready var highlight : ColorRect = $Background/ColorRect
@onready var price_label : Label = $Background/Price

#For shop when item is hovered over to get description
signal item_hovered(data: ItemData, is_hovering: bool)
var item_data: ItemData

#Notify when the item is purchased
signal purchased(item_data: Item, amount: int)

#Item properties
@export var item_name: String = "Potion"
@export var price: int = 10
@export var quantity: int = 1
@export var description: String = ""
@export var type : ItemData.PotionType
@export var health_gain : int
@export var energy_gain : int
@export var block_gain : int

@export var item_scene: PackedScene

var hovering : bool = false

func _ready() -> void:
	_set_highlight(false)
	if item:
		item.mouse_entered.connect(_on_item_mouse_entered)
		item.mouse_exited.connect(_on_item_mouse_exited)

#Create new sell item
func setup(data: ItemData) -> void:
	if not data:
		return
	item_data = data
	item_name = data.item_name
	description = data.description
	price = data.price
	quantity = data.quantity
	type = data.type
	#item_scene = data.item_scene
	if item and data.icon:
		item.texture = data.icon
		
	#Update price label
	price_label.text = str(price)
	

func _on_item_mouse_entered() -> void:
	hovering = true
	_set_highlight(true)
	item_hovered.emit(item_data, true)

func _on_item_mouse_exited() -> void:
	hovering = false
	_set_highlight(false)
	item_hovered.emit(item_data, false)

#Highlight item when selected
func _set_highlight(active: bool) -> void:
	if highlight:
		if active:
			highlight.color = Color.from_rgba8(197, 221, 253, 255)
		else:
			highlight.color = Color.from_rgba8(255, 255, 255, 0)

#Attempt to buy item
func _try_buy() -> void:
	if GameState.player_gold < price:
		return

	GameState.player_gold -= price

	var icon_tex: Texture2D = item.texture if item else null
	var bought_item: Item = null
	if item_scene:
		bought_item = item_scene.instantiate() as Item
		if bought_item:
			bought_item.set_data(item_name, icon_tex, quantity, type, health_gain, block_gain, energy_gain)
	purchased.emit(bought_item)
	queue_free()

#Handle when item in shop is clicked
func _input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed and hovering:
			_try_buy()
			
		
		
