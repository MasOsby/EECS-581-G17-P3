extends Control
## Rest node: heal a fixed percentage of max health, or take fixed XP instead.

const HEAL_PERCENT := 0.6   # 60% of max health

var _info: Label

func _ready() -> void:
	var bg := ColorRect.new()
	bg.color = Color(0.08, 0.07, 0.11)
	bg.size = Vector2(640, 480)
	add_child(bg)

	var box := VBoxContainer.new()
	box.position = Vector2(170, 130)
	box.custom_minimum_size = Vector2(300, 0)
	box.add_theme_constant_override("separation", 12)
	add_child(box)

	var title := Label.new()
	title.text = "Rest"
	title.add_theme_font_size_override("font_size", 40)
	box.add_child(title)

	_info = Label.new()
	box.add_child(_info)
	_refresh_info()

	var heal_amount := ceili(GameState.player_max_health * HEAL_PERCENT)
	var heal_button := Button.new()
	heal_button.text = "Heal %d HP (%d%%)" % [heal_amount, int(HEAL_PERCENT * 100)]
	heal_button.custom_minimum_size = Vector2(300, 40)
	heal_button.pressed.connect(_on_heal_pressed.bind(heal_amount))
	box.add_child(heal_button)

	var xp_button := Button.new()
	xp_button.text = "Gain a level instead (xp to level-up)"
	xp_button.custom_minimum_size = Vector2(300, 40)
	xp_button.pressed.connect(_on_xp_pressed)
	box.add_child(xp_button)

	CompendiumButton.attach(self, Vector2(606, 446))



func _refresh_info() -> void:
	_info.text = "HP %d / %d     XP %d / %d" % [
		GameState.player_health, GameState.player_max_health,
		GameState.player_xp, GameState.player_max_xp]

func _on_heal_pressed(amount: int) -> void:
	GameState.player_health = mini(GameState.player_health + amount, GameState.player_max_health)
	_leave()

func _on_xp_pressed() -> void:
	var player := Player.new()
	# Exactly enough XP to fill the current bar and level up.
	player.gain_xp(player.max_xp - player.xp)
	GameState.player_xp = player.xp
	GameState.player_max_xp = player.max_xp
	GameState.player_level = player.level
	GameState.player_skillpts = player.skill_pts
	GameState.change_state(GameState.State.SKILLS)

func _leave() -> void:
	GameState.change_state(GameState.State.MAP)