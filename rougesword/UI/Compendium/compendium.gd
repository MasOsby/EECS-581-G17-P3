class_name Compendium
extends CanvasLayer
## In-game reference: how combat and the map work, what every status, enemy,
## skill, relic and potion does. Opened from the main menu and from the "?"
## button (CompendiumButton) on every screen of a run.
## Overlay on top of the current screen, so the fight / shop / map underneath 
## keeps its state. While it is open the game is paused (CombatScene's timers respect that)
## and Esc or the X closes it. Enemies, skills, relics, potions and statuses are 
## read from the same data the game uses, so the numbers here follow any rebalancing.

const NODE_NAME := "CompendiumOverlay"
const SCREEN := Vector2(640, 480)
const PANEL_RECT := Rect2(24, 16, 592, 448)
const WIDE_TEXT_WIDTH := 520.0    # wrap width of full-width text
const ENTRY_TEXT_WIDTH := 460.0   # wrap width of text sitting beside an icon
const ICON_SIZE := Vector2(40, 40)
const SCROLL_STEP := 48

const GOLD := Color(1.0, 0.92, 0.45)
const DIM := Color(0.72, 0.72, 0.78)
const ACCENT := Color(0.55, 0.85, 1.0)

const PAGES: Array[String] = ["Combat", "Map", "Statuses", "Enemies", "Skills", "Relics", "Potions"]

## Every enemy that can appear in a fight
const ENEMY_PATHS: Array[String] = [
	"res://Combatant/Enemy/data/enemy_bat.tres",
	"res://Combatant/Enemy/data/enemy_archer.tres",
	"res://Combatant/Enemy/data/enemy_ogre.tres",
	"res://Combatant/Enemy/data/enemy_knight.tres",
]
## Hand-written notes on where an enemy turns up
const ENEMY_NOTES := {
	"Bat": "Your first fight of every run is a single Bat.",
	"Archer": "Never fights alone; it always appears alongside other enemies.",
	"Knight": "The toughest enemy so far. One Knight fight is guaranteed on every map, in the room just before the last shop.",
}

## Every potion the shop can sell.
const POTION_PATHS: Array[String] = [
	"res://Gamestate/Shop/ShopItem/Potion_Small.tres",
	"res://Gamestate/Shop/ShopItem/Potion_Regular.tres",
	"res://Gamestate/Shop/ShopItem/Potion_Large.tres",
	"res://Gamestate/Shop/ShopItem/Block_Up.tres",
	"res://Gamestate/Shop/ShopItem/Energy_Up_Small.tres",
	"res://Gamestate/Shop/ShopItem/Energy_Up_Large.tres",
]

const SKILL_TREE_SCENE := "res://UI/Skills/SkillTree.tscn"
const STARTER_SKILL := preload("res://UI/Skills/data/skill_basic_block.tres")
const REST_SCRIPT := preload("res://Gamestate/Rest/rest.gd")   # for HEAL_PERCENT

const MAP_ICONS := {
	"fight": "res://Gamestate/Map/MapIcons/Enemy.tres",
	"shop": "res://Gamestate/Map/MapIcons/Shop.tres",
	"rest": "res://Gamestate/Map/MapIcons/Rest.tres",
	"boss": "res://Gamestate/Map/MapIcons/Boss.tres",
}

var _was_paused := false
var _scroll: ScrollContainer
var _content: VBoxContainer
var _tab_buttons: Array[Button] = []
var _tree_entries: Array = []
var _tree_loaded := false
var _icon_cache := {}
var _base_damage := -1

## Opens the compendium over whatever screen `context` is part of. Does nothing
## if it is already open.
static func open(context: Node) -> void:
	var scene := context.get_tree().current_scene
	if scene == null or scene.has_node(NODE_NAME):
		return
	var overlay := Compendium.new()
	overlay.name = NODE_NAME
	scene.add_child(overlay)

func close() -> void:
	queue_free()

func _ready() -> void:
	layer = 100
	process_mode = Node.PROCESS_MODE_ALWAYS
	_was_paused = get_tree().paused
	get_tree().paused = true
	_build_shell()
	_show_page(0)
	_tab_buttons[0].grab_focus()

func _exit_tree() -> void:
	var tree := get_tree()
	if tree != null:
		tree.paused = _was_paused

func _input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		close()
	elif event.is_action_pressed("ui_down", true):
		get_viewport().set_input_as_handled()
		_scroll.scroll_vertical += SCROLL_STEP
	elif event.is_action_pressed("ui_up", true):
		get_viewport().set_input_as_handled()
		_scroll.scroll_vertical -= SCROLL_STEP
	elif event.is_action_pressed("ui_page_down", true):
		get_viewport().set_input_as_handled()
		_scroll.scroll_vertical += int(_scroll.size.y * 0.9)
	elif event.is_action_pressed("ui_page_up", true):
		get_viewport().set_input_as_handled()
		_scroll.scroll_vertical -= int(_scroll.size.y * 0.9)

# Shell

func _build_shell() -> void:
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.72)
	dim.size = SCREEN
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(dim)

	var panel := PanelContainer.new()
	panel.position = PANEL_RECT.position
	panel.custom_minimum_size = PANEL_RECT.size
	panel.size = PANEL_RECT.size
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.09, 0.08, 0.13)
	style.border_color = Color(0.45, 0.4, 0.62)
	style.set_border_width_all(2)
	style.set_corner_radius_all(6)
	panel.add_theme_stylebox_override("panel", style)
	add_child(panel)

	var margin := MarginContainer.new()
	for side in ["margin_left", "margin_right", "margin_top", "margin_bottom"]:
		margin.add_theme_constant_override(side, 8)
	panel.add_child(margin)

	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 6)
	margin.add_child(column)

	# Title row with the close button.
	var header := HBoxContainer.new()
	column.add_child(header)
	var title := Label.new()
	title.text = "Compendium"
	title.add_theme_font_size_override("font_size", 22)
	title.add_theme_color_override("font_color", GOLD)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(title)
	var close_button := Button.new()
	close_button.text = "X"
	close_button.tooltip_text = "Close (Esc)"
	close_button.custom_minimum_size = Vector2(30, 28)
	close_button.pressed.connect(close)
	header.add_child(close_button)

	# One tab per page.
	var tabs := HBoxContainer.new()
	tabs.add_theme_constant_override("separation", 2)
	column.add_child(tabs)
	var group := ButtonGroup.new()
	for i in PAGES.size():
		var tab := Button.new()
		tab.text = PAGES[i]
		tab.toggle_mode = true
		tab.button_group = group
		tab.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tab.add_theme_font_size_override("font_size", 13)
		tab.pressed.connect(_show_page.bind(i))
		tabs.add_child(tab)
		_tab_buttons.append(tab)

	column.add_child(HSeparator.new())

	_scroll = ScrollContainer.new()
	_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	column.add_child(_scroll)
	var scroll_margin := MarginContainer.new()
	scroll_margin.add_theme_constant_override("margin_right", 12)
	scroll_margin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_scroll.add_child(scroll_margin)
	_content = VBoxContainer.new()
	_content.add_theme_constant_override("separation", 6)
	_content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll_margin.add_child(_content)

	var footer := Label.new()
	footer.text = "Esc: close   |   Mouse wheel or Up/Down: scroll"
	footer.add_theme_font_size_override("font_size", 12)
	footer.add_theme_color_override("font_color", DIM)
	footer.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(footer)

func _show_page(index: int) -> void:
	_tab_buttons[index].set_pressed_no_signal(true)
	for child in _content.get_children():
		_content.remove_child(child)
		child.queue_free()
	match PAGES[index]:
		"Combat": _page_combat()
		"Map": _page_map()
		"Statuses": _page_statuses()
		"Enemies": _page_enemies()
		"Skills": _page_skills()
		"Relics": _page_relics()
		"Potions": _page_potions()
	_scroll.scroll_vertical = 0

# Building blocks

func _label(text: String, color: Color = Color.WHITE, font_size: int = 14,
		width: float = WIDE_TEXT_WIDTH, parent: Node = null) -> Label:
	var label := Label.new()
	label.text = text
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.custom_minimum_size = Vector2(width, 0)
	label.add_theme_font_size_override("font_size", font_size)
	if color != Color.WHITE:
		label.add_theme_color_override("font_color", color)
	(parent if parent != null else _content).add_child(label)
	return label

func _heading(text: String) -> void:
	var gap := Control.new()
	gap.custom_minimum_size = Vector2(0, 4)
	_content.add_child(gap)
	_label(text, GOLD, 17)

func _paragraph(text: String) -> void:
	_label(text)

func _bullet(text: String) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	_content.add_child(row)
	var dash := Label.new()
	dash.text = "-"
	dash.add_theme_font_size_override("font_size", 14)
	dash.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	row.add_child(dash)
	_label(text, Color.WHITE, 14, WIDE_TEXT_WIDTH - 18.0, row)

func _entry(icon: Texture2D, title: String, stats: String, body: String,
		title_color: Color = GOLD, use_icon: bool = true, flip_icon: bool = false,
		icon_tint: Color = Color.WHITE) -> void:
	_content.add_child(HSeparator.new())
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	_content.add_child(row)
	var text_width := ENTRY_TEXT_WIDTH
	if use_icon:
		var rect := TextureRect.new()
		rect.texture = icon
		rect.custom_minimum_size = ICON_SIZE
		rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		rect.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
		rect.flip_h = flip_icon
		rect.modulate = icon_tint
		row.add_child(rect)
	else:
		text_width = WIDE_TEXT_WIDTH
	var text := VBoxContainer.new()
	text.add_theme_constant_override("separation", 2)
	text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(text)
	_label(title, title_color, 16, text_width, text)
	if stats != "":
		_label(stats, ACCENT, 12, text_width, text)
	if body != "":
		_label(body, Color.WHITE, 14, text_width, text)

func _texture(path: String) -> Texture2D:
	return load(path) as Texture2D

# Data helpers

## The swordsman's base damage (set in Player), read once.
func _swordsman_damage() -> int:
	if _base_damage < 0:
		_base_damage = Player.new().base_damage
	return _base_damage

func _load_tree() -> void:
	if _tree_loaded:
		return
	_tree_loaded = true
	var root := (load(SKILL_TREE_SCENE) as PackedScene).instantiate()
	var panel := root.get_node_or_null("Panel")
	if panel != null:
		for child in panel.get_children():
			if child is SkillNode:
				var branch := "Skills"
				for sub in child.get_children():
					if sub is Label:
						branch = (sub as Label).text
				_walk_tree(child as SkillNode, null, branch)
	root.free()

func _walk_tree(node: SkillNode, parent: SkillNode, branch: String) -> void:
	if node.skill_data != null:
		_tree_entries.append({
			"branch": branch,
			"skill": node.skill_data,
			"requires": parent.skill_data if parent != null else null,
			"texture": node.texture_normal,
		})
	for child in node.get_children():
		if child is SkillNode:
			_walk_tree(child as SkillNode, node, branch)

func _all_skills() -> Array[SkillData]:
	_load_tree()
	var skills: Array[SkillData] = [STARTER_SKILL]
	for entry in _tree_entries:
		skills.append(entry["skill"] as SkillData)
	return skills

func _enemy_icon(data: EnemyData) -> Texture2D:
	if _icon_cache.has(data.scene_path):
		return _icon_cache[data.scene_path]
	var result: Texture2D = null
	if data.scene_path != "" and ResourceLoader.exists(data.scene_path):
		var root := (load(data.scene_path) as PackedScene).instantiate()
		var sprite := root.get_node_or_null("CharacterBody2D/AnimatedSprite2D") as AnimatedSprite2D
		if sprite != null and sprite.sprite_frames != null and sprite.sprite_frames.has_animation(&"Idle"):
			var frame := sprite.sprite_frames.get_frame_texture(&"Idle", 0)
			var image := frame.get_image() if frame != null else null
			if image != null:
				var used := image.get_used_rect()
				if used.size.x > 0 and used.size.y > 0:
					result = ImageTexture.create_from_image(image.get_region(used))
				else:
					result = frame
		root.free()
	_icon_cache[data.scene_path] = result
	return result

# Combat page

func _page_combat() -> void:
	_heading("The Basics")
	_paragraph("A fight is a turn-based duel between the Swordsman and one to three enemies. You always go first. When your turn ends, every living enemy attacks once (left to right), then a new round begins and your energy refills.")
	_paragraph("Defeat every enemy to win. If your health reaches 0 you are defeated and the run ends. You start a run with %d maximum health." % GameState.player_max_health)

	_heading("Your Turn")
	_bullet("Energy: every turn you start with %d energy (relics can add more). Unspent energy is lost." % Player.BASE_MAX_ENERGY)
	_bullet("Basic attack (%d energy): hits the selected enemy for your base damage, which is %d. No cooldown." % [CombatManager.ATTACK_COST, _swordsman_damage()])
	_bullet("Basic Block (1 energy): gain 1 block with No cooldown.")
	_bullet("Skills: unlocked in the skill tree. Each has an energy cost and a cooldown (see the Skills tab).")
	_bullet("Potions: free to use, they do not end your turn, and they only work on your turn (see the Potions tab).")
	_bullet("Your turn ends by itself once you have less than %d energy left. You can also press End turn at any time." % CombatManager.ATTACK_COST)

	_heading("Targeting and Intent")
	_paragraph("Click an enemy to target it; the target's name turns yellow. Skills that hit every enemy ignore your selection, and defensive skills need no target.")
	_paragraph("The text above each enemy is its intent: what it will do on its next turn, such as \"Attack 3\". The number is the damage it will deal, already lowered if the enemy is Drowsy, so what you see is what lands (before your block).")

	_heading("Block")
	_paragraph("Block soaks up damage before your health is touched. It shows in blue beside your HP and disappears at the start of your next turn. Poison ignores block. Block relics boost block that comes from skills; block potions are not boosted.")

	_heading("Parry")
	_paragraph("The Parry skill negates the next attack made against you and sends its damage and any status back at the attacker. It lasts until your next turn begins or until it triggers, and \"Parry\" shows next to your name while it is ready.")

	_heading("Cooldowns")
	_paragraph("A cooldown is the number of turns you must wait before using a skill again. With a cooldown of 2, a skill used this turn is unavailable for your next 2 turns. Skill buttons show \"CD n\" while you wait. Cooldowns reset at the start of every fight.")

	_heading("How Damage Works")
	_bullet("A skill hit deals your base damage times the skill's multiplier, plus any flat relic bonus, rounded down. It is never less than 1 unless you are Drowsy.")
	_bullet("Relic damage bonuses do not apply to Fire, Bleed, Poison or parried damage.")
	_bullet("Drowsy fighters deal %d%% damage (rounded down)." % int(Combatant.DROWSY_DAMAGE_MULTIPLIER * 100))
	_bullet("At the end of a fighter's own turn its damaging statuses hit it and then fade by one stack (see the Statuses tab).")

	_heading("Rewards and Levelling")
	_bullet("Winning a fight pays out the gold and XP of every enemy in it (see the Enemies tab).")
	_bullet("Filling the XP bar gives you a level and 1 skill point. Each level needs a little more XP than the last.")
	_bullet("Health carries over between fights. Heal at a Rest room or with health potions.")

# Map page

func _page_map() -> void:
	_heading("Climbing the Map")
	_paragraph("Every run has its own randomly generated map; the same seed always makes the same map (type a number on the main menu to replay one). You begin at the bottom and climb toward the boss room at the top.")
	_bullet("Click a room joined to yours by a bright yellow path to walk there. You can only move forward, never back down.")
	_bullet("The path you walk is up to you: paths branch and rejoin. The seed is shown at the top left.")
	_bullet("Scroll the map with the mouse wheel, by dragging, or with the Up/Down keys.")
	_bullet("A map is %d to %d rooms tall and %d to %d rooms wide. In a fight, \"Floor n\" is how many rooms up you are." % [MapData.MIN_TIERS, MapData.MAX_TIERS, MapData.MIN_LANES, MapData.MAX_LANES])

	_heading("Room Types")
	_entry(_texture(MAP_ICONS["fight"]), "Fight", "",
		"A battle against a group of enemies. Winning pays gold and XP, and afterwards you can spend skill points before moving on. Fights get tougher the higher you climb.")
	_entry(_texture(MAP_ICONS["shop"]), "Shop", "",
		"Spend gold on potions and relics. Each visit offers %d potions and %d relics you do not own yet. Click an item to buy it. You can reroll the whole stock for %d gold, and each paid reroll costs 1 more than the last. Your potions are shown in the corner: use health potions or discard anything to make room (you carry up to %d)." % [Shop.POTIONS_PER_ROLL, Shop.RELICS_PER_ROLL, Shop.BASE_REROLL_COST, GameState.INVENTORY_SIZE])
	var heal_percent: float = REST_SCRIPT.HEAL_PERCENT
	_entry(_texture(MAP_ICONS["rest"]), "Rest", "",
		"A safe room. Choose one: heal %d%% of your maximum health (%d HP at %d max), or gain a level right away, which fills your XP bar and opens the skill tree so you can spend the new skill point." % [int(heal_percent * 100), ceili(GameState.player_max_health * heal_percent), GameState.player_max_health])
	_entry(_texture(MAP_ICONS["boss"]), "Boss", "",
		"The final room at the top of the map. Reaching it completes your run.")

	_heading("How Maps Are Built")
	_bullet("The first row of rooms are all fights, and the first fight is easy.")
	_bullet("The last rooms before the boss are always the same: a Knight fight, then a Shop, then a Rest. Heal up and shop before the end.")
	var total := 0
	for kind in MapData.TYPE_WEIGHTS:
		total += MapData.TYPE_WEIGHTS[kind]
	var odds := PackedStringArray()
	for kind in MapData.TYPE_WEIGHTS:
		odds.append("%s %d%%" % [String(kind).capitalize(), roundi(100.0 * MapData.TYPE_WEIGHTS[kind] / total)])
	_bullet("Every room in between is random: %s. A shop never comes straight after another shop." % ", ".join(odds))
	_bullet("The higher a fight is on the map, the tougher its enemy group tends to be.")

# Statuses page

func _page_statuses() -> void:
	_heading("How Statuses Work")
	_paragraph("A status is an effect with a number of stacks, shown above a fighter such as \"Fire 3\". Applying the same status again adds its stacks together.")
	_paragraph("At the end of a fighter's own turn, each damaging status deals damage equal to its stacks (Fire first, then Bleed, then Poison). After that every status on the fighter loses one stack and disappears at 0. Three stacks therefore deal 3, then 2, then 1 damage: 6 in total. A fighter that dies loses all its statuses.")
	for id in Status.ALL:
		_entry(null, Status.display_name(id), _applied_by(id), _status_body(id), Status.color(id), false)

func _status_body(id: StringName) -> String:
	if id in Status.DAMAGE_OVER_TIME:
		var text := "At the end of its turn, the afflicted fighter takes damage equal to its stacks. "
		text += "This ignores block." if Status.ignores_block(id) else "Block absorbs this damage."
		if id == Status.FIRE:
			text += " Healing is also reduced to %d%% (rounded up) while burning." % int(Combatant.FIRE_HEAL_MULTIPLIER * 100)
		return text
	if id == Status.DROWSY:
		return "Deals no damage of its own. A Drowsy fighter's attacks and skills deal only %d%% of their damage (rounded down)." % int(Combatant.DROWSY_DAMAGE_MULTIPLIER * 100)
	return ""

func _applied_by(id: StringName) -> String:
	var names := PackedStringArray()
	for skill in _all_skills():
		if skill.status_id == id and skill.status_stacks > 0:
			names.append("%s (%d)" % [skill.display_name, skill.status_stacks])
	if names.is_empty():
		return "Not applied by any skill yet"
	return "Applied by: " + ", ".join(names)

# Enemies page

func _page_enemies() -> void:
	_heading("Enemies")
	_paragraph("Enemy health and damage are fixed. Each enemy takes one action per turn and shows it above its head. Gold and XP are paid out when the whole fight is won. Damage is before your block.")
	var any_status := false
	for path in ENEMY_PATHS:
		var data := load(path) as EnemyData
		var enemy := Enemy.new(data)
		var intent := enemy.intent
		var stats := "HP %d     Damage %d     Reward: %d gold, %d XP" % [data.health, intent.damage_for(enemy), data.gold_reward, data.xp_reward]
		var body := "Attacks once per turn for %d damage." % intent.damage_for(enemy)
		if intent.status_id != &"" and intent.status_stacks > 0:
			any_status = true
			body += " Each hit also inflicts %d %s." % [intent.status_stacks, Status.display_name(intent.status_id)]
		else:
			body += " Inflicts no status."
		if ENEMY_NOTES.has(data.enemy_name):
			body += "\n" + String(ENEMY_NOTES[data.enemy_name])
		_entry(_enemy_icon(data), data.enemy_name, stats, body, GOLD, true, data.flip_h, data.tint)
	if not any_status:
		_content.add_child(HSeparator.new())
		_label("No enemy applies a status effect yet, so Fire, Bleed, Poison and Drowsy are only ever used by you.", DIM, 13)

# Skills page

func _page_skills() -> void:
	_load_tree()
	var damage := _swordsman_damage()
	_heading("The Skill Tree")
	_paragraph("Each level gives 1 skill point. Spend points in the skill tree, which you can open from the Victory screen after a fight or by choosing to gain a level at a Rest room. A skill only unlocks after the skill before it in its branch.")
	_paragraph("Damage numbers below assume your base damage of %d and no relic bonuses." % damage)

	_entry(_skill_icon(STARTER_SKILL, null), STARTER_SKILL.display_name,
		"Starter skill, always available   |   %s" % _skill_costs(STARTER_SKILL, false),
		_skill_text(STARTER_SKILL))

	var last_branch := ""
	for entry in _tree_entries:
		var skill := entry["skill"] as SkillData
		if entry["branch"] != last_branch:
			last_branch = entry["branch"]
			_heading("%s skills" % last_branch)
		var stats := _skill_costs(skill, true)
		var requires := entry["requires"] as SkillData
		if requires != null:
			stats += "   |   Requires: %s" % requires.display_name
		_entry(_skill_icon(skill, entry["texture"] as Texture2D), skill.display_name, stats, _skill_text(skill))

func _skill_icon(skill: SkillData, fallback: Texture2D) -> Texture2D:
	if skill.icon != null:
		return skill.icon
	if fallback != null:
		return fallback
	for entry in _tree_entries:
		if (entry["skill"] as SkillData).block_amount > 0:
			return entry["texture"] as Texture2D
	return null

func _skill_costs(skill: SkillData, show_points: bool) -> String:
	var parts := PackedStringArray()
	if show_points:
		parts.append("Cost: %d pt" % skill.point_cost)
	parts.append("Energy: %d" % skill.energy_cost)
	parts.append("Cooldown: %s" % (str(skill.cooldown) if skill.cooldown > 0 else "none"))
	return "   ".join(parts)

func _skill_text(skill: SkillData) -> String:
	var parts := PackedStringArray()
	if skill.hits > 0:
		var per_hit := maxi(1, floori(_swordsman_damage() * skill.damage_multiplier))
		var who := "every enemy" if skill.hits_all_enemies else "the target"
		if skill.execute_threshold > 0.0:
			parts.append("Hits %s for %d damage, but instantly kills a target at or below %d%% of its max health." % [who, per_hit, int(skill.execute_threshold * 100)])
		elif skill.hits == 1:
			parts.append("Hits %s for %d damage." % [who, per_hit])
		else:
			parts.append("Hits %s %d times for %d damage each." % [who, skill.hits, per_hit])
	if skill.applies_status():
		parts.append("Inflicts %d %s." % [skill.status_stacks, Status.display_name(skill.status_id)])
	if skill.block_amount > 0:
		parts.append("Gain %d block until your next turn." % skill.block_amount)
	if skill.heal_amount > 0:
		parts.append("Recover %d health (reduced while you are on Fire)." % skill.heal_amount)
	if skill.grants_parry:
		parts.append("Negates the next attack against you and sends its damage and status back at the attacker.")
	return " ".join(parts)

# Relics page

func _page_relics() -> void:
	_heading("Relics")
	_paragraph("Relics are passive bonuses that last for the rest of the run and are lost when it ends. You can own each relic once. They are sold in shops.")
	for relic in RelicData.all():
		_entry(relic.icon, relic.display_name, "Price: %d gold" % relic.price, _relic_text(relic))

func _relic_text(relic: RelicData) -> String:
	match relic.effect:
		RelicData.Effect.ATTACK_DAMAGE:
			return "+%d damage on your basic attack and on every hit of your skills. Does not boost Fire, Bleed, Poison or parried damage." % relic.amount
		RelicData.Effect.BLOCK:
			return "+%d block every time a skill gives you block. Potions are not boosted." % relic.amount
		RelicData.Effect.MAX_ENERGY:
			return "+%d maximum energy for the rest of the run." % relic.amount
		RelicData.Effect.TURN_ENERGY:
			return "+%d free energy at the start of turn %d of every fight." % [relic.amount, relic.target_turn]
		RelicData.Effect.STATUS_DURATION:
			return "Every status your skills apply gets +%d stack(s): it lasts longer, and hits harder if it is Fire, Bleed or Poison." % relic.amount
		RelicData.Effect.REROLL_DISCOUNT:
			return "Shop rerolls cost %d less gold (never below 0)." % relic.amount
		RelicData.Effect.FREE_REROLL:
			return "%d free shop reroll(s) every time you visit a shop." % relic.amount
	return relic.description

# Potions page

func _page_potions() -> void:
	_heading("Potions")
	_paragraph("Potions are one-use items bought in shops. You carry up to %d at a time, and the slots are shown on the right side of the screen. Click a potion to Use or Discard it." % GameState.INVENTORY_SIZE)
	_bullet("In a fight, drinking costs no energy and does not end your turn, but only works on your turn.")
	_bullet("Health potions cannot be used at full health. In a shop you can drink health potions too; other potions can only be used in a fight.")
	_bullet("If your inventory is full when you buy, use or discard something to make room.")
	for path in POTION_PATHS:
		var item := load(path) as ItemData
		_entry(item.icon, item.item_name, "Price: %d gold" % item.price, _potion_text(item))

func _potion_text(item: ItemData) -> String:
	match item.type:
		ItemData.PotionType.HEALTH:
			return "Restores %d health. Healing is halved while you are on Fire." % item.health_gain
		ItemData.PotionType.BLOCK:
			return "Gain %d block until the start of your next turn." % item.block_gain
		ItemData.PotionType.ENERGY:
			return "Gain %d energy right away. It can take you above your maximum for that turn." % item.energy_gain
	return item.description
