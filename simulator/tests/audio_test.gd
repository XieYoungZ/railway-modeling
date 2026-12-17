extends SceneTree
const Sound := preload("res://scripts/audio/train_audio.gd")
var failures := 0
var sound := Sound.new()

func _initialize() -> void:
	call_deferred("run")

func check(ok: bool, message: String) -> void:
	if not ok:
		printerr("FAIL ", message)
		failures += 1

func run_for(kmh: float, frames: int) -> void:
	for i in frames:
		sound.update_sound(1.0 / 60, true, false, kmh, 20, 0)

func run() -> void:
	root.add_child(sound)
	sound.setup()
	sound.setup()
	check(sound.get_child_count() == 4, "one fixed set of voices")
	for stream in [Sound.ENGINE, Sound.ROLL, Sound.BRAKE]:
		check(stream.loop_mode == AudioStreamWAV.LOOP_FORWARD and stream.get_length() >= 1.0, "PCM loop")
	check(Sound.HORN.loop_mode == AudioStreamWAV.LOOP_DISABLED, "one-shot horn")
	sound.update_sound(1., false, false, 0, 0, 0)
	sound.horn()
	check(not sound.active and not sound.whistle.playing, "in box")
	sound.update_sound(1., true, false, 0, 10, -1)
	check(sound.engine.playing and not sound.rolling.playing and not sound.brake.playing, "idle")
	var near := sound.engine.volume_linear
	var left := sound.engine.position.x
	sound.update_sound(1., true, false, 0, 125, 1)
	check(sound.engine.volume_linear < near * 0.4 and sound.engine.position.x > left, "distance and pan")

	# Compare the same dial speed and listener position in three different phases.
	run_for(0, 60)
	run_for(36, 24)
	var pulling := sound.engine.volume_linear
	var revs := sound.engine.pitch_scale
	check(sound.rolling.playing and not sound.brake.playing, "departure")
	run_for(36, 180)
	var cruise := sound.engine.volume_linear
	check(pulling > cruise * 1.2 and revs > sound.engine.pitch_scale, "diesel load settles at cruise")
	run_for(72, 150)
	run_for(36, 24)
	check(sound.engine.volume_linear < cruise * 0.8 and sound.engine.pitch_scale < revs, "diesel unloads")
	check(sound.rolling.playing and sound.brake.playing and sound.brake.volume_linear > 0.15, "brake hiss")
	print("36 km/h: engine gains (pull, cruise, brake) ", Vector3(pulling, cruise, sound.engine.volume_linear))
	run_for(36, 180)
	check(absf(sound.engine.volume_linear - cruise) < 0.001 and not sound.brake.playing, "steady again")
	run_for(0, 12)
	check(sound.rolling.playing and sound.brake.playing, "short coast to stop")
	run_for(0, 150)
	check(sound.engine.playing and not sound.rolling.playing and not sound.brake.playing, "idle again")

	run_for(-96.5, 180)
	check(sound.rolling.playing and sound.engine.pitch_scale > 1.7, "reverse")
	run_for(-36, 24)
	sound.horn()
	check(sound.whistle.playing and sound.brake.playing, "horn while braking in reverse")
	sound.update_sound(0., true, true, 36, 20, 0)
	sound.horn()
	for voice in sound.get_children():
		check(not voice.playing, "mute all voices")
	sound.update_sound(0.1, true, false, 12, 20, 0)
	check(sound.rolling.playing and not sound.brake.playing and sound.effort == 0.0, "unmute without transient")
	sound.update_sound(0., false, false, 0, 0, 0)
	for voice in sound.get_children():
		check(not voice.playing, "return to tray")
	sound.playback_enabled = false
	run_for(24, 60)
	sound.horn()
	for voice in sound.get_children():
		check(not voice.playing, "no mixer in headless workshop")
	sound.free()
	print("Audio failures ", failures)
	quit(1 if failures else 0)
