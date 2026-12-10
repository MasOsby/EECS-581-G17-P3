class_name Player
extends Combatant
## The swordsman. Health, gold, XP and unlocked skills persist between fights
## through GameState. Skill cooldowns do not: they start fresh every fight.

signal gold_changed(new_gold: int)
signal xp_changed(new_xp: int, new_max: int)
signal level_changed(new_level: int)
signal skill_pts_changed(new_skill_pts: int)
signal cooldowns_changed
signal energy_changed(current: int, maximum: int)

## Every swordsman can always block; this is the starter skill (not in the tree).
const BASIC_BLOCK := preload("res://UI/Skills/data/skill_basic_block.tres")
## Maximum energy before relics.
const BASE_MAX_ENERGY := 3

var gold: int = 0:
	set(value):
		gold = max(0, value)
		gold_changed.emit(gold)

#Init XP
var xp: int = 0
var max_xp: int = 10

#Player Level
var level: int = 1

#Skill points
var skill_pts: int = 0

## Skills unlocked in the skill tree (copied from GameState at fight start).
var unlocked_skills: Array[SkillData] = []

# skill_id -> turns left before the skill can be used again
var _cooldowns: Dictionary = {}

## Energy left this turn. Refilled at the start of every turn (never carried
## over, not even between fights). Can exceed max_energy on turns where a
## relic grants free energy.
var energy: int = BASE_MAX_ENERGY

## Base maximum plus any max-energy relics.
var max_energy: int:
	get:
		return BASE_MAX_ENERGY + GameState.relic_total(RelicData.Effect.MAX_ENERGY)

var _known_max_energy: int = BASE_MAX_ENERGY
	
#XP Gain functions
func gain_xp(amount: int) -> void:
	xp += amount
	
	#Level up character
	while xp >= max_xp:
		xp -= max_xp
		level += 1
		skill_pts += 1
		
		#+1 Level
		level_changed.emit(level)
		#+1 Skill point
		skill_pts_changed.emit(skill_pts)
		
		max_xp = maxi(max_xp + 1, int(round(max_xp * 1.05)))
		
	xp_changed.emit(xp, max_xp)
	

func _init() -> void:
	#Init base stats
	combatant_name = "Swordsman"
	max_health = GameState.player_max_health
	health = GameState.player_health
	base_damage = 2
	base_speed = 2

	gold = GameState.player_gold
	xp = GameState.player_xp
	max_xp = GameState.player_max_xp
	skill_pts = GameState.player_skillpts
	level = GameState.player_level
	unlocked_skills = GameState.player_skills.duplicate()

	_known_max_energy = max_energy
	energy = max_energy
	GameState.relics_changed.connect(_on_relics_changed)

# Energy

func can_afford(cost: int) -> bool:
	return cost >= 0 and energy >= cost

func spend_energy(cost: int) -> void:
	energy = maxi(0, energy - cost)
	energy_changed.emit(energy, max_energy)

## Energy from a potion. Not capped at max energy (relics can already push it
## past the maximum for a turn). Returns the amount gained.
func gain_energy(amount: int) -> int:
	if not alive or amount <= 0:
		return 0
	energy += amount
	energy_changed.emit(energy, max_energy)
	return amount

## Start of the swordsman's turn (`turn_number` counts from 1 each fight):
## energy refills to the maximum plus any free turn-energy from relics, and
## last turn's block and parry run out.
func start_turn(turn_number: int) -> void:
	clear_block()
	set_parrying(false)
	energy = max_energy + GameState.turn_energy_bonus(turn_number)
	energy_changed.emit(energy, max_energy)

## A max-energy relic gained mid-fight raises current energy by the same amount.
func _on_relics_changed() -> void:
	var new_max := max_energy
	if new_max == _known_max_energy:
		return
	energy = maxi(0, energy + new_max - _known_max_energy)
	_known_max_energy = new_max
	energy_changed.emit(energy, new_max)

# Relic bonuses (read live from GameState, so they apply the moment a relic is owned)

## Sword relic: flat damage on basic attacks and skill hits.
func attack_bonus() -> int:
	return GameState.relic_total(RelicData.Effect.ATTACK_DAMAGE)

func block_bonus() -> int:
	return GameState.relic_total(RelicData.Effect.BLOCK)

func status_bonus() -> int:
	return GameState.relic_total(RelicData.Effect.STATUS_DURATION)
	
# Skills and cooldowns

## Turns left before `skill` is usable again (0 = ready).
func cooldown_remaining(skill: SkillData) -> int:
	return _cooldowns.get(skill.skill_id, 0)

func is_skill_ready(skill: SkillData) -> bool:
	return cooldown_remaining(skill) == 0

## The basic block followed by every skill unlocked in the tree.
func combat_skills() -> Array[SkillData]:
	var skills: Array[SkillData] = [BASIC_BLOCK]
	skills.append_array(unlocked_skills)
	return skills

## Hits the targets with a skill, applies its status (if any), gives its block /
## heal / parry, and starts its cooldown.
## Returns false (and does nothing) if the skill is still cooling down.
func use_skill(skill: SkillData, targets: Array[Enemy]) -> bool:
	if not is_skill_ready(skill):
		return false
	for _hit in skill.hits:
		for target in targets:
			if target.alive:
				target.take_damage(skill.damage_against(self, target))
	if skill.applies_status():
		for target in targets:
			target.add_status(skill.status_id, skill.status_stacks + status_bonus())   # no-op on the dead
	if skill.block_amount > 0:
		gain_block(skill.block_amount + block_bonus())
	if skill.heal_amount > 0:
		heal(skill.heal_amount)
	if skill.grants_parry:
		set_parrying(true)
	if skill.cooldown > 0:
		# +1 because the end-of-round tick of the round it was used in doesn't
		# count: "cooldown 2" means the next 2 turns are blocked.
		_cooldowns[skill.skill_id] = skill.cooldown + 1
	cooldowns_changed.emit()
	return true

## Called once per round (after the enemies act): every cooldown drops by 1.
func tick_cooldowns() -> void:
	for id in _cooldowns.keys():
		_cooldowns[id] -= 1
		if _cooldowns[id] <= 0:
			_cooldowns.erase(id)
	cooldowns_changed.emit()
