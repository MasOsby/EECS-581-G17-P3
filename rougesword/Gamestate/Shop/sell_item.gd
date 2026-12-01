extends Control
class_name SellItem

@export var item : TextureRect
@onready var highlight : ColorRect = $Background/ColorRect

var hovering : bool = false

func _ready() -> void:
	_set_highlight(false)
	if item:
		item.mouse_entered.connect(_on_item_mouse_entered)
		item.mouse_exited.connect(_on_item_mouse_exited)

func _on_item_mouse_entered() -> void:
	hovering = true
	_set_highlight(true)

func _on_item_mouse_exited() -> void:
	hovering = false
	_set_highlight(false)

#Highlight item when selected
func _set_highlight(active: bool) -> void:
	if highlight:
		if active:
			highlight.color = Color.from_rgba8(197, 221, 253, 255)
		else:
			highlight.color = Color.from_rgba8(255, 255, 255, 0)

#Handle when item in shop is clicked
func _input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed and hovering:
			# TODO: Check if player has enough money
			# TODO: Buy Item
			# TODO: Add item into player inventory
			queue_free()
			
		
		
