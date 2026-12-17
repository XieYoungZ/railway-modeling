extends Node
## AU01. A fixed set of local PCM voices, independent of the layout.
## The listener lives on the tabletop. See SOURCES.txt for sample credits.
const ENGINE := preload("res://scripts/audio/diesel.wav")
const ROLL := preload("res://scripts/audio/rolling.wav")
const BRAKE := preload("res://scripts/audio/brake.wav")
const HORN := preload("res://scripts/audio/horn.wav")

var engine: AudioStreamPlayer2D
var rolling: AudioStreamPlayer2D
var brake: AudioStreamPlayer2D
var whistle: AudioStreamPlayer2D
var active := false
var playback_enabled := true
var gain := 0.0
var rpm := 0.0
var roll := 0.0
var effort := 0.0

func setup() -> void:
	if engine:
		return
	engine = _player(ENGINE)
	rolling = _player(ROLL)
	brake = _player(BRAKE)
	whistle = _player(HORN)

func _player(sample: AudioStreamWAV) -> AudioStreamPlayer2D:
	var player := AudioStreamPlayer2D.new()
	# Web Audio can schedule samples independently of the single-threaded scene.
	if OS.has_feature("web"):
		player.playback_type = AudioServer.PLAYBACK_TYPE_SAMPLE
	player.stream = sample
	player.area_mask = 0
	player.max_distance = 1.0e7
	player.panning_strength = 1.45
	add_child(player)
	return player

func horn() -> void:
	if active and playback_enabled:
		whistle.play()

func _loop(player: AudioStreamPlayer2D, audible: bool) -> void:
	if playback_enabled and audible:
		if not player.playing:
			player.play()
	elif player.playing:
		player.stop()

func update_sound(dt: float, on_track: bool, muted: bool, kmh: float,
		distance_m: float, pan: float) -> void:
	if muted or not on_track:
		if active:
			for player in get_children():
				player.stop()
			active = false
		return
	var target := sqrt(clampf(absf(kmh) / 96.5, 0, 1))
	if not active:
		# Resume at the current speed without a false launch or brake sound.
		roll = target
		rpm = target
		effort = 0.0
		gain = 0.0
		active = true

	# The dial can jump instantly. A short lag keeps the rolling bed continuous.
	# Its difference from the dial gives a signed load that fades at cruise.
	roll = lerpf(roll, target, 1.0 - exp(-dt * 3.5))
	var load := clampf((target - roll) * 12.0, -1.0, 1.0)
	effort = lerpf(effort, load, 1.0 - exp(-dt * 11.0))
	var pull := maxf(effort, 0.0)
	var braking := maxf(-effort, 0.0)
	var revs := maxf(0.0, target + 0.22 * pull - 0.30 * braking)
	rpm = lerpf(rpm, revs, 1.0 - exp(-dt * 5.5))

	var size := get_viewport().get_visible_rect().size
	var point := Vector2(size.x * (0.5 + clampf(pan, -1, 1) * 0.44), size.y * 0.5)
	for player in get_children():
		player.position = point
	var level := 1.0 / sqrt(1.0 + pow(maxf(0, distance_m) / 40.0, 2))
	gain = lerpf(gain, level, 1.0 - exp(-dt * 17.0))

	engine.pitch_scale = 1.0 + rpm * 0.94
	engine.volume_linear = gain * (0.30 + rpm * 0.16 + pull * 0.10 - braking * 0.11)
	rolling.pitch_scale = 0.57 + roll * roll * 0.80
	rolling.volume_linear = gain * roll * 0.53
	brake.pitch_scale = 0.82 + roll * 0.24
	brake.volume_linear = gain * braking * 0.24
	whistle.volume_linear = gain * 0.64
	_loop(engine, true)
	_loop(rolling, roll > 0.005)
	_loop(brake, braking > 0.01)
