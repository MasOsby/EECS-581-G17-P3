class_name Combatant
extends RefCounted
## Base class for everything that fights (the swordsman and every enemy).

signal health_changed(current: int, maximum: int)
signal statuses_changed

## Drowsy combatants deal this fraction of their normal damage (rounded down).
const DROWSY_DAMAGE_MULTIPLIER := 0.5
## Healing received while on fire is scaled by this (rounded up, so a heal never becomes 0).
const FIRE_HEAL_MULTIPLIER := 0.5

var combatant_name: String = "Combatant"
var max_health: int = 1
var health: int = 1
var base_damage: int = 1
var base_speed: int = 1
var alive: bool = true

## Damage absorbed before health is touched.
var block: int = 0

## status id (see Status) -> stacks remaining
var statuses: Dictionary = {}

# Damage and healing

## `bypass_block` skips the block pool (used by poison).
func take_damage(amount: int, bypass_block: bool = false) -> void:
	if not bypass_block and block > 0:
		var absorbed := mini(block, amount)
		block -= absorbed
		amount -= absorbed
	health = maxi(0, health - amount)
	health_changed.emit(health, max_health)
	if health == 0:
		die()

## Restores health, halved while on fire. Returns the amount actually healed.
func heal(amount: int) -> int:
	if not alive or amount <= 0:
		return 0
	if has_status(Status.FIRE):
		amount = ceili(amount * FIRE_HEAL_MULTIPLIER)
	var before := health
	health = mini(max_health, health + amount)
	health_changed.emit(health, max_health)
	return health - before

#Function Prototypes for potion statuses
#func gain_energy(amount: int) -> int:
	#pass

#func gain_block(amount: int) -> int:
	#pass

## Multiplier on every point of damage this combatant deals (drowsy halves it).
func damage_factor() -> float:
	return DROWSY_DAMAGE_MULTIPLIER if has_status(Status.DROWSY) else 1.0

func attack(target: Combatant) -> void:
	target.take_damage(floori(base_damage * damage_factor()))

func die() -> void:
	alive = false
	clear_statuses()

# Statuses

func has_status(id: StringName) -> bool:
	return statuses.get(id, 0) > 0

func status_stacks(id: StringName) -> int:
	return statuses.get(id, 0)

## Adds stacks of a status. Stacks from repeat applications add together.
func add_status(id: StringName, stacks: int) -> void:
	if not alive or stacks <= 0:
		return
	statuses[id] = status_stacks(id) + stacks
	statuses_changed.emit()

func clear_statuses() -> void:
	statuses.clear()
	statuses_changed.emit()

## Call once at the end of this combatant's turn: damage-over-time statuses
## hit for their stack count, then every status loses one stack.
func end_turn() -> void:
	for id in Status.DAMAGE_OVER_TIME:
		var stacks := status_stacks(id)
		if stacks > 0:
			take_damage(stacks, Status.ignores_block(id))
			if not alive:
				return
	for id in statuses.keys():
		statuses[id] -= 1
		if statuses[id] <= 0:
			statuses.erase(id)
	statuses_changed.emit()
