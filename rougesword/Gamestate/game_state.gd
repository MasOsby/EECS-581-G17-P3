extends Node
## Autoload: owns run-wide state (current game state, the run's map, current
## map node, player health). Any change of game state is announced through the
## state_changed signal.

signal state_changed(new_state)
signal skill_points_changed(points: int)
signal relics_changed
signal inventory_changed

## Testing aid: shows a "toggle relics" panel inside the relic box so relics can
## be granted without the shop. The shop sells relics now, so it is off.
const DEBUG_RELICS := false
signal gold_changed(gold: int)

enum State { MAIN_MENU, MAP, COMBAT, VICTORY, DEATH, SKILLS, REST, SHOP}

var state: State = State.MAIN_MENU	
var map: MapData
var run_seed: int = 0
var current_node: int = 0          # id of the node the swordsman is standing on
var visited: Array[int] = [0]
var run_complete: bool = false     # true once the boss node is reached
var map_intro_done: bool = false   # the map's scroll-down intro plays once per run

#Player stats carried over between encounters
var player_max_health: int = 20
var player_health: int = 20

var player_gold: int = 20:
	set(value):
		player_gold = max(value, 0)
		gold_changed.emit(player_gold)
var player_skillpts: int = 1
var player_xp: int = 0
var player_max_xp: int = 10
var player_level: int = 1
var player_skills: Array[SkillData] = []

## Consumables carried this run. A fixed number of slots (no stacking): each slot
## holds one potion or null when empty. Shared by the HUD and the shop, which
## both just display this, and cleared when a run starts.
const INVENTORY_SIZE := 3
var player_inventory: Array[ItemData] = _empty_inventory()

## Relics owned this run (each at most once). Cleared when a run ends.
var player_relics: Array[RelicData] = []

## Starts a run. Pass a seed to replay a map; otherwise a random one is chosen.
func start_run(seed_value: int = -1) -> void:
	if seed_value < 0:
		var picker := RandomNumberGenerator.new()
		picker.randomize()
		seed_value = picker.randi_range(0, 999999)
	run_seed = seed_value
	map = MapData.generate(run_seed)
	current_node = 0
	visited = [0]
	run_complete = false
	map_intro_done = false
	reset_player_progress()
	change_state(State.MAP)

func arrive_at(node_id: int) -> void:
	current_node = node_id
	if node_id not in visited:
		visited.append(node_id)

func change_state(new_state: State) -> void:
	if new_state == State.MAIN_MENU:
		clear_relics()   # every way a run ends (death, victory, quitting) lands here
	state = new_state
	state_changed.emit(new_state)

func reset_player_progress() -> void:
	player_health = player_max_health
	player_gold = 0
	player_skillpts = 0
	player_xp = 0
	player_max_xp = 10
	player_level = 1
	player_skills.clear()
	clear_relics()
	clear_inventory()

func current_encounter() -> EncounterData:
	return load(map.nodes[current_node].encounter_path) as EncounterData

func has_skill(skill: SkillData) -> bool:
	for owned in player_skills:
		if owned.skill_id == skill.skill_id:
			return true
	return false

# Relics

func has_relic(relic: RelicData) -> bool:
	for owned in player_relics:
		if owned.relic_id == relic.relic_id:
			return true
	return false

## Adds a relic for the rest of the run. Returns false if it is already owned.
func add_relic(relic: RelicData) -> bool:
	if has_relic(relic):
		return false
	player_relics.append(relic)
	relics_changed.emit()
	return true

func remove_relic(relic: RelicData) -> void:
	for i in player_relics.size():
		if player_relics[i].relic_id == relic.relic_id:
			player_relics.remove_at(i)
			relics_changed.emit()
			return

func clear_relics() -> void:
	if player_relics.is_empty():
		return
	player_relics.clear()
	relics_changed.emit()

## Sum of `amount` over owned relics with this effect.
func relic_total(effect: RelicData.Effect) -> int:
	var total := 0
	for relic in player_relics:
		if relic.effect == effect:
			total += relic.amount
	return total

## Free energy on turn `turn_number` (1 = first turn of a fight) from
## turn-energy relics: each grants `amount` on exactly its `target_turn`.
func turn_energy_bonus(turn_number: int) -> int:
	var total := 0
	for relic in player_relics:
		if relic.effect == RelicData.Effect.TURN_ENERGY and turn_number == relic.target_turn:
			total += relic.amount
	return total

# Inventory

static func _empty_inventory() -> Array[ItemData]:
	var slots: Array[ItemData] = []
	slots.resize(INVENTORY_SIZE)
	return slots

func first_empty_slot() -> int:
	for i in player_inventory.size():
		if player_inventory[i] == null:
			return i
	return -1

func inventory_has_room() -> bool:
	return first_empty_slot() != -1

## Puts a potion in the first empty slot. Returns false if the inventory is full.
func add_item(item: ItemData) -> bool:
	var slot := first_empty_slot()
	if item == null or slot == -1:
		return false
	player_inventory[slot] = item
	inventory_changed.emit()
	return true

## Empties a slot (used or discarded) and returns what was in it.
func remove_item_at(slot: int) -> ItemData:
	if slot < 0 or slot >= player_inventory.size() or player_inventory[slot] == null:
		return null
	var item := player_inventory[slot]
	player_inventory[slot] = null
	inventory_changed.emit()
	return item

func clear_inventory() -> void:
	for i in player_inventory.size():
		player_inventory[i] = null
	inventory_changed.emit()

## Heals the run's saved health outside of combat (shop). Returns the amount healed.
func heal_player(amount: int) -> int:
	var before := player_health
	player_health = mini(player_max_health, player_health + maxi(amount, 0))
	return player_health - before

# Shop relic perks

## Gold taken off every shop reroll by owned relics.
func reroll_discount() -> int:
	return relic_total(RelicData.Effect.REROLL_DISCOUNT)

## Free rerolls owned relics grant per shop visit.
func free_rerolls_per_visit() -> int:
	return relic_total(RelicData.Effect.FREE_REROLL)

func try_unlock_skill(skill: SkillData) -> bool:
	if has_skill(skill):
		return true
	if player_skillpts < skill.point_cost:
		return false
	player_skillpts -= skill.point_cost
	player_skills.append(skill)
	skill_points_changed.emit(player_skillpts)
	return true
