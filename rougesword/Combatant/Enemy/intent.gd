class_name Intent
extends RefCounted
## What an enemy has decided to do on its next turn. Planned at the end of the
## previous round so the player can see it, then executed when the enemy acts.

enum Kind { ATTACK, HEAVY_ATTACK, MULTI_ATTACK }

var kind: Kind = Kind.ATTACK
var damage_multiplier: float = 1.0
var hit_count: int = 1
var status_id: StringName = &""
var status_stacks: int = 0

static func attack(multiplier: float = 1.0, inflicts: StringName = &"", stacks: int = 0) -> Intent:
	return _make(Kind.ATTACK, multiplier, 1, inflicts, stacks)

static func heavy_attack(multiplier: float = 1.75) -> Intent:
	return _make(Kind.HEAVY_ATTACK, multiplier, 1)

static func multi_attack(hits: int = 2, multiplier: float = 0.6) -> Intent:
	return _make(Kind.MULTI_ATTACK, multiplier, hits)

static func _make(action_kind: Kind, multiplier: float, hits: int, inflicts: StringName = &"", stacks: int = 0) -> Intent:
	var intent := Intent.new()
	intent.kind = action_kind
	intent.damage_multiplier = multiplier
	intent.hit_count = maxi(1, hits)
	intent.status_id = inflicts
	intent.status_stacks = stacks
	return intent

## Damage dealt by each hit (drowsy included).
func damage_for(user: Combatant) -> int:
	return floori(user.base_damage * damage_multiplier * user.damage_factor())

## Resolves one hit. The combat scene calls this once per animated swing.
func execute_hit(user: Combatant, target: Combatant) -> void:
	if not user.alive or not target.alive:
		return
	target.receive_attack(user, damage_for(user), status_id, status_stacks)

## Resolves the complete intent immediately (useful outside the animated combat loop).
func execute(user: Combatant, target: Combatant) -> void:
	for hit in hit_count:
		if not target.alive or not user.alive:
			break
		execute_hit(user, target)

func text(user: Combatant) -> String:
	var damage := damage_for(user)
	var out := ""
	match kind:
		Kind.ATTACK:
			out = "Attack %d" % damage
		Kind.HEAVY_ATTACK:
			out = "Heavy %d" % damage
		Kind.MULTI_ATTACK:
			out = "Flurry %d x %d" % [hit_count, damage]
	if status_id != &"" and status_stacks > 0:
		out += " + %s %d" % [Status.display_name(status_id), status_stacks]
	return out

func color() -> Color:
	match kind:
		Kind.HEAVY_ATTACK:
			return Color(1.0, 0.25, 0.2)
		Kind.MULTI_ATTACK:
			return Color(1.0, 0.7, 0.25)
	return Color(1.0, 0.45, 0.4)
