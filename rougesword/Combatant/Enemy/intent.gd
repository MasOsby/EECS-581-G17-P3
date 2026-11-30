class_name Intent
extends RefCounted
## What an enemy has decided to do on its next turn. Planned at the end of the
## previous round so the player can see it, then executed when the enemy acts.
## Today the only kind is ATTACK; new kinds (block, buff...) go in the enum and
## in execute() / text().

enum Kind { ATTACK }

var kind: Kind = Kind.ATTACK
var damage_multiplier: float = 1.0   # of the enemy's base damage
var status_id: StringName = &""      # optional status the attack inflicts on its target
var status_stacks: int = 0

static func attack(multiplier: float = 1.0, inflicts: StringName = &"", stacks: int = 0) -> Intent:
	var intent := Intent.new()
	intent.kind = Kind.ATTACK
	intent.damage_multiplier = multiplier
	intent.status_id = inflicts
	intent.status_stacks = stacks
	return intent

## Damage this intent would deal if `user` acted right now (drowsy included),
## so the number on screen is what actually lands.
func damage_for(user: Combatant) -> int:
	return floori(user.base_damage * damage_multiplier * user.damage_factor())

func execute(user: Combatant, target: Combatant) -> void:
	match kind:
		Kind.ATTACK:
			target.take_damage(damage_for(user))
			if status_id != &"" and status_stacks > 0:
				target.add_status(status_id, status_stacks)

## Short text for the overhead display, e.g. "Attack 2" or "Attack 2 + Fire 3".
func text(user: Combatant) -> String:
	match kind:
		Kind.ATTACK:
			var out := "Attack %d" % damage_for(user)
			if status_id != &"" and status_stacks > 0:
				out += " + %s %d" % [Status.display_name(status_id), status_stacks]
			return out
	return "?"

func color() -> Color:
	return Color(1.0, 0.45, 0.4)
