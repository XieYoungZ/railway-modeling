extends Node
## FL08. The listener lives on the tabletop, independent of the orthographic
## camera's rendering distance. All audio is local PCM. See SOURCES.txt.
const ENGINE := preload("res://scripts/audio/diesel.wav")
const ROLL := preload("res://scripts/audio/rolling.wav")
const HORN := preload("res://scripts/audio/horn.wav")
const HITS := [
	preload("res://scripts/audio/joint_0.wav"), preload("res://scripts/audio/joint_1.wav"),
	preload("res://scripts/audio/joint_2.wav"), preload("res://scripts/audio/joint_3.wav"),
	preload("res://scripts/audio/joint_4.wav"), preload("res://scripts/audio/joint_5.wav"),
	preload("res://scripts/audio/joint_6.wav"), preload("res://scripts/audio/joint_7.wav"),
]
# R24 wheelset X positions from B to A, in prototype metres.
const AXLES := [-6.1468,-3.302,3.302,6.1468]
const ACCENTS := [1.0,0.68,0.60,1.06]

var engine: AudioStreamPlayer2D
var rolling: AudioStreamPlayer2D
var whistle: AudioStreamPlayer2D
var impacts: Array[AudioStreamPlayer2D] = []
var joints := PackedFloat64Array([0.0])
var period := 36.0
var active := false
var previous := 0.0
var rpm := 0.0
var gain := 0.0
var hits_played := 0
# A server can advance the same joint events without starting mixer voices.
var playback_enabled := true

func setup(route: RefCounted = null, initial_m := 0.0) -> void:
	if route:
		period = route.length
		joints.clear()
		for part in route.parts:
			joints.append(part.start-initial_m)
	if engine:
		return
	engine = _player(ENGINE)
	rolling = _player(ROLL)
	whistle = _player(HORN)
	for i in 4:
		impacts.append(_player(HITS[i]))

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

func update_sound(dt: float, on_track: bool, muted: bool, kmh: float, meters: float,
		distance_m: float, pan: float) -> void:
	var last := previous
	previous = meters
	if muted or not on_track:
		if active:
			for player in get_children():
				player.stop()
			active = false
		return
	var speed := clampf(absf(kmh)/96.5, 0, 1)
	var target := sqrt(speed)
	var size := get_viewport().get_visible_rect().size
	var point := Vector2(size.x*(0.5+clampf(pan,-1,1)*0.44),size.y*0.5)
	for player in get_children():
		player.position = point
	# Smooth falloff, with headroom for horn and wheel impacts.
	var level := 1.0/sqrt(1.0+pow(maxf(0,distance_m)/40.0, 2))
	if not active:
		last = meters
		rpm = target
		gain = 0.
		active = true
		if playback_enabled:
			engine.play()
	rpm = lerpf(rpm,target,1-exp(-dt*4.5))
	gain = lerpf(gain,level,1-exp(-dt*17))
	engine.pitch_scale = 1.0 + rpm*0.94
	engine.volume_linear = gain*(0.30 + rpm*0.16)
	whistle.volume_linear = gain*0.64
	rolling.volume_linear = gain*target*0.53
	rolling.pitch_scale = 0.57+speed*0.80
	if speed <= 0.0:
		if rolling.playing:
			rolling.stop()
		return
	if playback_enabled and not rolling.playing:
		rolling.play()
	# Ignore teleports (restores, resets and test seeks) instead of replaying
	# the intervening joints as a single burst.
	if meters != last and dt <= 0.25 and absf(meters-last) <= dt*27.0 + 0.001:
		_crossings(last,meters,target)

func _crossings(start: float, finish: float, speed: float) -> void:
	var direction := signf(finish-start)
	var span := absf(finish-start)
	for i in AXLES.size():
		var origin: float = start+AXLES[i]
		for j in joints.size():
			# Include the arrival endpoint and exclude the departure, in either
			# direction. One impact per axle across a rail pair.
			var travel := fposmod(direction*(joints[j]-origin),period)
			if travel <= 1e-8 or travel > span+1e-8:
				continue
			var voice := impacts[hits_played%impacts.size()]
			var variant := (j*5+i*3)%HITS.size()
			voice.stream = HITS[variant]
			voice.volume_linear = gain*ACCENTS[i]*(0.12+0.16*speed)
			voice.pitch_scale = 0.97+0.013*variant
			if playback_enabled:
				voice.play()
			hits_played += 1
