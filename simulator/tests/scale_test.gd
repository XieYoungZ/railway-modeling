extends SceneTree
## FL01. Expected values below are independently calculated for the trial fixture.
const Units := preload("res://scripts/core/layout_scale.gd")
const Circle := preload("res://scripts/railway/measurement_circle.gd")
const PERIOD_S := 31.667253948185
const LAP_MM := 1979.20337176157
var errors := 0
var shots := OS.get_environment("RAIL_SHOTS")

func _initialize() -> void:
	call_deferred("run")

func check(ok: bool, label: String) -> void:
	if not ok:
		errors += 1
		if errors <= 8:
			push_error(label)

func shot(label: String) -> void:
	if not shots.is_empty() and DisplayServer.get_name() != "headless":
		await RenderingServer.frame_post_draw
		check(root.get_texture().get_image().save_png(shots.path_join(label + ".png")) == OK, "save screenshot")

func conversions() -> void:
	var us := Units.new()
	var other := Units.new(150.0)
	check(absf(us.prototype_m_to_mm(16.75765) - 104.7353125) < 1e-8, "RS-1 span")
	check(absf(us.mm_to_prototype_m(315) - 50.4) < 1e-9, "trial radius")
	check(absf(us.prototype_m_to_mm(1.435) - 8.96875) < 1e-8, "prototype gauge")
	check(Units.N_GAUGE_MM == 9.0, "nominal gauge")
	check(absf(other.mm_to_prototype_m(315) - 47.25) < 1e-9, "independent scale")
	check(absf(us.speed_mm_s(-36) + 62.5) < 1e-9, "signed speed")
	check(is_inf(us.travel_seconds(315, 0)) and us.travel_seconds(0, 0) == 0, "stationary")
	for value in [-1200.0, 0.0, 9.0, 315.0, 750.0, 1200.0]:
		check(absf(us.prototype_m_to_mm(us.mm_to_prototype_m(value)) - value) < 1e-9, "round trip")
		check(absf(Units.world_to_mm(Units.mm_to_world(value)) - value) < 1e-9, "world units")
	var ring := Circle.new(315)
	check(absf(ring.length_mm - LAP_MM) < 1e-8, "circumference")
	check(absf(us.mm_to_prototype_m(ring.length_mm) - 316.67253948) < 1e-7, "prototype lap")
	check(absf(us.travel_seconds(ring.length_mm, -36) - PERIOD_S) < 1e-8, "theoretical time")
	for s in [-0.25, 0.0, 0.125, 0.5]:
		var ref := ring.sample_mm(s * LAP_MM)
		var long_run := ring.sample_mm((s + 100000) * LAP_MM)
		check(long_run.origin.distance_to(ref.origin) < 0.001, "long-running position")
		check(absf(ref.basis.x.dot(ref.basis.z)) < 1e-6 and ref.basis.is_conformal(), "heading")
	print("FL01: 1:160 | 315 mm = 50.4 m | 1979.203372 mm per lap | 36 km/h = 62.5 mm/s")

func dimensions(app: Node) -> void:
	var a: Vector3 = app.motion.pick("Coupling_Point_A").global_position
	var b: Vector3 = app.motion.pick("Coupling_Point_B").global_position
	var span := Units.world_to_mm(a.distance_to(b))
	check(absf(span - 104.7353125) < 0.001, "world couplers")
	check(absf(Units.world_to_mm(a.y) - 5.5) < 0.001, "coupler height")
	for wheel in app.motion.axles:
		var pos: Vector3 = wheel.global_position
		check(absf(Vector2(pos.x,pos.z).length() - 0.315) < 0.000001, "axle centreline")
		check(absf(pos.y - 0.003175) < 0.000001, "axle height")
	# Measure the generated rail top vertices rather than the declared gauge.
	var inner: PackedVector3Array = app.fixture.get_node("InsideRail").mesh.surface_get_arrays(1)[Mesh.ARRAY_VERTEX]
	var outer: PackedVector3Array = app.fixture.get_node("OutsideRail").mesh.surface_get_arrays(1)[Mesh.ARRAY_VERTEX]
	var gap := Units.world_to_mm(minf(outer[0].z, outer[1].z) - maxf(inner[0].z, inner[1].z))
	check(absf(gap - 9) < 0.001, "measured rail gap")
	print("GLB coupler span %.6f mm | measured gauge %.6f mm" % [span, gap])

func measure_laps(app: Node, direction: int, hz: int) -> void:
	app.reset_motion()
	if direction < 0:
		app.hud.direction.pressed.emit()
	app.hud.play.pressed.emit()
	var dt := 1.0 / hz
	var last_x := 0.0
	var crossings := 0
	var peak_error := 0.0
	var first_crossing := 0.0
	var rail: Node3D = app.fixture.get_node("InsideRail")
	var ties: Node3D = app.fixture.get_node("Ties")
	var base: Node3D = app.fixture.get_node("Datum")
	var before := [rail.global_transform, ties.global_transform, base.global_transform, app.camera.global_transform]
	# Observe the world-space +Z crossing, not the wrapped distance or a lap counter.
	for step in ceili(3 * PERIOD_S * hz) + 1:
		app._physics_process(dt)
		var p: Vector3 = app.anchor.global_position
		var x := p.x * direction
		if last_x < 0 and x >= 0 and p.z > 0:
			crossings += 1
			var at := (step + (-last_x / (x - last_x))) * dt
			if crossings == 1:
				first_crossing = at
			peak_error = maxf(peak_error, absf(at - crossings * PERIOD_S))
			var wheel: Node3D = app.motion.axles[0]
			var expected := -direction * 10.0 * (step + 1) * dt / 0.508
			check(absf(angle_difference(wheel.rotation.z, expected)) < 0.00001, "wheel phase at seam")
		last_x = x
	check(crossings == 3 and peak_error < 0.00001, "three timed laps")
	check(absf(app.motion.meters - direction * 10.0 * (ceili(3 * PERIOD_S * hz) + 1) * dt) < 1e-7, "signed odometer")
	check(before == [rail.global_transform, ties.global_transform, base.global_transform, app.camera.global_transform], "stationary reference")
	print("%+d at %d Hz | %d laps | first %.7f s | peak error %.9f s" % [direction, hz, crossings, first_crossing, peak_error])

func run() -> void:
	conversions()
	change_scene_to_file("res://scenes/main.tscn")
	await scene_changed
	current_scene.hud.calibration.pressed.emit()
	await scene_changed
	var app := current_scene
	app.set_physics_process(false)
	dimensions(app)
	app.hud.play.pressed.emit()
	var expected := [Vector3.BACK, Vector3.RIGHT, Vector3.FORWARD, Vector3.LEFT, Vector3.BACK]
	for i in expected.size():
		if i > 0:
			app._physics_process(PERIOD_S * 0.25)
		check(app.anchor.position.distance_to(expected[i] * 0.315) < 1e-6, "cardinal position")
		check(app.anchor.basis.x.normalized().distance_to(Vector3.UP.cross(expected[i])) < 1e-6, "A-end heading")
		await shot("fl01_%d" % i)
	var before: Transform3D = app.anchor.transform
	check(absf(app.units.world_to_mm(before.origin.z) - 315.0) < 0.001, "one lap returns to datum")
	app.hud.play.pressed.emit()
	app._physics_process(10)
	app.hud.direction.pressed.emit()
	app.hud.speed.pressed.emit()
	check(before == app.anchor.transform and app.motion.speed == 60, "pause and retune")
	app.hud.play.pressed.emit()
	app._physics_process(0.96)
	check(absf(app.distance_mm - (LAP_MM - 100)) < 0.0001, "live speed and reverse")
	app.reset_motion()
	check(not app.motion.running and app.motion.meters == 0 and app.motion.direction == 1, "reset")
	var speeds := [60.0, 96.5, 8.0, 18.0, 36.0]
	for target in speeds:
		app.hud.speed.pressed.emit()
		check(app.motion.speed == target and not app.motion.running, "speed cycle")
	for hz in [30, 60, 120]:
		for direction in [1, -1]:
			measure_laps(app, direction, hz)
	app.hud.back.pressed.emit()
	await scene_changed
	check(current_scene.current == 0 and not current_scene.motion.running, "return to GD04")
	print("FL01 checks, failures ", errors)
	quit(1 if errors else 0)
