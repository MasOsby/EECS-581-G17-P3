class_name BossEnemy
extends Enemy
## Boss with a readable repeating attack pattern. Add new Intent types or
## change this sequence to give the boss a different moveset.

var pattern_step: int = 0

func plan_intent() -> void:
	match pattern_step:
		0:
			intent = Intent.attack(1.0)
		1:
			intent = Intent.heavy_attack(1.75)
		2:
			intent = Intent.multi_attack(3, 0.55)
		3:
			intent = Intent.attack(1.0, Status.BLEED, 2)
	pattern_step = (pattern_step + 1) % 4
	intent_changed.emit()
