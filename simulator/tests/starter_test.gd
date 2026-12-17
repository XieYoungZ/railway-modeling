extends SceneTree
const STARTER := preload("res://scenes/starter.tscn")
const SAVE := "user://m1_test_%s.cfg"
var failures := 0
var max_error := 0.0
var max_height_error := 0.0
var max_yaw_step := 0.0
var max_step := 0.0
var max_border := [0.0,0.0]

func _initialize() -> void:
	call_deferred("run")

func check(ok: bool, label: String) -> void:
	if not ok:
		failures += 1
		if failures < 12:
			printerr("FAIL ",label)

func distance_to_oval(pos: Vector3, route: RefCounted) -> float:
	var dx := maxf(0,absf(pos.x) - route.straight / 2)
	return absf(Vector2(dx,pos.z).length() - route.radius)

func traverse(app: Node, direction: int) -> void:
	app.reset()
	var train: Node3D = app.motion.model
	var length: float = app.route.length
	var couplers := [app.motion.pick("Coupling_Point_A"), app.motion.pick("Coupling_Point_B")]
	var ground: Transform3D = app.track.pieces[0].global_transform
	var pose := train.transform
	var last_y := train.rotation.y
	var last_pos := train.position
	if direction < 0:
		app.reverse()
	app.toggle_run()
	app.reverse()
	check(app.motion.direction == direction,"reverse locked when moving")
	var exceeded := false
	var mixed := false
	var frames := 3200
	for i in frames:
		app._physics_process(length/10.0/frames)
		max_step = maxf(max_step,train.position.distance_to(last_pos))
		max_yaw_step = maxf(max_yaw_step,absf(angle_difference(last_y,train.rotation.y)))
		last_y = train.rotation.y
		last_pos = train.position
		for axle in app.motion.axles:
			var pos: Vector3 = axle.global_position
			max_height_error = maxf(max_height_error,absf(pos.y-0.508))
			max_error = maxf(max_error,distance_to_oval(pos,app.route))
		for end in 2:
			var coupler: Vector3 = couplers[end].global_position
			max_border[end] = maxf(max_border[end],distance_to_oval(coupler,app.route))
			if absf(coupler.x)>121 or absf(coupler.z)>66:
				exceeded = true
		if absf(train.position.x-app.route.straight/2) < 0.15 and train.position.z > 0:
			var a: float = app.solver.front.global_rotation.y
			var b: float = app.solver.back.global_rotation.y
			mixed = mixed or (absf(a)>0.08 and absf(b)<0.001)
		if i == 128:
			var before := train.transform
			var meters: float = app.motion.meters
			app.toggle_units()
			app.toggle_inventory()
			app.toggle_follow()
			check(app.motion.meters == meters and before == train.transform and app.motion.running, "UI preserves train")
			app.toggle_follow()
			app.toggle_inventory()
	app.toggle_run()
	check(mixed and not exceeded,"mixed straight/curve and coupler envelope")
	check(absf(app.motion.meters-direction*length) < 0.00001,"36 km/h timing")
	check(train.position.distance_to(pose.origin) < 0.0001 and train.basis.is_equal_approx(pose.basis),"lap seam")
	check(ground == app.track.pieces[0].global_transform,"track stays fixed")
	check(absf(angle_difference(app.motion.axles[0].rotation.z,-app.motion.meters/0.508))<0.00001,"wheel phase")
	var stop := train.transform
	app._physics_process(1)
	check(train.transform == stop, "pause")

func run() -> void:
	var file := SAVE % Time.get_ticks_usec()
	var app := STARTER.instantiate()
	app.save_path = file
	root.add_child(app)
	app.set_physics_process(false)
	var route: RefCounted = app.route
	check(app.stage == app.Stage.BOX and not app.saved,"closed")
	check(absf(route.length-534.91253948185) < 1e-6 and is_equal_approx(route.straight,109.12),"geometry")
	check(route.counts == {"S248PC":4,"S124C":1,"S62FPC":1,"R315-45PC":8,"S62PC":1,"S124PC":1},"box contents")
	app.assemble(16)
	check(app.stage == app.Stage.BOX,"cannot build before opening")
	app.open_box()
	app.open_box()
	check(app.saved and app.placed==0 and app.inventory and not app.motion.model.visible,"inventory")
	for i in 16:
		app.assemble(i)
		app.toggle_run()
		check(not app.motion.running and app.check_layout()==i,"unfinished %d" % i)
	app.assemble(16)
	check(app.stage == app.Stage.DRIVE and app.check_layout()==-1,"connected")
	for issue in ["reverse","height","shift","missing"]:
		var node: Node3D = app.track.pieces[7]
		match issue:
			"reverse": node.rotate_y(PI)
			"height": node.position.y += 0.1
			"shift": node.position.x += 0.1
			"missing": node.hide()
		app.toggle_run()
		check(not app.motion.running and app.fault==7,"reject "+issue)
		app.assemble(16)
	for d in [1,-1]:
		traverse(app,d)
	check(max_error<0.0001 and max_height_error<0.00001, "axle centreline")
	check(max_step<0.17 and max_yaw_step<0.0035,"continuous motion")
	print("M1-PC: %d pieces, %.6f m, %.6f s at 36 km/h" % [route.parts.size(),route.length,route.length/10])
	print("6400 samples +/- max axle error %.7f m height error %.7f m" % [max_error,max_height_error])
	print("max step %.6f m yaw %.6f rad coupler offsets A %.5f m B %.5f m" % [max_step,max_yaw_step,max_border[0],max_border[1]])
	check(absf(max_border[0]-0.44045) < 0.001 and absf(max_border[1]-0.46556) < 0.001, "R24 asymmetric couplers")
	app.show_tray()
	app.assemble(16)
	check(app.placed==16 and not app.motion.running and app.motion.meters==0,"rebuild")
	app.free()
	var reopen := STARTER.instantiate()
	reopen.save_path = file
	root.add_child(reopen)
	check(reopen.stage == reopen.Stage.DRIVE and reopen.saved and reopen.placed==16,"persistent kit")
	reopen.free()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(file))
	print("Starter test failures ",failures)
	quit(1 if failures else 0)
