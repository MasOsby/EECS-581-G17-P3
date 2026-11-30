class_name Enemy
extends Combatant
## An enemy built from an EnemyData resource.

signal intent_changed

var gold_reward: int = 0
var xp_reward: int = 0

## What this enemy will do on its next turn (shown over its head).
var intent: Intent

func _init(data: EnemyData) -> void:
	combatant_name = data.enemy_name
	max_health = data.health
	health = data.health
	base_damage = data.base_damage
	base_speed = data.speed
	gold_reward = data.gold_reward
	xp_reward = data.xp_reward
	plan_intent()

## Decides the next action. Called at creation and at the end of every round.
## Attack patterns (e.g. alternating attack/block) belong here.
func plan_intent() -> void:
	intent = Intent.attack()
	intent_changed.emit()

## Performs the planned intent against `target`.
func act(target: Combatant) -> void:
	intent.execute(self, target)
