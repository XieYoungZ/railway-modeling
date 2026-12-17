extends Node3D
## A single stationary measuring fixture. All dimensions below are model mm.
const Units := preload("res://scripts/core/layout_scale.gd")
const Circle := preload("res://scripts/railway/measurement_circle.gd")
const HEAD_MM := 0.60
const SEGMENTS := 512
const TIE_COUNT := 512

func build(circle: Circle) -> void:
	var r := circle.radius_mm
	var half_gap := Units.N_GAUGE_MM / 2.0
	# The rail top is Y=0. Offsets describe inner and outer faces, not rail centres.
	ring("Ballast", r - 11.5, r + 11.5, -2.0, -3.4, Color("858880"), 2.6)
	ring("InsideRail", r - half_gap - HEAD_MM, r - half_gap, 0, -1.2, Color("c7c9bf"))
	ring("OutsideRail", r + half_gap, r + half_gap + HEAD_MM, 0, -1.2, Color("c7c9bf"))

	var tie := BoxMesh.new()
	tie.size = Vector3(1.6, 0.95, 17.0) / Units.MM_PER_M
	tie.material = surface(Color("614937"))
	var ties := MultiMeshInstance3D.new()
	ties.name = "Ties"
	var batch := MultiMesh.new()
	batch.transform_format = MultiMesh.TRANSFORM_3D
	batch.mesh = tie
	batch.instance_count = TIE_COUNT
	for i in TIE_COUNT:
		var p := circle.sample_mm(circle.length_mm * i / TIE_COUNT)
		p.origin.y = -1.625
		p.origin /= Units.MM_PER_M
		batch.set_instance_transform(i, p)
	ties.multimesh = batch
	add_child(ties)

	var plane := PlaneMesh.new()
	plane.size = Vector2(6, 6)
	var grid := ShaderMaterial.new()
	grid.shader = preload("res://shaders/scale_grid.gdshader")
	plane.material = grid
	var ground := MeshInstance3D.new()
	ground.name = "Datum"
	ground.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	ground.mesh = plane
	ground.position.y = Units.mm_to_world(-3.4)
	add_child(ground)

func surface(tint: Color) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = tint
	mat.roughness = 0.86
	return mat

func ring(id: String, inner: float, outer: float, top: float, bottom: float, tint: Color, bevel := 0.0) -> void:
	var mesh := ImmediateMesh.new()
	var strip := MeshInstance3D.new()
	strip.name = id
	strip.mesh = mesh
	strip.material_override = surface(tint)
	var profile := [Vector2(inner - bevel, bottom), Vector2(inner, top),
					Vector2(outer, top), Vector2(outer + bevel, bottom)]
	for face in 3:
		var edge: Vector2 = profile[face + 1] - profile[face]
		var normal := Vector2(-edge.y, edge.x).normalized()
		mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
		for i in SEGMENTS + 1:
			var radial := Basis(Vector3.UP, TAU * i / SEGMENTS).z
			for j in [face + 1, face]:
				var p: Vector2 = profile[j]
				mesh.surface_set_normal(radial * normal.x + Vector3.UP * normal.y)
				mesh.surface_add_vertex((radial * p.x + Vector3.UP * p.y) / Units.MM_PER_M)
		mesh.surface_end()
	add_child(strip)
