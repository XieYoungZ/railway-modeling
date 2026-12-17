extends SceneTree
const Sound := preload("res://scripts/audio/train_audio.gd")
const Route := preload("res://scripts/railway/starter_route.gd")
var failures := 0

func _initialize() -> void:
	call_deferred("run")

func check(ok: bool, message: String) -> void:
	if not ok:
		printerr("FAIL ",message)
		failures += 1

func run() -> void:
	var route := Route.new()
	route.build()
	var sound := Sound.new()
	root.add_child(sound)
	sound.setup(route, route.straight*0.31)
	for stream in [Sound.ENGINE,Sound.ROLL]:
		check(stream.loop_mode == AudioStreamWAV.LOOP_FORWARD and stream.get_length() >= 3., "PCM loop")
	for sample in Sound.HITS:
		check(sample.loop_mode == AudioStreamWAV.LOOP_DISABLED and sample.data.size() == 9600, "one-shot PCM")
	check(sound.joints.size() == 16, "physical track joints")
	sound.update_sound(1.,false,false,0,0,0,0)
	sound.horn()
	check(not sound.active and not sound.whistle.playing, "in box")
	sound.update_sound(1.,true,false,0,0,10,-1)
	check(sound.engine.playing and not sound.rolling.playing, "idle")
	var near := sound.engine.volume_linear
	var left := sound.engine.position.x
	sound.update_sound(1.,true,false,0,0,125,1)
	check(sound.engine.volume_linear < near*0.4 and sound.engine.position.x > left, "distance and pan")
	sound.horn()
	check(sound.whistle.playing, "horn")
	sound.update_sound(1.,true,true,0,0,0,1)
	sound.horn()
	check(not sound.engine.playing and not sound.whistle.playing, "mute")
	sound.update_sound(1.,true,false,96.5,456,0,0)
	sound.update_sound(1.0/60,true,false,96.5,0,0,0)
	check(sound.engine.pitch_scale > 1.7 and sound.rolling.playing, "running")
	check(sound.hits_played == 0, "seek without burst")
	for direction in [1,-1]:
		var before := sound.hits_played
		const FRAMES := 3210
		var dt: float = route.length/10./FRAMES
		for frame in range(1,FRAMES+1):
			sound.update_sound(dt,true,false,36,direction*route.length*frame/FRAMES,32,0.5)
		var hits := sound.hits_played-before
		check(hits == route.parts.size()*4, "all axles at all joints")
		print("M1-PC direction %d  impacts %d" % [direction,hits])
		sound.update_sound(1.,true,false,0,0,0,0)
	var exact: float = sound.joints[0]-Sound.AXLES[0]
	var count := sound.hits_played
	for pos in [exact-0.1,exact,exact+0.1,exact,exact-0.1]:
		sound.update_sound(0.01,true,false,36,pos,0,0)
	check(sound.hits_played-count == 2, "half-open intervals")
	sound.update_sound(1.,false,false,0,0,0,0)
	for player in sound.get_children():
		check(not player.playing, "return to tray")
	sound.free()
	print("Audio failures ", failures)
	quit(1 if failures else 0)
