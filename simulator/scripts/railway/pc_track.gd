extends Node3D
## Original sectional track. The rail top is y=0. Each piece has its own
## entrance transform so the same object can sit in the tray or on the board.
const Route := preload("res://scripts/railway/starter_route.gd")
const TABLE := -0.93
var cache := {}
var pieces: Array[Node3D] = []
var wood := ShaderMaterial.new()
var ballast := ShaderMaterial.new()
var steel := finish("c5cfd1", 0.36)
var web := finish("596067", 0.3)
var concrete := finish("a9a7a2")
var clip := finish("42464a")
var deck := finish("b6b6b0")
var blue := finish("12789d")
var fringe := finish("7d8586")
var gauge: float

static func finish(hex: String, metal := 0.0) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(hex)
	mat.metallic = metal
	mat.roughness = 0.79 - metal
	return mat

func build(route: Route) -> void:
	wood.shader = preload("res://shaders/ash.gdshader")
	ballast.shader = preload("res://shaders/ballast.gdshader")
	ballast.set_shader_parameter("stone_size", 0.118)
	ballast.set_shader_parameter("base", Vector3(0.44,0.46,0.48))
	gauge = route.gauge
	block(self, Vector3(0,TABLE-2,0), Vector3(242,4,132), wood)
	block(self, Vector3(0,TABLE-4.7,0), Vector3(241,1.4,131), finish("5f392b"))
	block(self, Vector3(0,TABLE-5.9,0), Vector3(238,1,128), finish("203f38"))
	for part in route.parts:
		if not cache.has(part.code):
			cache[part.code] = segment(part)
		var piece: Node3D = cache[part.code]
		if piece.get_parent():
			piece = piece.duplicate()
		piece.name = "%02d_%s" % [pieces.size()+1, part.code]
		add_child(piece)
		piece.transform = part.pose
		pieces.append(piece)

func block(parent: Node3D, pos: Vector3, dims: Vector3, mat: Material) -> void:
	var box := BoxMesh.new()
	box.size = dims
	var item := MeshInstance3D.new()
	item.mesh = box
	item.material_override = mat
	item.position = pos
	parent.add_child(item)

func repeated(parent: Node3D, poses: Array, dims: Vector3, mat: Material) -> void:
	var box := BoxMesh.new()
	box.size = dims
	box.material = mat
	var inst := MultiMeshInstance3D.new()
	var batch := MultiMesh.new()
	batch.transform_format = MultiMesh.TRANSFORM_3D
	batch.mesh = box
	batch.instance_count = poses.size()
	for i in poses.size():
		batch.set_instance_transform(i, poses[i])
	inst.multimesh = batch
	parent.add_child(inst)

# Profile points run from -Z to +Z, with the second coordinate giving height.
func sweep(parent: Node3D, part: Dictionary, profile: Array, mat: Material, gap := 0.0) -> void:
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	surface.set_material(mat)
	surface.set_smooth_group(-1)
	var steps := ceili(part.length / part.radius * 90) if part.radius else 1
	var prev: Array[Vector3] = []
	for i in steps + 1:
		var d := lerpf(gap, part.length-gap, float(i)/steps)
		var pose := Route.local_pose(d, part.radius)
		var row: Array[Vector3] = []
		for p in profile:
			row.append(pose * Vector3(0,p.y,p.x))
		if i:
			for j in profile.size()-1:
				for point in [prev[j],row[j],row[j+1],prev[j],row[j+1],prev[j+1]]:
					surface.add_vertex(point)
		prev = row
	surface.generate_normals()
	var item := MeshInstance3D.new()
	item.mesh = surface.commit()
	parent.add_child(item)

func ramp(parent: Node3D, mid: float, side: int) -> void:
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	surface.set_material(deck)
	surface.set_smooth_group(-1)
	var a := Vector3(mid-6.4, -0.065, side*1.94)
	var b := Vector3(mid+6.4, -0.065, side*1.94)
	var c := Vector3(mid+3.9, TABLE, side*5.5)
	var d := Vector3(mid-3.9, TABLE, side*5.5)
	var base_a := Vector3(a.x, TABLE, a.z)
	var base_b := Vector3(b.x, TABLE, b.z)
	var triangles := [a,b,c,a,c,d, a,d,base_a, b,base_b,c]
	if side < 0:
		triangles.reverse()
	for point in triangles:
		surface.add_vertex(point)
	surface.generate_normals()
	var item := MeshInstance3D.new()
	item.mesh = surface.commit()
	parent.add_child(item)

func segment(part: Dictionary) -> Node3D:
	var node := Node3D.new()
	var bed := [Vector2(-2,TABLE),Vector2(-2,-0.8),Vector2(-1.39,-0.39),
		Vector2(1.39,-0.39),Vector2(2,-0.8),Vector2(2,TABLE)]
	sweep(node, part, bed, ballast, 0.034)
	var ties := []
	var plates := []
	var bolts := []
	var n := roundi(part.length / 0.64)
	for i in n:
		var pose := Route.local_pose(part.length*(i+0.5)/n, part.radius)
		ties.append(pose.translated_local(Vector3(0,-0.33,0)))
		for side in [-1.0,1.0]:
			plates.append(pose.translated_local(Vector3(0,-0.24,side*0.77)))
			for offset in [-0.134,0.134]:
				bolts.append(pose.translated_local(Vector3(0,-0.183,side*0.77+offset)))
	repeated(node,ties,Vector3(0.276,0.155,2.57),concrete)
	repeated(node,plates,Vector3(0.195,0.055,0.43),clip)
	repeated(node,bolts,Vector3(0.128,0.103,0.081),web)
	for side in [-1.0,1.0]:
		var z: float = side * (gauge*0.5 + 0.053)
		sweep(node,part,[Vector2(z-0.09,-0.22),Vector2(z-0.026,-0.18),Vector2(z-0.026,-0.04),
			Vector2(z+0.026,-0.04),Vector2(z+0.026,-0.18),Vector2(z+0.09,-0.22)],web)
		sweep(node,part,[Vector2(z-0.053,-0.062),Vector2(z-0.053,0),
			Vector2(z+0.053,0),Vector2(z+0.053,-0.062)],steel,0.009)
		block(node,Vector3(0,-0.141,z), Vector3(0.53,0.135,0.16),steel)
	# Dark transverse moulding marks the joint without changing path length.
	block(node,Vector3(0,-0.68,0),Vector3(0.075,0.55,2.83),clip)
	var mid: float = part.length/2
	if part.info.role == "rerailer":
		block(node,Vector3(mid,-0.169,0),Vector3(part.length-0.4,0.235,1.13),deck)
		for side in [-1,1]:
			block(node,Vector3(mid,-0.47,1.44*side),Vector3(part.length-0.4,0.81,1.08),concrete)
			ramp(node,mid,side)
			for i in 3:
				block(node,Vector3(mid,-0.043,side*(0.98+i*0.31)),Vector3(9.2,0.028,0.045),fringe)
	if part.info.role == "feeder":
		block(node,Vector3(mid,-0.63,2.05),Vector3(1.84,0.55,1.05),web)
		block(node,Vector3(mid,-0.665,2.82),Vector3(1.34,0.44,0.65),blue)
		for i in 2:
			block(node,Vector3(mid-0.18+i*0.36,-0.81,3.85),Vector3(0.23,0.22,1.55),[blue,deck][i])
	return node
