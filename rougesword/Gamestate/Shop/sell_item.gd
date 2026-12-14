extends Control
class_name SellItem
## One tile of shop stock: a potion (ItemData) or a relic (RelicData). It only
## displays itself and reports hovers / clicks; Shop decides what a purchase does.

signal hovered(entry: SellItem, is_hovering: bool)
signal clicked(entry: SellItem)

const AFFORDABLE_COLOR := Color(0.378, 0.2, 0.035)
const UNAFFORDABLE_COLOR := Color(0.75, 0.1, 0.1)
const HOVER_COLOR := Color(0.773, 0.867, 0.992, 1.0)
const PENDING_COLOR := Color(1.0, 0.78, 0.3, 1.0)

#Cosmetic
@export var item: TextureRect
@onready var highlight: ColorRect = $Background/ColorRect
@onready var price_label: Label = $Background/Price
@onready var gold_icon: TextureRect = $Background/Price/GoldIcon

## Exactly one of these is set.
var item_data: ItemData
var relic_data: RelicData

var display_name: String = ""
var description: String = ""
var price: int = 0
var sold: bool = false
var hovering: bool = false
var pending: bool = false   # waiting on a free inventory slot (see Shop)

func _ready() -> void:
	_update_highlight()
	if item:
		item.mouse_filter = Control.MOUSE_FILTER_STOP
		item.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		item.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		item.mouse_entered.connect(_on_item_mouse_entered)
		item.mouse_exited.connect(_on_item_mouse_exited)
		item.gui_input.connect(_on_item_gui_input)

func setup_item(data: ItemData) -> void:
	item_data = data
	_setup(data.item_name, data.description, data.price, data.icon)

func setup_relic(data: RelicData) -> void:
	relic_data = data
	_setup(data.display_name, data.description, data.price, data.icon)

func _setup(new_name: String, new_description: String, new_price: int, icon: Texture2D) -> void:
	display_name = new_name
	description = new_description
	price = new_price
	if item and icon:
		item.texture = icon
	price_label.text = str(price)
	refresh_affordable()

## Greys the tile out once bought.
func mark_sold() -> void:
	sold = true
	pending = false
	hovering = false
	if item:
		item.modulate = Color(0.45, 0.45, 0.45, 0.6)
	price_label.text = "SOLD"
	gold_icon.visible = false
	_update_highlight()
	refresh_affordable()

## Red price when the player can't pay for it.
func refresh_affordable() -> void:
	var color := AFFORDABLE_COLOR
	if not sold and GameState.player_gold < price:
		color = UNAFFORDABLE_COLOR
	price_label.add_theme_color_override("font_color", color)

func set_pending(value: bool) -> void:
	pending = value
	_update_highlight()

func _update_highlight() -> void:
	if not highlight:
		return
	if sold:
		highlight.color = Color(1, 1, 1, 0)
	elif pending:
		highlight.color = PENDING_COLOR
	elif hovering:
		highlight.color = HOVER_COLOR
	else:
		highlight.color = Color(1, 1, 1, 0)

func _on_item_mouse_entered() -> void:
	if sold:
		return
	hovering = true
	_update_highlight()
	hovered.emit(self, true)

func _on_item_mouse_exited() -> void:
	if not hovering:
		return
	hovering = false
	_update_highlight()
	hovered.emit(self, false)

func _on_item_gui_input(event: InputEvent) -> void:
	if sold:
		return
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		clicked.emit(self)
