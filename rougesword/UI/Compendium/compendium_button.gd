class_name CompendiumButton
extends Button
## The small "?" button that opens the Compendium. Screens drop one in at a spot
## that is free on their layout with CompendiumButton.attach(parent, position).

const BUTTON_SIZE := Vector2(26, 26)

## Adds a "?" button to `parent` at `at` (in the parent's coordinates).
static func attach(parent: Node, at: Vector2) -> CompendiumButton:
	var button := CompendiumButton.new()
	button.name = "CompendiumButton"   # screens that re-park the HUD find it by name
	button.text = "?"
	button.tooltip_text = "Compendium"
	button.focus_mode = Control.FOCUS_NONE
	button.add_theme_font_size_override("font_size", 13)   # keeps it short enough for the map's 28 px top bar
	button.custom_minimum_size = BUTTON_SIZE
	button.size = BUTTON_SIZE
	button.position = at
	button.pressed.connect(func(): Compendium.open(button))
	parent.add_child(button)
	return button
