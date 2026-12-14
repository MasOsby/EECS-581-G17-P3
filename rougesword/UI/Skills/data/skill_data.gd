class_name SkillData
extends Resource
## One combat ability, stored as a .tres so new skills need no code changes.
## Cooldown is counted in turns: a skill with cooldown 2 used on turn 1 is
## unavailable on turns 2 and 3 and ready again on turn 4.

@export var skill_id: StringName = &""
@export var display_name: String = "Skill"
@export_multiline var description: String = ""
@export var icon: Texture2D
@export var point_cost: int = 1          # skill points spent to unlock it in the tree

@export_group("Combat")
@export var energy_cost: int = 1          # energy spent to use it (tier 1 = 1, tier 2 = 2, capstone = 3)
@export var cooldown: int = 2            # turns you must wait after using it (0 = none)
@export var damage_multiplier: float = 1.0   # of the swordsman's base damage, per hit
@export var hits: int = 1                # how many times it hits each target
@export var hits_all_enemies: bool = false   # true = ignores the selected target
@export var execute_threshold: float = 0.0   # >0: kills a target at or below this fraction of its max health
@export var animation: StringName = &"Attack" # swordsman animation to play

@export_group("Status")
@export var status_id: StringName = &""      # a Status id (fire, bleed, poison, drowsy); empty = none
@export var status_stacks: int = 0           # stacks applied to each target that survives the hit(s)

@export_group("Defense")
@export var block_amount: int = 0            # block gained (relics add to it); lasts until the start of the swordsman's next turn
@export var heal_amount: int = 0             # HP restored (halved while on fire)
@export var grants_parry: bool = false       # the next attack against the swordsman is negated and reflected until his next turn

## True if this skill hits enemies. Defensive skills set hits = 0 and need no target.
func targets_enemies() -> bool:
	return hits > 0

## Damage this skill deals to `target` in one hit. A drowsy user deals half
## (rounded down); an execute that triggers is a kill, so drowsy doesn't blunt it.
## The user's flat attack bonus (relics) is added before drowsy scales it, and
## is not multiplied by damage_multiplier.
func damage_against(user: Combatant, target: Combatant) -> int:
	if execute_threshold > 0.0 and not (target is BossEnemy) and target.health <= int(ceil(target.max_health * execute_threshold)):
		return target.health
	var dealt := floori((user.base_damage * damage_multiplier + user.attack_bonus()) * user.damage_factor())
	return maxi(0 if user.has_status(Status.DROWSY) else 1, dealt)

## True if this skill inflicts a status.
func applies_status() -> bool:
	return status_id != &"" and status_stacks > 0
