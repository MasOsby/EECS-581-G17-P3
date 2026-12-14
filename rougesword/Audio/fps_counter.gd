extends CanvasLayer
## Autoload "FpsCounter": a small overlay for checking the game holds 60 FPS.
##
##   FPS     frames per second, averaged over the last half second
##   ms      average time per frame (60 FPS = 16.7 ms)
##   worst   the slowest single frame in that window. This is the number that
##           catches stutter: the average can read 60 while one frame took 80 ms.
##
## Colour: green = on target, yellow = a little under, red = dropping frames.
## Any frame slower than SPIKE_MS is also printed to the Output panel.
## Press F3 (or the ` key) to show / hide it.

const TARGET_FPS := 60.0
const UPDATE_INTERVAL := 0.5     # seconds between label refreshes
const SPIKE_MS := 25.0           # log frames slower than this (60 FPS = 16.7 ms)
## Set to false for the final build if you do not want players to see it.
const SHOW_BY_DEFAULT := true

const GOOD := Color(0.45, 1.0, 0.5)
const OK := Color(1.0, 0.9, 0.4)
const BAD := Color(1.0, 0.4, 0.35)

var _label: Label
var _last_usec := 0
var _elapsed := 0.0
var _frames := 0
var _worst := 0.0                # longest frame this window, in seconds


func _ready() -> void:
	layer = 128                  # above every screen
	process_mode = Node.PROCESS_MODE_ALWAYS

	_label = Label.new()
	_label.position = Vector2(330, 2)      # top, between the turn label and the HUD buttons
	_label.add_theme_font_size_override("font_size", 12)
	_label.add_theme_color_override("font_outline_color", Color.BLACK)
	_label.add_theme_constant_override("outline_size", 5)
	_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_label.text = "FPS --"
	add_child(_label)

	visible = SHOW_BY_DEFAULT
	_last_usec = Time.get_ticks_usec()


func _process(_delta: float) -> void:
	# Real clock time rather than _delta, which Engine.time_scale (slow-mo,
	# hit-stop) would distort.
	var now := Time.get_ticks_usec()
	var delta := (now - _last_usec) / 1_000_000.0
	_last_usec = now

	_elapsed += delta
	_frames += 1
	_worst = maxf(_worst, delta)

	if delta * 1000.0 > SPIKE_MS:
		print("Frame spike: %.1f ms (%s)" % [delta * 1000.0, _scene_name()])

	if _elapsed < UPDATE_INTERVAL:
		return
	var fps := _frames / _elapsed
	_label.text = "FPS %d  |  %.1f ms  |  worst %.1f ms" % [roundi(fps), 1000.0 / fps, _worst * 1000.0]
	if fps >= TARGET_FPS - 3.0:
		_label.add_theme_color_override("font_color", GOOD)
	elif fps >= TARGET_FPS - 15.0:
		_label.add_theme_color_override("font_color", OK)
	else:
		_label.add_theme_color_override("font_color", BAD)
	_elapsed = 0.0
	_frames = 0
	_worst = 0.0


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo \
			and (event.keycode == KEY_F3 or event.keycode == KEY_QUOTELEFT):
		visible = not visible
		get_viewport().set_input_as_handled()


func _scene_name() -> String:
	var scene := get_tree().current_scene
	return scene.name if scene != null else "no scene"
