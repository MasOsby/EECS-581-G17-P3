class_name RelicData
extends Resource
## A passive bonus that lasts for the rest of a run, stored as a .tres so new
## relics need no code changes (same idea as EnemyData and SkillData).
## Owned relics live in GameState.player_relics and are cleared when a run ends.
## Each relic can only be owned once.

enum Effect {
	ATTACK_DAMAGE,    ## + flat damage on the swordsman's basic attack and skill hits (not statuses, not parry)
	BLOCK,            ## + block whenever the swordsman gains block from a skill
	MAX_ENERGY,       ## + maximum energy
	TURN_ENERGY,      ## free energy on the first `turns` turns of a fight: turn x gives x * amount
	STATUS_DURATION,  ## + stacks on every status the swordsman's skills apply
}

## Every relic that exists. The debug panel and (later) the shop read this.
const PATHS: Array[String] = [
	"res://Relics/data/relic_sword.tres",
	"res://Relics/data/relic_block.tres",
	"res://Relics/data/relic_max_energy.tres",
	"res://Relics/data/relic_turn1_energy.tres",
	"res://Relics/data/relic_turn3_energy.tres",
	"res://Relics/data/relic_status.tres",
]

@export var relic_id: StringName = &""
@export var display_name: String = "Relic"
@export_multiline var description: String = ""
@export var icon: Texture2D   # none yet: the UI draws a placeholder letter

@export_group("Effect")
@export var effect: Effect = Effect.ATTACK_DAMAGE
@export var amount: int = 1
@export var target_turn: int = 0    # TURN_ENERGY only: the exact turn number (1-indexed) to grant energy

static func all() -> Array[RelicData]:
	var relics: Array[RelicData] = []
	for path in PATHS:
		relics.append(load(path) as RelicData)
	return relics
