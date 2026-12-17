extends Node3D
## FL01: a fixed measuring circle and one moving, scaled RS-1.
const LayoutScale := preload("res://scripts/core/layout_scale.gd")
const Circle := preload("res://scripts/railway/measurement_circle.gd")
const Fixture := preload("res://scripts/railway/reference_ring.gd")
const Motion := preload("res://scripts/vehicles/motion.gd")
const Readout := preload("res://scripts/ui/scale_readout.gd")
const CATALOG := preload("res://assets/stock.json")
const SPEEDS := [8.0, 18.0, 36.0, 60.0]
const RADIUS_MM := 315.0  # Trial geometry, not the minimum radius of the vehicle.

var units := LayoutScale.new()
var circle := Circle.new(RADIUS_MM)
var motion := Motion.new()
var anchor := Node3D.new()
var fixture := Fixture.new()
var camera := Camera3D.new()
var hud := Readout.new()
var spec: Dictionary = CATALOG.data[0]
var distance_mm: float:
	get: return units.prototype_m_to_mm(motion.meters)

func _ready() -> void:
	assert(spec.id == "cnw_1066")
	add_child(fixture)
	fixture.build(circle)
	anchor.name = "Centreline"
	add_child(anchor)
	var train := (load(spec.model) as PackedScene).instantiate() as Node3D
	anchor.add_child(train)
	motion.bind(train, 0)
	setup_camera()
	add_child(hud)
	hud.setup(self)
	get_viewport().size_changed.connect(resize)
	resize()
	reset_motion()

func setup_camera() -> void:
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.near = 0.01
	camera.far = 4.0
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("ebece3")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("fffdf5")
	env.ambient_light_energy = 0.36
	camera.environment = env
	add_child(camera)
	camera.position = Vector3(0, 1.2, 0.9)
	camera.look_at(Vector3.ZERO)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-54, -32, 0)
	sun.light_energy = 0.76
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 2.5
	sun.shadow_bias = 0.018
	sun.shadow_normal_bias = 0.8
	add_child(sun)

func resize() -> void:
	var viewport := get_viewport().get_visible_rect().size
	var diameter := minf(viewport.x * 0.86, viewport.y * 0.89)
	camera.size = units.mm_to_world(2.0 * circle.radius_mm) * viewport.y / diameter
	hud.layout(viewport, diameter, -camera.basis.y.z)

func place_vehicle() -> void:
	anchor.transform = units.vehicle_transform(circle.sample_mm(distance_mm))
	hud.queue_redraw()

func reset_motion() -> void:
	motion.reset()
	motion.speed = 36.0
	motion.align_rs1(1, units.mm_to_prototype_m(circle.radius_mm))
	place_vehicle()
	hud.sync()

func _physics_process(delta: float) -> void:
	if motion.running:
		motion.tick(delta)
		place_vehicle()

func toggle_running() -> void:
	motion.running = not motion.running
	hud.sync()

func reverse_direction() -> void:
	motion.direction *= -1
	hud.sync()

func cycle_speed() -> void:
	var steps := SPEEDS.duplicate()
	steps.append(spec.max_speed_kmh)
	motion.speed = steps[(steps.find(motion.speed) + 1) % steps.size()]
	hud.sync()

func exhibit() -> void:
	get_tree().change_scene_to_file("res://scenes/main.tscn")

func _unhandled_key_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		match event.keycode:
			KEY_SPACE: toggle_running()
			KEY_F: reverse_direction()
			KEY_0: reset_motion()
			KEY_F1: exhibit()
