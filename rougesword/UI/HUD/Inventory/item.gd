extends Node
class_name Item

@export var item_name: String = ""
@export var icon: Texture2D

@export var sprite: Sprite2D

@export var amount: int = 0
@export var label: Label

func set_data(_name: String, _icon: Texture2D, _amount: int):
	self.item_name = name
	self.name = _name
	self.icon = _icon
	self.amount = _amount

func _process(delta):
	self.icon.texture = self.icon
	self.set_sprite_size_to(sprite, Vector2(42,42))
	self.label.text = str(self.amount)

func set_sprite_size_to(sprite: Sprite2D, size: Vector2):
		var texture_size = sprite.texture.get_size()
		var scale_factor = Vector2(size.x / texture_size.x, size.y / texture_size.y)
		sprite.scale = scale_factor
