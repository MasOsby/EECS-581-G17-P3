class_name Status
extends RefCounted
## The status effects a combatant can carry, and their display info.
## The rules themselves live in Combatant (ticking, healing, damage scaling).
##
## Every status is a stack count that drops by 1 at the end of the afflicted
## combatant's own turn, and expires at 0.
##   Fire:   damage = stacks at end of turn; healing is half as effective.
##   Bleed:  damage = stacks at end of turn.
##   Poison: like bleed, but ignores block.
##   Drowsy: the afflicted deals 50% damage; no damage of its own.

const FIRE := &"fire"
const BLEED := &"bleed"
const POISON := &"poison"
const DROWSY := &"drowsy"

## Statuses that deal damage at the end of the turn, in the order they resolve.
const DAMAGE_OVER_TIME: Array[StringName] = [FIRE, BLEED, POISON]

## Display order in the UI.
const ALL: Array[StringName] = [FIRE, BLEED, POISON, DROWSY]

## Poison skips block; the other damaging statuses do not.
static func ignores_block(id: StringName) -> bool:
	return id == POISON

static func display_name(id: StringName) -> String:
	match id:
		FIRE: return "Fire"
		BLEED: return "Bleed"
		POISON: return "Poison"
		DROWSY: return "Drowsy"
	return String(id).capitalize()

static func color(id: StringName) -> Color:
	match id:
		FIRE: return Color(1.0, 0.55, 0.2)
		BLEED: return Color(0.9, 0.2, 0.2)
		POISON: return Color(0.5, 0.9, 0.3)
		DROWSY: return Color(0.6, 0.7, 1.0)
	return Color.WHITE
