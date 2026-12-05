extends Control
class_name Item

@export var item_name: String = ""
@export var icon: Texture2D
@export var slot_size: Vector2 = Vector2(28, 28)

@export var icon_rect: TextureRect
@export var amount: int = 0
@export var label: Label

func set_data(_name: String, _icon: Texture2D, _amount: int) -> void:
	item_name = _name
	name = _name
	icon = _icon
	amount = _amount
	_update_visuals()

func _ready() -> void:
	custom_minimum_size = slot_size
	size = slot_size
	_setup_layout()
	_update_visuals()

func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED:
		_update_visuals()

func _process(_delta: float) -> void:
	_update_visuals()

func _setup_layout() -> void:
	if icon_rect:
		icon_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		icon_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED

	if label:
		label.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
		label.grow_horizontal = Control.GROW_DIRECTION_BEGIN
		label.grow_vertical = Control.GROW_DIRECTION_BEGIN
		label.offset_right = -2.0
		label.offset_bottom = -2.0

func _update_visuals() -> void:
	custom_minimum_size = slot_size
	if size != slot_size and not get_parent() is Container:
		size = slot_size

	if icon_rect and icon:
		icon_rect.texture = icon

	if label:
		label.text = str(amount) if amount > 1 else ""
		label.visible = amount > 1
