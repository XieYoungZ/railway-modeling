extends Node3D

const CATALOG := preload("res://assets/stock.json")
var stock: Array = CATALOG.data
const Track := preload("res://scripts/railway/track.gd")
const Hud := preload("res://scripts/ui/hud.gd")
const FOV := 33.0
var camera := Camera3D.new()
var sun := DirectionalLight3D.new()
var environment := Environment.new()
var hud := Hud.new()
var train: Node3D
var current := -1
var preset := 0
var span: float
var warm := false
var focus := Vector3.ZERO
var yaw := 0.0
var pitch := 0.0
var distance := 0.0
var fingers := {}
var stage := Track.new()
var motion := preload("res://scripts/vehicles/motion.gd").new()

func _ready() -> void:
	stage.name = "Track"
	add_child(stage)
	environment.background_mode = Environment.BG_COLOR
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	var sky := Sky.new()
	var sky_mat := ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = Color("d4e3ed")
	sky_mat.sky_horizon_color = Color("fff3e2")
	sky_mat.ground_horizon_color = Color("eee8d9")
	sky_mat.ground_bottom_color = Color("655f57")
	sky_mat.sky_energy_multiplier = 0.5
	sky_mat.ground_energy_multiplier = 0.5
	sky.sky_material = sky_mat
	environment.sky = sky
	var world := WorldEnvironment.new()
	world.environment = environment
	add_child(world)
	sun.shadow_enabled = true
	sun.shadow_bias = 0.018
	sun.shadow_normal_bias = 0.65
	sun.directional_shadow_max_distance = 78
	sun.directional_shadow_blend_splits = true
	add_child(sun)
	set_light(false)
	camera.fov = FOV
	camera.near = 0.035
	camera.far = 140
	add_child(camera)
	add_child(hud)
	hud.setup(self)
	get_viewport().size_changed.connect(resize)
	select_train(0)
	resize()

func set_light(golden: bool) -> void:
	warm = golden
	environment.background_color = Color("f3e4cc" if warm else "e0e2e3")
	var floor_node := stage.get_node("Floor") as MeshInstance3D
	floor_node.mesh.material.set_shader_parameter("tint", environment.background_color)
	environment.ambient_light_color = Color("cdd3e0" if warm else "e2e8f1")
	environment.ambient_light_energy = 0.30 if warm else 0.38
	sun.light_color = Color("ffcd91" if warm else "fff6e9")
	sun.light_energy = 1.12 if warm else 0.78
	sun.rotation_degrees = Vector3(-24, -43, 0) if warm else Vector3(-49, 36, 0)
	if train:
		hud.sync()

func select_train(index: int) -> void:
	if current == index:
		return
	if train:
		remove_child(train)
		train.queue_free()
	current = index
	train = (load(stock[index].model) as PackedScene).instantiate()
	add_child(train)
	var a: Node3D = train.find_child("Coupling_Point_A", true, false)
	var b: Node3D = train.find_child("Coupling_Point_B", true, false)
	span = a.global_position.x - b.global_position.x
	# Both stock shaders keep the original GLB albedo and PBR maps.
	for node in train.find_children("*", "MeshInstance3D", true, false):
		for i in node.mesh.get_surface_count():
			var m: Material = node.get_active_material(i)
			if m is BaseMaterial3D and m.resource_name == "Glass • smoke blue":
				# R24 omits this baseColorFactor, so the GLB fallback would be solid white.
				var glass := m.duplicate() as BaseMaterial3D
				glass.albedo_color = Color("233a43")
				node.set_surface_override_material(i, glass)
			if m is BaseMaterial3D and m.albedo_texture:
				m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	motion.bind(train,index)
	stage.set_curve(0,0)
	view(maxi(0, preset))
	print("Loaded ",train.name,"  span=",span," m")

func resize() -> void:
	hud.layout(get_viewport().get_visible_rect().size)
	if preset >= 0:
		view(preset)

func view(id: int) -> void:
	preset = id
	var screen := get_viewport().get_visible_rect().size
	var ratio := screen.aspect()
	var height := 4.7 if current == 1 else 4.1
	focus = Vector3(0, height * 0.45, 0)
	var width := span
	match id:
		0:
			yaw = 0.72
			pitch = 0.245
			width *= 0.93
			height += span * 0.16
			if current == 1:
				focus.y += 0.42
			focus.x = span * 0.082
		1:
			yaw = 0
			pitch = 0.047
		2:
			yaw = PI / 2
			pitch = 0.045
			focus.x = span * 0.5
			width = 4.1
		3:
			yaw = 0
			pitch = PI * 0.5 - 0.001
			height = 3.5
		5:
			focus = motion.axles[0].global_position
			yaw = 0.19
			pitch = 0.085
			width = 4.6
			height = 2.2
		4:
			focus = train.find_child("Coupling_Point_A",true,false).global_position
			yaw = 0.94
			pitch = 0.22
			width = 2.45
			height = 1.7
	var fit := maxf(width / (ratio * 0.83), height / 0.60)
	distance = fit / (2.0 * tan(deg_to_rad(FOV * 0.5)))
	update_camera()
	hud.sync()

func update_camera() -> void:
	var offset := Vector3(sin(yaw)*cos(pitch), sin(pitch), cos(yaw)*cos(pitch))
	camera.far = maxf(140, distance + 90)
	camera.position = focus + offset * distance
	camera.position.y = maxf(0.05, camera.position.y)
	camera.look_at(focus)

func adjust(delta: Vector2, zoom: float, pan: bool) -> void:
	if preset != -1:
		preset = -1
		hud.sync()
	if pan:
		var scale_px := distance * 2.0 * tan(deg_to_rad(FOV * 0.5)) / get_viewport().get_visible_rect().size.y
		focus += (camera.basis.y * delta.y - camera.basis.x * delta.x) * scale_px
		focus = focus.clamp(Vector3(-span*0.6,0, -4), Vector3(span*0.6,7,4))
	else:
		yaw -= delta.x * 0.007
		pitch = clampf(pitch + delta.y * 0.007, -0.1, PI*0.5-0.001)
	distance = clampf(distance * zoom, 0.65, 190)
	update_camera()

func _input(e: InputEvent) -> void:
	# Release a tracked finger even when the gesture ends over a button.
	if e is InputEventScreenTouch and not e.pressed:
		fingers.erase(e.index)

func _unhandled_input(e: InputEvent) -> void:
	if e is InputEventMouse and e.device == InputEvent.DEVICE_ID_EMULATION:
		return
	if e is InputEventKey and e.pressed and not e.echo:
		match e.keycode:
			KEY_1, KEY_2: select_train(e.keycode - KEY_1)
			KEY_F1: scale_check()
			KEY_M: get_tree().change_scene_to_file("res://scenes/workshop.tscn")
			KEY_R: view(0)
			KEY_SPACE: hud.toggle_running()
			KEY_F: hud.reverse_direction()
			KEY_0: reset_motion()
			KEY_L: set_light(not warm)
			KEY_H: hud.visible = not hud.visible
			KEY_ESCAPE: hud.visible = true
	elif e is InputEventMouseButton and e.pressed:
		if e.double_click and e.button_index == MOUSE_BUTTON_LEFT:
			view(0)
		if e.button_index in [MOUSE_BUTTON_WHEEL_DOWN, MOUSE_BUTTON_WHEEL_UP]:
			adjust(Vector2.ZERO, pow(1.13, e.factor if e.button_index == MOUSE_BUTTON_WHEEL_DOWN else -e.factor), false)
	elif e is InputEventMouseMotion and e.button_mask:
		adjust(e.relative, 1.0, (e.button_mask & (MOUSE_BUTTON_MASK_MIDDLE | MOUSE_BUTTON_MASK_RIGHT)) != 0)
	elif e is InputEventScreenTouch:
		if e.pressed:
			fingers[e.index] = e.position
	elif e is InputEventScreenDrag and fingers.has(e.index):
		var old: Vector2 = fingers[e.index]
		fingers[e.index] = e.position
		if fingers.size() == 1:
			adjust(e.relative, 1.0, false)
		elif fingers.size() == 2:
			var ids := fingers.keys()
			var other: Vector2 = fingers[ids[1] if ids[0]==e.index else ids[0]]
			adjust(e.relative*0.5, maxf(1,old.distance_to(other))/maxf(1,e.position.distance_to(other)),true)

func _physics_process(delta: float) -> void:
	if not train:
		return
	motion.tick(delta)
	if motion.running:
		stage.scroll(motion.meters)

func set_curve(side: int) -> void:
	motion.steer(side)
	stage.set_curve(side / motion.RADIUS, motion.meters)
	if preset == 4 or preset == 5:
		view(preset)
	hud.sync()

func reset_motion() -> void:
	motion.reset()
	stage.set_curve(0,0)
	view(0)

func scale_check() -> void:
	get_tree().change_scene_to_file("res://scenes/scale_check.tscn")
