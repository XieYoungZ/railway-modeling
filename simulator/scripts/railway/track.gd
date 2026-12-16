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
	ballast.shader = preload("res://shaders/ballast.gdshader")
	box("Ballast", Vector3(LENGTH, 0.19, 3.16), Vector3(0, -0.39, 0), ballast)
	for side in [-1, 1]:
		var bank := box("Shoulder", Vector3(LENGTH, 0.08, 0.48), Vector3(0,-0.435,side*1.775), ballast)
		bank.rotation.x = side * 0.46
	var floor_mat := ShaderMaterial.new()
	floor_mat.shader = preload("res://shaders/floor.gdshader")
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

	for i in positions.size():
		mm.set_instance_transform(i, Transform3D(Basis(), positions[i]))
		if tint:
			mm.set_instance_color(i, Color("49392f"))
	node.multimesh = mm
	add_child(node)

# The camera travels with the vehicle. Rebuild the continuous rail profiles
# when curvature changes, then move the three sleeper batches by an arc offset.
var originals := {}
var batches := {}
var k := 0.0

func arc(s: float) -> Transform3D:
	if k == 0:
		return Transform3D(Basis(), Vector3(s,0,0))
	var a := k*s
	return Transform3D(Basis(Vector3.UP,a),Vector3(sin(a)/k,0,-2.0*pow(sin(a/2),2)/k))

func set_curve(curvature: float, meters: float) -> void:
	if curvature == k:
		scroll(meters)
		return
	k = curvature
	for node in get_children():
		if node is MultiMeshInstance3D:
			var mm: MultiMesh = node.multimesh
			if not batches.has(node):
				var transforms: Array[Transform3D] = []
				for i in mm.instance_count:
					transforms.append(mm.get_instance_transform(i))
				batches[node] = transforms
			for i in mm.instance_count:
				var p: Vector3 = batches[node][i].origin
				mm.set_instance_transform(i, arc(p.x).translated_local(Vector3(0,p.y,p.z)))
		elif node.name == "Floor":
			node.mesh.material.set_shader_parameter("curve", k)
		else:
			bend(node)
	scroll(meters)

func bend(node: MeshInstance3D) -> void:
	if not originals.has(node):
		originals[node] = node.mesh
	var box_mesh: BoxMesh = originals[node]
	if k == 0:
		node.mesh = box_mesh
		return
	box_mesh.subdivide_width = 215
	var arrays := box_mesh.get_mesh_arrays()
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
	var inv := node.transform.affine_inverse()
	for i in points.size():
		var p := node.transform * points[i]
		var t := arc(p.x)
		points[i] = inv * (t * Vector3(0,p.y,p.z))
		normals[i] = inv.basis * t.basis * node.basis * normals[i]
	arrays[Mesh.ARRAY_VERTEX] = points
	arrays[Mesh.ARRAY_NORMAL] = normals
	var result := ArrayMesh.new()
	result.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	result.surface_set_material(0,box_mesh.material)
	node.mesh = result

func scroll(meters: float) -> void:
	var shift := arc(-fposmod(meters + 0.302, 0.604) + 0.302)
	for batch_node in [get_node("Ties"),get_node("Plates"),get_node("Spikes")]:
		batch_node.transform = shift
