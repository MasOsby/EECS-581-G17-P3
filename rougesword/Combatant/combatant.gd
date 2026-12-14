class_name Combatant
extends RefCounted
## Base class for everything that fights (the swordsman and every enemy).

signal health_changed(current: int, maximum: int)
signal statuses_changed
signal block_changed(current: int)
signal parry_changed(active: bool)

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

## While true, the next attack made against this combatant is negated and
## reflected back at its attacker (damage and statuses).
var parrying: bool = false

## status id (see Status) -> stacks remaining
var statuses: Dictionary = {}

# Damage and healing

## `bypass_block` skips the block pool (used by poison).
func take_damage(amount: int, bypass_block: bool = false) -> void:
	if not bypass_block and block > 0:
		var absorbed := mini(block, amount)
		block -= absorbed
		amount -= absorbed
		block_changed.emit(block)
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

## Multiplier on every point of damage this combatant deals (drowsy halves it).
func damage_factor() -> float:
	return DROWSY_DAMAGE_MULTIPLIER if has_status(Status.DROWSY) else 1.0

## Flat damage added to every attack this combatant makes (the swordsman's
## relics). Not added to statuses or to parried damage.
func attack_bonus() -> int:
	return 0

func attack(target: Combatant) -> void:
	target.take_damage(floori((base_damage + attack_bonus()) * damage_factor()))

# Block and parry

func gain_block(amount: int) -> void:
	if not alive or amount <= 0:
		return
	block += amount
	block_changed.emit(block)

func clear_block() -> void:
	if block == 0:
		return
	block = 0
	block_changed.emit(block)

func set_parrying(active: bool) -> void:
	if parrying == active:
		return
	parrying = active
	parry_changed.emit(parrying)

## An attack landing on this combatant: `damage` plus an optional status.
## A parry negates all of it and hands it to the attacker instead.
func receive_attack(attacker: Combatant, damage: int, status_id: StringName = &"", stacks: int = 0) -> void:
	var inflicts := status_id != &"" and stacks > 0
	if parrying:
		set_parrying(false)
		if attacker != null and attacker.alive:
			attacker.take_damage(damage)
			if inflicts:
				attacker.add_status(status_id, stacks)   # no-op if the reflect killed it
		return
	take_damage(damage)
	if inflicts:
		add_status(status_id, stacks)

func die() -> void:
	alive = false
	parrying = false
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
