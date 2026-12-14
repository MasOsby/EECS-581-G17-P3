extends Control
class_name Item

@export var item_name: String = ""
@export var icon: Texture2D
@export var slot_size: Vector2 = Vector2(28, 28)
@export var sprite_offset: Vector2 = Vector2.ZERO

@export var sprite: Sprite2D
@export var quantity: int = 0
@export var label: Label
@export var type : ItemData.PotionType
@export var health_gain : int
@export var energy_gain : int
@export var block_gain : int


func set_data(_name: String, _icon: Texture2D, _quantity: int, _type : ItemData.PotionType, _health_gain: int, _block_gain: int, _energy_gain: int) -> void:
	item_name = _name
	icon = _icon
	quantity = _quantity
	type = _type
	
	health_gain = _health_gain
	block_gain = _block_gain
	energy_gain = _energy_gain

func _ready() -> void:
	pass
