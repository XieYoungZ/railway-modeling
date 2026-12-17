extends SceneTree
## Exercise the same UI and scene lifecycle as a player, with an isolated slot.
const START := preload("res://scenes/starter.tscn")
const Save := preload("res://scripts/core/starter_save.gd")
var path := "user://mvp_%s.cfg" % Time.get_ticks_usec()
var failures := 0
var count := 0
var app: Node

func _initialize() -> void:
	call_deferred("run")

func reopen() -> void:
	if is_instance_valid(app):
		app.free()
	app = START.instantiate()
	app.save_path = path
	root.add_child(app)
	app.set_physics_process(false)

func check(ok: bool, title: String) -> void:
	count += 1
	if not ok:
		printerr("FAIL ",title)
		failures += 1

func mouse(at: Vector2, button: MouseButton, pressed: bool) -> void:
	var event := InputEventMouseButton.new()
	event.position = at
	event.button_index = button
	event.pressed = pressed
	app.hud.pack._gui_input(event)

func click(at: Vector2) -> void:
	mouse(at,MOUSE_BUTTON_LEFT,true)
	mouse(at,MOUSE_BUTTON_LEFT,false)

func run() -> void:
	reopen()
	check(not app.sound.active and not app.hud.pack.visible,"box silent")
	app.open_box()
	reopen()
	check(app.stage == app.Stage.TRAY and app.placed == 0 and app.inventory,"tray restored")
	app.assemble(7)
	app.toggle_units()
	reopen()
	check(app.placed == 7 and app.stage == app.Stage.BUILD and app.n_units,"partial kit restored")
	check(app.track.pieces[6].visible and not app.track.pieces[7].visible,"only laid pieces visible")
	app.toggle_run()
	check(not app.motion.running and not app.sound.active,"no train until closure")
	app.assemble(16)
	app._physics_process(0.1)
	check(app.sound.active and app.sound.engine.playing and not app.sound.rolling.playing,"idle")
	var pack: Control = app.hud.pack
	var center: Vector2 = pack.CENTER
	var knob := Vector2.from_angle(pack.ARC_START)*50
	click(center+knob)
	check(app.motion.speed == 0 and not app.motion.running,"zero stop")
	click(center+Vector2.UP*46)
	check(app.motion.running and absf(app.motion.speed-48.25)<0.26,"dial half")
	mouse(center,MOUSE_BUTTON_LEFT,true)
	var event := InputEventMouseMotion.new()
	event.position = center
	event.relative = Vector2(0,-120)
	pack._gui_input(event)
	mouse(center,MOUSE_BUTTON_LEFT,false)
	check(app.motion.speed == 96.5,"max speed from stock")
	click(pack.REVERSE.get_center())
	check(app.motion.direction == 1,"moving reverser locked")
	click(pack.RUN.get_center())
	click(pack.REVERSE.get_center())
	check(not app.motion.running and app.motion.direction == -1 and app.motion.speed == 96.5,"stop and reverse")
	mouse(center,MOUSE_BUTTON_WHEEL_DOWN,true)
	check(app.motion.speed == 95.5 and app.motion.running,"fine tune")
	app.set_speed(36.0)
	for i in 240:
		app._physics_process(1.0/60)
	var stored := Save.read_state(path,app.route,96.5)
	check(stored.running and stored.meters < -29 and stored.meters > -32,"periodic moving save")
	check(app.sound.rolling.playing and app.sound.rolling.volume_linear>0 and not app.sound.brake.playing,"steady reverse rolling")
	click(pack.HORN.get_center())
	check(app.sound.whistle.playing,"controller horn")
	click(pack.MUTE.get_center())
	check(not app.sound.active and app.muted,"controller mute")
	app.toggle_follow()
	app.manual_save()
	var state: Dictionary = app.snapshot()
	var pose: Transform3D = app.motion.model.transform
	var phase: float = app.motion.axles[0].rotation.z
	reopen()
	check(app.snapshot() == state,"restore all fields while reversing")
	check(app.motion.model.transform.is_equal_approx(pose),"same position and heading")
	check(is_equal_approx(app.motion.axles[0].rotation.z,phase),"restore wheel rotation")
	check(app.following and app.muted and not app.sound.active,"camera and mute restored")
	app._physics_process(0.25)
	check(absf(app.motion.meters+42.5)<0.0001,"resume same speed and direction")
	app.toggle_mute()
	app.toggle_run()
	app.toggle_follow()
	app.focus = Vector3(15,0,5)
	app.zoom = 1.5
	app.changed()
	reopen()
	check(app.focus==Vector3(15,0,5) and app.zoom==1.5,"unsaved camera flushed on exit")
	check(not app.motion.running and app.sound.active,"stopped engine restored")
	app.reset()
	reopen()
	check(app.motion.meters==0 and not app.motion.running and app.motion.direction==1,"reset saved")
	app.show_tray()
	app._physics_process(0.1)
	check(not app.sound.active and not app.hud.pack.visible,"put away")
	app.free()
	var old := ConfigFile.new()
	old.set_value("kits","M1-PC",true)
	old.save(path)
	reopen()
	check(app.stage==app.Stage.DRIVE and app.placed==16 and app.motion.speed==36,"legacy kit")
	check(Save.read_state(path,app.route,96.5).has("meters"),"migration persisted")
	app.free()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	print("MVP integration ", count, " checks, failures ", failures)
	quit(1 if failures else 0)
