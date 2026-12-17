extends Node3D
## Original sectional track. The rail top is y=0. Each piece has its own
## entrance transform so the same object can sit in the tray or on the board.
const Route := preload("res://scripts/railway/starter_route.gd")
const Boards := preload("res://scripts/construction/baseboards.gd")
const TABLE := -0.93
var _grid := {}
var _boards: Node3D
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

func set_ground(id: String) -> void:
	wood.set_shader_parameter("terrain",{"maple":0,"grass":1,"desert":2}[id])

func build(route: Route) -> void:
	wood.shader = preload("res://shaders/ash.gdshader")
	ballast.shader = preload("res://shaders/ballast.gdshader")
	ballast.set_shader_parameter("stone_size", 0.118)
	ballast.set_shader_parameter("base", Vector3(0.44,0.46,0.48))
	gauge = route.gauge
	set_boards(Boards.ORIGIN)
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

# A shared top has no overlapping side faces at joints. Only the two lower
# trim layers are individual, inset modules. Rail nodes never move with them.
func set_boards(grid: Dictionary) -> void:
	if _grid == grid or grid.is_empty():
		return
	_grid = grid.duplicate()
	if _boards:
		_boards.free()
	_boards = Node3D.new()
	_boards.name = "Baseboards"
	add_child(_boards)
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	surface.set_material(wood)
	surface.set_smooth_group(-1)
	var trim := []
	var feet := []
	for cell: Vector2i in grid:
		_slab(surface,cell)
		var centre := Boards.rect(cell).get_center()
		trim.append(Transform3D(Basis.IDENTITY,Vector3(centre.x,TABLE-4.7,centre.y)))
		feet.append(Transform3D(Basis.IDENTITY,Vector3(centre.x,TABLE-5.9,centre.y)))
	surface.generate_normals()
	var top := MeshInstance3D.new()
	top.mesh = surface.commit()
	_boards.add_child(top)
	repeated(_boards,trim,Vector3(Boards.SIZE.x-1,1.4,Boards.SIZE.y-1),finish("5f392b"))
	repeated(_boards,feet,Vector3(Boards.SIZE.x-4,1,Boards.SIZE.y-4),finish("203f38"))

func _slab(surface: SurfaceTool, cell: Vector2i) -> void:
	var rect := Boards.rect(cell)
	var a := Vector3(rect.position.x,TABLE,rect.position.y)
	var b := Vector3(rect.end.x,TABLE,rect.position.y)
	var c := Vector3(rect.end.x,TABLE,rect.end.y)
	var d := Vector3(rect.position.x,TABLE,rect.end.y)
	var down := Vector3.DOWN*4
	var north := _grid.has(cell+Vector2i.UP)
	var east := _grid.has(cell+Vector2i.RIGHT)
	var south := _grid.has(cell+Vector2i.DOWN)
	var west := _grid.has(cell+Vector2i.LEFT)
	# Interpolate the four distances to shared edges for the wood finish.
	# An exterior edge receives a constant neutral distance instead.
	const FAR := 256.0
	for p: Vector3 in [a,b,c,a,c,d]:
		surface.set_uv(Vector2(p.x-a.x if west else FAR,p.z-a.z if north else FAR))
		surface.set_uv2(Vector2(c.x-p.x if east else FAR,c.z-p.z if south else FAR))
		# Interpolated distance to each exterior edge. Joined edges contribute
		# a constant one, leaving a continuous mat across adjacent slabs.
		surface.set_color(Color(1 if west or p.x==c.x else 0,1 if north or p.z==c.z else 0,
			1 if east or p.x==a.x else 0,1 if south or p.z==a.z else 0))
		surface.add_vertex(p)
	surface.set_color(Color(0,0,0,0))
	surface.set_uv(Vector2.ONE*FAR)
	surface.set_uv2(Vector2.ONE*FAR)
	for p: Vector3 in [d,c,b,d,b,a]:
		surface.add_vertex(p+down)
	var corners := [a,b,c,d]
	var joined := [north,east,south,west]
	for i in 4:
		if joined[i]:
			continue
		var u: Vector3 = corners[i]
		var v: Vector3 = corners[(i+1)%4]
		for p: Vector3 in [v,u,u+down,v,u+down,v+down]:
			surface.add_vertex(p)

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
