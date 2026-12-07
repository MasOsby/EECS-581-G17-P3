class_name CombatManager
extends Node
## The swordsman spends energy on actions, then ends the turn so every living
## enemy can act. Skill cooldowns tick down once per round, and each
## combatant's statuses tick at the end of its own turn.
## Combat ends when the player dies or every enemy is dead.

signal energy_changed(current: int, maximum: int)
signal turn_changed(turn: Turn)
signal combat_finished(player_won: bool)
enum Turn { PLAYER_TURN, ENEMY_TURN, FINISHED }
const ATTACK_COST: int = 1

@export_range(1, 20) var max_energy: int = 3
var energy: int = 0
var turn: Turn = Turn.PLAYER_TURN
var turn_indicator: int = 1
var player: Player
var enemies: Array[Enemy] = []

func setup(p: Player, wave: Array[Enemy]) -> void:
	player = p
	enemies = wave
	turn_indicator = 1
	_start_player_turn()

func living_enemies() -> Array[Enemy]:
	var living: Array[Enemy] = []
	for enemy in enemies:
		if enemy.alive:
			living.append(enemy)
	return living

func all_enemies_dead() -> bool:
	return living_enemies().is_empty()

func can_use_move(cost: int) -> bool:
	return turn == Turn.PLAYER_TURN and cost >= 0 and energy >= cost

func player_attack(target: Enemy) -> void:
	if not can_use_move(ATTACK_COST) or target == null or not target.alive or not enemies.has(target):
		return
	player.attack(target)
	_complete_player_action(ATTACK_COST)

## Uses a skill. `target` is the selected enemy; skills that hit all enemies
## ignore it. A rejected skill spends no energy.
func player_use_skill(skill: SkillData, target: Enemy) -> bool:
	if skill == null or not player.unlocked_skills.has(skill) or not can_use_move(skill.energy_cost):
		return false
	var targets: Array[Enemy] = []
	if skill.hits_all_enemies:
		targets = living_enemies()
	elif target != null and target.alive and enemies.has(target):
		targets.append(target)
	if targets.is_empty():
		return false
	if not player.use_skill(skill, targets):
		return false
	_complete_player_action(skill.energy_cost)
	return true

func _complete_player_action(cost: int) -> void:
	energy -= cost
	energy_changed.emit(energy, max_energy)
	if all_enemies_dead():
		_finish(true)

func end_player_turn() -> void:
	if turn != Turn.PLAYER_TURN:
		return
	player.end_turn()   # fire / bleed / poison damage, statuses lose a stack
	if not player.alive:
		_finish(false)
		return
	turn = Turn.ENEMY_TURN
	turn_changed.emit(turn)

func enemy_attack(attacker: Enemy) -> void:
	if turn != Turn.ENEMY_TURN or attacker == null or not attacker.alive or not player.alive:
		return
	attacker.act(player)
	if not player.alive:
		_finish(false)

## Ends one enemy's turn: its statuses tick. The last enemy burning/bleeding
## to death wins the fight for the player.
func enemy_end_turn(enemy: Enemy) -> void:
	if turn != Turn.ENEMY_TURN or enemy == null or not enemy.alive:
		return
	enemy.end_turn()
	if all_enemies_dead():
		_finish(true)

func end_enemy_round() -> void:
	if turn != Turn.ENEMY_TURN:
		return
	player.tick_cooldowns()
	for enemy in living_enemies():
		enemy.plan_intent()   # decide (and show) what each enemy does next
	turn_indicator += 1
	_start_player_turn()

func _start_player_turn() -> void:
	turn = Turn.PLAYER_TURN
	energy = max_energy
	energy_changed.emit(energy, max_energy)
	turn_changed.emit(turn)

func _finish(player_won: bool) -> void:
	turn = Turn.FINISHED
	combat_finished.emit(player_won)
