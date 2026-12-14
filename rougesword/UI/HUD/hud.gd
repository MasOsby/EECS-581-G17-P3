extends CanvasLayer


@onready var gold: Label = $Gold
@onready var level: Label = $Level
@onready var skillpts: Label = $Skillpts
@onready var inventory: Inventory = $InventoryWindow

## Placeholder relic icon. Clicking it opens / closes
## the box that lists the relics owned this run.
var _relic_button: Button
var _relic_box: PanelContainer
var _relic_grid: GridContainer
var _relic_empty: Label
var _debug_buttons: Dictionary = {}   # relic_id -> Button (testing aid, see GameState.DEBUG_RELICS)

func _ready() -> void:
	_build_relic_ui()
	CompendiumButton.attach(self, Vector2(473, 6))   # just left of the relic button
	GameState.relics_changed.connect(_refresh_relics)
	_refresh_relics()

#Attach signals to player stats changing
func bind_player(player: Player) -> void:
	player.gold_changed.connect(_on_gold_changed)
	_on_gold_changed(player.gold)
	
	player.level_changed.connect(_on_level_changed)
	_on_level_changed(player.level)
	
	player.skill_pts_changed.connect(_on_skill_pts_changed)
	_on_skill_pts_changed(player.skill_pts)

func _on_gold_changed(new_gold: int) -> void:
	gold.text = str(new_gold)

func _on_level_changed(new_level: int) -> void:
	level.text = "lvl %d" % [new_level]
	
func _on_skill_pts_changed(new_skill_pts: int) -> void:
	skillpts.text = str(new_skill_pts)

# Relics

func _build_relic_ui() -> void:
	_relic_button = Button.new()
	_relic_button.name = "RelicButton"   # screens that re-park the HUD find it by name
	_relic_button.text = "R"
	_relic_button.tooltip_text = "Relics"
	_relic_button.toggle_mode = true
	_relic_button.focus_mode = Control.FOCUS_NONE
	_relic_button.custom_minimum_size = Vector2(26, 26)
	_relic_button.position = Vector2(503, 6)
	_relic_button.toggled.connect(_on_relic_button_toggled)
	add_child(_relic_button)

	# A child of the button, so it travels with it if a screen moves the button.
	_relic_box = PanelContainer.new()
	_relic_box.visible = false
	_relic_button.add_child(_relic_box)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 6)
	_relic_box.add_child(column)

	var title := Label.new()
	title.text = "Relics"
	title.add_theme_color_override("font_color", Color(1.0, 0.92, 0.45))
	column.add_child(title)

	_relic_empty = Label.new()
	_relic_empty.text = "No relics yet"
	_relic_empty.add_theme_color_override("font_color", Color(0.7, 0.7, 0.7))
	column.add_child(_relic_empty)

	_relic_grid = GridContainer.new()
	_relic_grid.columns = 5
	_relic_grid.add_theme_constant_override("h_separation", 4)
	_relic_grid.add_theme_constant_override("v_separation", 4)
	column.add_child(_relic_grid)

	if GameState.DEBUG_RELICS:
		column.add_child(HSeparator.new())
		var debug_title := Label.new()
		debug_title.text = "Debug: click to give / take"
		debug_title.add_theme_font_size_override("font_size", 12)
		debug_title.add_theme_color_override("font_color", Color(0.7, 0.7, 0.7))
		column.add_child(debug_title)
		for relic in RelicData.all():
			var button := Button.new()
			button.text = relic.display_name
			button.toggle_mode = true
			button.focus_mode = Control.FOCUS_NONE
			button.alignment = HORIZONTAL_ALIGNMENT_LEFT
			button.toggled.connect(_on_debug_relic_toggled.bind(relic))
			column.add_child(button)
			_debug_buttons[relic.relic_id] = button

func _on_relic_button_toggled(open: bool) -> void:
	_relic_box.visible = open
	if open:
		_place_relic_box()

func _on_debug_relic_toggled(on: bool, relic: RelicData) -> void:
	if on:
		GameState.add_relic(relic)
	else:
		GameState.remove_relic(relic)

func _refresh_relics() -> void:
	for child in _relic_grid.get_children():
		_relic_grid.remove_child(child)
		child.queue_free()
	for relic in GameState.player_relics:
		var slot := RelicSlot.new()
		slot.setup(relic)
		_relic_grid.add_child(slot)
	_relic_empty.visible = GameState.player_relics.is_empty()
	if GameState.DEBUG_RELICS:
		for relic in RelicData.all():
			(_debug_buttons[relic.relic_id] as Button).set_pressed_no_signal(GameState.has_relic(relic))
	if _relic_box.visible:
		_place_relic_box()

## Opens the box under the button, right-aligned with it; flips above the button
## or slides right if it would run off the 640x480 screen.
func _place_relic_box() -> void:
	await get_tree().process_frame   # let the box pick up its new contents' size
	var box_size := _relic_box.get_combined_minimum_size()
	_relic_box.size = box_size
	var x := _relic_button.size.x - box_size.x
	var y := _relic_button.size.y + 4.0
	var origin := _relic_button.global_position
	if origin.x + x < 4.0:
		x = 4.0 - origin.x
	if origin.y + y + box_size.y > 476.0:
		y = -box_size.y - 4.0
	_relic_box.position = Vector2(x, y)
