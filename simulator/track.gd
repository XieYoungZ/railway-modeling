extends Node3D
## Rail head is Y=0. Gauge measures the gap between inner faces, in metres.
const GAUGE := 1.435
const HEAD := 0.07
const LENGTH := 54.0

func _ready() -> void:
	var steel := material("b1b8b7", 0.68, 0.29)
	var web := material("72594a", 0.38, 0.74)
	var iron := material("4a413b", 0.46, 0.63)
	var wood := material("ffffff", 0.0, 0.94)
	wood.vertex_color_use_as_albedo = true
	var ties: Array[Vector3] = []
	var plates: Array[Vector3] = []
	var spikes: Array[Vector3] = []
	for side in [-1, 1]:
		var z: float = side * (GAUGE + HEAD) / 2.0
		box("RailHead", Vector3(LENGTH, 0.05, HEAD), Vector3(0, -0.025, z), steel)
		box("RailWeb", Vector3(LENGTH, 0.105, 0.021), Vector3(0, -0.1025, z), web)
		box("RailFoot", Vector3(LENGTH, 0.024, 0.148), Vector3(0, -0.167, z), web)
		for i in range(-44, 45):
			var x := i * 0.604
			plates.append(Vector3(x, -0.188, z))
			for offset in [-0.09, 0.09]:
				spikes.append(Vector3(x, -0.162, z + offset))
	for i in range(-44, 45):
		ties.append(Vector3(i * 0.604, -0.272, 0))
	batch("Ties", Vector3(0.242, 0.15, 2.67), ties, wood, true)
	batch("Plates", Vector3(0.21, 0.018, 0.31), plates, iron)
	batch("Spikes", Vector3(0.044, 0.042, 0.05), spikes, iron)

	# Low ballast shoulder and a studio floor extending beyond the camera far plane.
	var ballast := ShaderMaterial.new()
	ballast.shader = preload("res://ballast.gdshader")
	box("Ballast", Vector3(LENGTH, 0.19, 3.16), Vector3(0, -0.39, 0), ballast)
	for side in [-1, 1]:
		var bank := box("Shoulder", Vector3(LENGTH, 0.08, 0.48), Vector3(0,-0.435,side*1.775), ballast)
		bank.rotation.x = side * 0.46
	var floor_mat := ShaderMaterial.new()
	floor_mat.shader = preload("res://floor.gdshader")
	var floor_mesh := box("Floor", Vector3(420, 0.1, 420), Vector3(0,-0.535,0), floor_mat)
	floor_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func material(hex: String, metal: float, rough: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(hex)
	m.metallic = metal
	m.roughness = rough
	return m

func box(id: String, size: Vector3, pos: Vector3, mat: Material) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.name = id
	var mesh := BoxMesh.new()
	mesh.size = size
	mesh.material = mat
	node.mesh = mesh
	node.position = pos
	add_child(node, true)
	return node

func batch(id: String, size: Vector3, positions: Array[Vector3], mat: Material, tint := false) -> void:
	var node := MultiMeshInstance3D.new()
	node.name = id
	var mesh := BoxMesh.new()
	mesh.size = size
	mesh.material = mat
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = tint
	mm.mesh = mesh
	mm.instance_count = positions.size()
	var rng := RandomNumberGenerator.new()
	rng.seed = 1066
	for i in positions.size():
		mm.set_instance_transform(i, Transform3D(Basis(), positions[i]))
		if tint:
			mm.set_instance_color(i, Color("5e493b").lerp(Color("302a28"), rng.randf()))
	node.multimesh = mm
	add_child(node)
