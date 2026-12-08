class_name TooltipBuilder
extends RefCounted
## Builds the hover tooltip used by skill tree nodes and relics: a highlighted
## name over a wrapped description. Return it from a Control's
## _make_custom_tooltip().

static func build(title: String, body: String, max_width: float = 220.0) -> Control:
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 4)
	var name_label := Label.new()
	name_label.text = title
	name_label.add_theme_color_override("font_color", Color(1.0, 0.92, 0.45))
	box.add_child(name_label)
	if body != "":
		var body_label := Label.new()
		body_label.text = body
		body_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		body_label.custom_minimum_size = Vector2(max_width, 0)
		box.add_child(body_label)
	return box
