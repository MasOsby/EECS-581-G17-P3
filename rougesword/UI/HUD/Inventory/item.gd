extends Control
class_name Item

@export var item_name: String = ""
@export var icon: Texture2D
@export var slot_size: Vector2 = Vector2(28, 28)
@export var sprite_offset: Vector2 = Vector2.ZERO

@export var sprite: Sprite2D
@export var amount: int = 0
@export var label: Label

func set_data(_name: String, _icon: Texture2D, _amount: int) -> void:
	item_name = _name
	name = _name
	icon = _icon
	amount = _amount
	_update_visuals()

func _ready() -> void:
	_resolve_node_refs()
	custom_minimum_size = slot_size
	if not (get_parent() is Container):
		size = slot_size
	_update_visuals()

func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED:
		_update_visuals()

func _process(_delta: float) -> void:
	_update_visuals()

func _resolve_node_refs() -> void:
	if not sprite:
		sprite = get_node_or_null("Sprite2D") as Sprite2D

	if not label:
		label = get_node_or_null("TextureRect2/TextureRect/Amount") as Label
		if not label:
			label = find_child("Amount", true, false) as Label

func _update_visuals() -> void:
	custom_minimum_size = slot_size
	if not (get_parent() is Container) and size != slot_size:
		size = slot_size

	if sprite:
		sprite.centered = true
		sprite.position = (size if size.x > 0.0 and size.y > 0.0 else slot_size) * 0.5 + sprite_offset

		if icon and sprite.texture != icon:
			sprite.texture = icon

		if sprite.texture:
			set_sprite_size_to(sprite, slot_size)

	if label:
		label.text = str(amount) if amount > 1 else ""
		label.visible = amount > 1

func set_sprite_size_to(target_sprite: Sprite2D, target_size: Vector2) -> void:
	if not target_sprite or not target_sprite.texture:
		return

	var texture_size := target_sprite.texture.get_size()
	if texture_size.x > 0.0 and texture_size.y > 0.0:
		var scale_factor := Vector2(target_size.x / texture_size.x, target_size.y / texture_size.y)
		target_sprite.scale = scale_factor
