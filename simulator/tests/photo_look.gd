extends RefCounted
## Desktop lighting study. All overrides live only as long as this test scene.
var camera: Camera3D
var key: DirectionalLight3D
var fill: DirectionalLight3D
var casters: Array[MeshInstance3D] = []

func setup(app) -> void:
	camera = app.camera
	var env := camera.environment
	var windows := Sky.new()
	var material := ShaderMaterial.new()
	material.shader = preload("res://tests/photo_studio.gdshader")
	windows.sky_material = material
	windows.process_mode = Sky.PROCESS_MODE_QUALITY
	env.sky = windows
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	env.background_color = Color("2c3537")
	env.ambient_light_color = Color("deeafa")
	env.ambient_light_energy = 0.32
	env.ambient_light_sky_contribution = 0.0
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.tonemap_exposure = 0.88
	env.tonemap_white = 5.0
	env.ssao_enabled = true
	env.ssao_radius = 1.3
	env.ssao_intensity = 3.4
	env.ssao_detail = 0.8
	env.ssao_power = 1.5
	env.ssao_light_affect = 0.22
	env.glow_enabled = true
	env.glow_intensity = 0.29
	env.glow_hdr_threshold = 1.5
	for child in app.get_children():
		if child is DirectionalLight3D:
			key = child
	key.rotation_degrees = Vector3(-38, 142, 0)
	key.light_color = Color("ffebcc")
	key.light_energy = 1.4
	key.shadow_bias = 0.075
	key.shadow_normal_bias = 1.55
	fill = DirectionalLight3D.new()
	app.add_child(fill)
	fill.light_color = Color("e8f1ff")
	fill.light_angular_distance = 3.4
	fill.shadow_normal_bias = 1.9
	fill.shadow_bias = .14
	fill.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	fill.directional_shadow_max_distance = 50.0
	fill.shadow_opacity = .68
	var track = app.track
	track.wood.shader = preload("res://tests/photo_oak.gdshader")
	track.ballast.shader = preload("res://tests/photo_gravel.gdshader")
	track.ballast.set_shader_parameter("stone_size", .075)
	track.steel.metallic = .83
	track.steel.roughness = .32
	track.web.albedo_color = Color("5b514b")
	track.web.metallic = .55
	track.web.roughness = .44
	track.concrete.albedo_color = Color("b7afa2")
	track.clip.albedo_color = Color("4b4541")
	stock_materials(app.motion.model)
	window_shadows(app)

func stock_materials(train: Node3D) -> void:
	var glass := StandardMaterial3D.new()
	glass.albedo_color = Color("274350")
	glass.metallic = .52
	glass.roughness = .2
	glass.metallic_specular = .55
	var headlight := StandardMaterial3D.new()
	headlight.emission_enabled = true
	headlight.emission = Color("ffde9a")
	headlight.emission_energy_multiplier = 6.0
	for mesh: MeshInstance3D in train.find_children("*", "MeshInstance3D", true, false):
		for index in mesh.mesh.get_surface_count():
			var mat := mesh.get_active_material(index)
			if mat and mat.resource_name.begins_with("Glass"):
				mesh.set_surface_override_material(index, glass)
			elif mat and mat.resource_name.begins_with("LampA"):
				mesh.set_surface_override_material(index, headlight)

func light_view(view: String, focus: bool) -> void:
	var wide := view in ["yard", "ride"]
	var scenic := view in ["curve", "detail", "low"]
	camera.environment.background_mode = Environment.BG_SKY if scenic else Environment.BG_COLOR
	for caster in casters:
		caster.visible = scenic
	fill.shadow_enabled = not wide
	fill.rotation_degrees = Vector3(-26, 7, 0)
	fill.light_energy = 0.55
	key.light_angular_distance = 2.7 if scenic else 1.7
	key.directional_shadow_max_distance = 565.0 if wide else 64.0
	key.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS if wide else DirectionalLight3D.SHADOW_ORTHOGONAL
	camera.attributes = null
	if focus and scenic:
		var close := view == "detail"
		var lens := CameraAttributesPractical.new()
		lens.dof_blur_far_enabled = true
		lens.dof_blur_far_distance = 15.0 if close else 30.0
		lens.dof_blur_far_transition = 10.0 if close else 20.0
		lens.dof_blur_near_enabled = true
		lens.dof_blur_near_distance = 11.6 if close else 21.0
		lens.dof_blur_near_transition = 3.0 if close else 5.5
		lens.dof_blur_amount = .105 if close else .135
		if view == "low":
			lens.dof_blur_far_distance = 16.9
			lens.dof_blur_far_transition = 14.0
			lens.dof_blur_near_distance = 13.7
			lens.dof_blur_near_transition = 4.0
			lens.dof_blur_amount = .205
		camera.attributes = lens

func window_shadows(app: Node3D) -> void:
	# Cast the diffuse shadows of window mullions from outside the shot.
	var towards := key.global_basis.z
	var offset := towards * (104.0 / towards.y)
	for pitch in [21.0, 48.0, 81.0]:
		var caster := MeshInstance3D.new()
		var box := BoxMesh.new()
		box.size = Vector3(6.0, 1.0, 500.0)
		caster.mesh = box
		caster.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
		caster.rotation.y = 0.32
		caster.position = offset + caster.basis.x * pitch
		app.add_child(caster)
		casters.append(caster)
