extends Control
class_name Shop

@export var sell_item : PackedScene
@export var item_container : HFlowContainer

#Player Gold
@onready var gold : Label = $gold_icon/player_gold

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	#Create 5 items able to be purchased
	for  i in range(10):
		var sell_item_instance = sell_item.instantiate()
		item_container.add_child(sell_item_instance)

# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta: float) -> void:
	pass
