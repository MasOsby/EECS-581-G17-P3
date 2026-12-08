class_name RelicSlot
extends PanelContainer
## One owned relic in the relic box: a placeholder tile (the relic's icon once
## it has one) that shows the relic's name and description on hover.

var relic: RelicData

func setup(data: RelicData) -> void:
	relic = data
	custom_minimum_size = Vector2(36, 36)
	mouse_filter = Control.MOUSE_FILTER_STOP
	tooltip_text = "%s\n%s" % [relic.display_name, relic.description]   # fallback text
	if relic.icon != null:
		var tex := TextureRect.new()
		tex.texture = relic.icon
		tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		tex.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(tex)
	else:
		var letter := Label.new()
		letter.text = relic.display_name.left(1)
		letter.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		letter.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		letter.add_theme_font_size_override("font_size", 18)
		letter.add_theme_color_override("font_color", Color(0.97, 0.83, 0.5))
		letter.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(letter)

func _make_custom_tooltip(_for_text: String) -> Object:
	return TooltipBuilder.build(relic.display_name, relic.description)
