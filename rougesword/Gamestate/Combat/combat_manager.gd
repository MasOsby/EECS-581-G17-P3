class_name CombatManager
extends Node
## Runs the turn loop. The swordsman starts every turn with full energy (kept
## on the Player, since relics change it) and can act as many times as his
## energy allows (basic attack = 1, skills cost their SkillData.energy_cost).
## The turn ends when he runs out of energy or ends it himself, then every
## living enemy acts. Skill cooldowns tick down once per round, and each
## combatant's statuses tick at the end of its own turn. The swordsman's block
## and parry run out at the start of his next turn.

signal turn_changed(turn: Turn)
signal combat_finished(player_won: bool)
enum Turn { PLAYER_TURN, ENEMY_TURN, FINISHED }
const ATTACK_COST := 1
var turn: Turn = Turn.PLAYER_TURN
var turn_indicator: int = 1
var player: Player
var enemies: Array[Enemy] = []

func setup(p: Player, wave: Array[Enemy]) -> void:
	player = p
	enemies = wave
	turn = Turn.PLAYER_TURN
	turn_indicator = 1
	player.start_turn(turn_indicator)

func living_enemies() -> Array[Enemy]:
	var living: Array[Enemy] = []
	for enemy in enemies:
		if enemy.alive:
			living.append(enemy)
	return living

func all_enemies_dead() -> bool:
	return living_enemies().is_empty()

func can_afford(cost: int) -> bool:
	return turn == Turn.PLAYER_TURN and player.can_afford(cost)

func player_attack(target: Enemy) -> void:
	if turn != Turn.PLAYER_TURN or target == null or not target.alive:
		return
	if not can_afford(ATTACK_COST):
		return
	player.spend_energy(ATTACK_COST)
	player.attack(target)
	_after_player_action()

## Uses a skill. `target` is the selected enemy; skills that hit all enemies
## ignore it, and defensive skills (block, recover, parry) don't need one.
## Returns false (and the turn is NOT spent) if the skill is on cooldown, costs
## too much, or needs a target and there's nothing to hit.
func player_use_skill(skill: SkillData, target: Enemy) -> bool:
	if turn != Turn.PLAYER_TURN or skill == null:
		return false
	if not can_afford(skill.energy_cost):
		return false
	var targets: Array[Enemy] = []
	if skill.hits_all_enemies:
		targets = living_enemies()
	elif target != null and target.alive:
		targets.append(target)
	if skill.targets_enemies() and targets.is_empty():
		return false
	if not player.use_skill(skill, targets):
		return false
	player.spend_energy(skill.energy_cost)
	_after_player_action()
	return true

## Drinks a potion. Free (no energy, doesn't end the turn) and only on the
## swordsman's turn. Returns false, and nothing is spent, if it can't be used
## (wrong turn, or a health potion at full health).
func player_use_item(item: ItemData) -> bool:
	if turn != Turn.PLAYER_TURN or item == null or not player.alive:
		return false
	match item.type:
		ItemData.PotionType.HEALTH:
			if player.health >= player.max_health:
				return false
			player.heal(item.health_gain)
		ItemData.PotionType.BLOCK:
			player.gain_block(item.block_gain)
		ItemData.PotionType.ENERGY:
			player.gain_energy(item.energy_gain)
		_:
			return false
	return true

## After every attack / skill: win if the wave is dead, otherwise end the turn
## automatically once no energy is left (the cheapest action costs 1).
func _after_player_action() -> void:
	if all_enemies_dead():
		_finish(true)
		return
	if player.energy < ATTACK_COST:
		end_player_turn()

## Ends the swordsman's turn (called automatically at 0 energy, or by the
## End Turn button): his statuses tick, then the enemies act.
func end_player_turn() -> void:
	if turn != Turn.PLAYER_TURN:
		return
	if all_enemies_dead():
		_finish(true)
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
	attacker.intent.execute_hit(attacker, player)
	if not player.alive:
		_finish(false)
	elif all_enemies_dead():
		_finish(true)   # a parry can reflect the killing blow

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
	turn = Turn.PLAYER_TURN
	player.start_turn(turn_indicator)   # refill energy, drop block and parry
	turn_changed.emit(turn)

func _finish(player_won: bool) -> void:
	turn = Turn.FINISHED
	combat_finished.emit(player_won)
