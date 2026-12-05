extends Resource
class_name ShopItemData

@export var item_name: String = "Potion"
@export var icon: Texture2D
@export var price: int = 10
@export var amount: int = 1
@export var item_scene: PackedScene

#Describe what type of item
enum PotionType {
	HEALTH,
	BLOCK,
	ENERGY,
	CUSTOM
}
#Set default potion type to health
@export var potion_type: PotionType = PotionType.HEALTH:
	set(value):
		potion_type = value
		_update_description_from_type()
		
# Positive effects for player
@export var health_gain: int = 0:
	set(value):
		health_gain = value
		if potion_type == PotionType.HEALTH:
			_update_description_from_type()

@export var block_gain: int = 0:
	set(value):
		block_gain = value
		if potion_type == PotionType.BLOCK:
			_update_description_from_type()

@export var energy_gain: int = 0:
	set(value):
		energy_gain = value
		if potion_type == PotionType.ENERGY:
			_update_description_from_type()

@export_multiline var description: String = "Restores health."

func _update_description_from_type() -> void:
	match potion_type:
		PotionType.HEALTH:
			description = "Restores %d health." % health_gain
		PotionType.BLOCK:
			description = "Grants %d block." % block_gain
		PotionType.ENERGY:
			description = "Restores %d energy." % energy_gain
		PotionType.CUSTOM:
			pass # Keeps whatever custom text you type in the Inspector
