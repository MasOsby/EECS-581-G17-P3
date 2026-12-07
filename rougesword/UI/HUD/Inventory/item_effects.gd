class_name ItemEffects

# Returns true if the item was actually used (so it should be consumed).
static func use(item_name: String, user) -> bool:
	match item_name:
		if 
	return false   # unknown item: do nothing


static func _heal(user, amount: int) -> bool:
	# `user` is the player node in combat, or null outside combat
	var max_hp: int = user.max_health if user else GameState.player_max_health
	var hp: int = user.health if user else GameState.player_health

	if hp >= max_hp:
		return false   # already full, don't waste the potion

	var new_hp: int = min(hp + amount, max_hp)
	if user:
		user.health = new_hp
	GameState.player_health = new_hp
	return true
