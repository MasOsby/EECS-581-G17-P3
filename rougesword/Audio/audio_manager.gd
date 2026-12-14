extends Node
## Autoload "AudioManager": all sound effects and music go through here.
##
##   AudioManager.play_sfx(&"hit")            one-shot sound effect
##   AudioManager.play_music(&"bgm")          crossfades to a music track
##
## Press M in-game to mute / unmute the music.

const SFX_DIR := "res://assets/Audio/SFX/"
const MUSIC_DIR := "res://assets/Audio/Music/"
const AUDIO_EXTENSIONS := ["ogg", "wav", "mp3"]

## Every sound effect the game asks for. File name = id + extension.
const SFX_NAMES: Array[StringName] = [
	&"click",          # any button press
	&"attack_player",  # swordsman swings
	&"attack_enemy",   # an enemy swings
	&"hit",            # damage landed on someone
	&"block",          # block gained
	&"block_hit",      # an attack was absorbed by block
	&"gold",           # gold gained
]
const MUSIC_NAMES: Array[StringName] = [&"bgm", &"boss"]

const SFX_VOICES := 8            # sounds that can overlap at once
const MUSIC_FADE := 1.0          # seconds to crossfade between tracks
const SILENT_DB := -60.0
const MUSIC_BUS_DB := -8.0       # music sits under the effects
const SFX_BUS_DB := 0.0
const MUSIC_BUS := &"Music"
const SFX_BUS := &"SFX"

var _sfx: Dictionary = {}        # id -> AudioStream
var _music: Dictionary = {}      # id -> AudioStream
var _voices: Array[AudioStreamPlayer] = []
var _next_voice := 0

var _music_a: AudioStreamPlayer
var _music_b: AudioStreamPlayer
var _active: AudioStreamPlayer
var _music_tween: Tween
var _current_music: StringName = &""

var _last_gold: int = 0


func _ready() -> void:
	# Keep playing even if a screen ever pauses the tree.
	process_mode = Node.PROCESS_MODE_ALWAYS

	_ensure_bus(MUSIC_BUS, MUSIC_BUS_DB)
	_ensure_bus(SFX_BUS, SFX_BUS_DB)

	for id in SFX_NAMES:
		_sfx[id] = _load_stream(SFX_DIR, id)
	for id in MUSIC_NAMES:
		var stream := _load_stream(MUSIC_DIR, id)
		_loop(stream)
		_music[id] = stream

	for i in SFX_VOICES:
		var voice := AudioStreamPlayer.new()
		voice.bus = SFX_BUS
		add_child(voice)
		_voices.append(voice)

	_music_a = _make_music_player()
	_music_b = _make_music_player()
	_active = _music_a

	# Click sound for every button, including ones created later in code.
	get_tree().node_added.connect(_on_node_added)
	_hook_buttons(get_tree().root)

	# Music follows the game state; gold gain is heard wherever it happens.
	_last_gold = GameState.player_gold
	GameState.state_changed.connect(_on_state_changed)
	GameState.gold_changed.connect(_on_gold_changed)

	# The game boots into the main menu, which never emits state_changed.
	play_music(_music_for_state(GameState.state))


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_M:
		toggle_music_mute()


# Sound effects

## Plays a one-shot effect. `pitch_variation` (e.g. 0.08) randomises the pitch a
## little so repeated hits do not sound identical.
func play_sfx(id: StringName, pitch_variation: float = 0.0, volume_db: float = 0.0) -> void:
	var stream: AudioStream = _sfx.get(id)
	if stream == null:
		return
	var voice := _voices[_next_voice]
	_next_voice = (_next_voice + 1) % _voices.size()
	voice.stream = stream
	voice.volume_db = volume_db
	voice.pitch_scale = 1.0 + randf_range(-pitch_variation, pitch_variation)
	voice.play()


# Music

## Crossfades to a track. Asking for the track that is already playing does
## nothing, so the music carries on unbroken across screens. Pass &"" to fade out.
func play_music(id: StringName, fade: float = MUSIC_FADE) -> void:
	if id == _current_music:
		return
	_current_music = id

	var outgoing := _active
	_active = _music_b if _active == _music_a else _music_a

	if _music_tween != null:
		_music_tween.kill()
	_music_tween = create_tween().set_parallel(true)

	if outgoing.playing:
		_music_tween.tween_property(outgoing, "volume_db", SILENT_DB, fade)
		_music_tween.tween_callback(outgoing.stop).set_delay(fade)

	var stream: AudioStream = _music.get(id)
	if stream == null:
		return   # silence requested, or the file is missing
	_active.stream = stream
	_active.volume_db = SILENT_DB
	_active.play()
	_music_tween.tween_property(_active, "volume_db", 0.0, fade)


func toggle_music_mute() -> void:
	var bus := AudioServer.get_bus_index(MUSIC_BUS)
	AudioServer.set_bus_mute(bus, not AudioServer.is_bus_mute(bus))


## 0.0 - 1.0, for a future options menu.
func set_music_volume(linear: float) -> void:
	AudioServer.set_bus_volume_db(AudioServer.get_bus_index(MUSIC_BUS), linear_to_db(linear) + MUSIC_BUS_DB)

func set_sfx_volume(linear: float) -> void:
	AudioServer.set_bus_volume_db(AudioServer.get_bus_index(SFX_BUS), linear_to_db(linear) + SFX_BUS_DB)


# Game state -> music

func _on_state_changed(new_state: GameState.State) -> void:
	play_music(_music_for_state(new_state))

func _music_for_state(state: GameState.State) -> StringName:
	match state:
		GameState.State.COMBAT:
			return &"boss" if _on_boss_node() else &"bgm"
		GameState.State.DEATH:
			return &""
		_:
			return &"bgm"

## True while the swordsman stands on the map's boss node.
func _on_boss_node() -> bool:
	return GameState.map != null and GameState.map.nodes[GameState.current_node].type == "boss"


# Gold

func _on_gold_changed(gold: int) -> void:
	if gold > _last_gold:
		play_sfx(&"gold")
	_last_gold = gold


# Button clicks

func _on_node_added(node: Node) -> void:
	_hook_button(node)

func _hook_buttons(root: Node) -> void:
	_hook_button(root)
	for child in root.get_children():
		_hook_buttons(child)

func _hook_button(node: Node) -> void:
	if node is BaseButton and not node.pressed.is_connected(_on_button_pressed):
		node.pressed.connect(_on_button_pressed)

func _on_button_pressed() -> void:
	play_sfx(&"click", 0.04)


# Setup helpers

func _make_music_player() -> AudioStreamPlayer:
	var player := AudioStreamPlayer.new()
	player.bus = MUSIC_BUS
	player.volume_db = SILENT_DB
	add_child(player)
	return player

func _ensure_bus(bus_name: StringName, volume_db: float) -> void:
	var index := AudioServer.get_bus_index(bus_name)
	if index == -1:
		AudioServer.add_bus()
		index = AudioServer.bus_count - 1
		AudioServer.set_bus_name(index, bus_name)
		AudioServer.set_bus_send(index, &"Master")
	AudioServer.set_bus_volume_db(index, volume_db)

func _load_stream(dir: String, id: StringName) -> AudioStream:
	for extension in AUDIO_EXTENSIONS:
		var path := "%s%s.%s" % [dir, id, extension]
		if ResourceLoader.exists(path):
			return load(path) as AudioStream
	push_warning("AudioManager: no audio file named '%s' in %s" % [id, dir])
	return null

func _loop(stream: AudioStream) -> void:
	if stream is AudioStreamOggVorbis:
		stream.loop = true
	elif stream is AudioStreamMP3:
		stream.loop = true
