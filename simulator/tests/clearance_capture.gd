extends SceneTree
## FL06. Read the actual imported meshes and the M1 solver. No save or rig edits
## persist. tools/check_clearance.py consumes the files in a temporary folder.
const STARTER := preload("res://scenes/starter.tscn")
var stream: FileAccess
var meshes := []

func _initialize() -> void:
	call_deferred("capture")

func store_mesh(node: MeshInstance3D, path: String) -> void:
	var vertices: PackedVector3Array = node.global_transform * node.mesh.get_faces()
	meshes.append([path,vertices.size()])
	stream.store_buffer(vertices.to_byte_array())

func visit(root: Node, path: String) -> void:
	for child in root.get_children():
		var label := path+"/"+str(child.name)
		if child is MeshInstance3D:
			store_mesh(child,label)
		visit(child,label)

func planar(node: Node3D) -> Array:
	var t := node.global_transform
	return [t.origin.x,t.origin.z,t.basis.x.x,t.basis.x.z,t.basis.z.x,t.basis.z.z]

func capture() -> void:
	var dest := OS.get_environment("FL06_OUTPUT")
	if not DirAccess.dir_exists_absolute(dest) or dest.is_empty():
		printerr("Run via tools/check_clearance.py")
		quit(2)
		return
	var app := STARTER.instantiate()
	app.save_path = dest.path_join("test.cfg")
	root.add_child(app)
	app.set_physics_process(false)
	app.open_box()
	app.assemble(app.route.parts.size())
	if app.stage != app.Stage.DRIVE or app.check_layout() != -1:
		quit(1)
		return
	var route: RefCounted = app.route
	var rig: RefCounted = app.motion
	var body: Node3D = rig.model
	rig.reset()
	body.transform = Transform3D.IDENTITY
	stream = FileAccess.open(dest.path_join("faces.bin"),FileAccess.WRITE)
	visit(body, "vehicle")
	var joints := {}
	for name in ["FrameA","FrameB","Coupling_Point_A","Coupling_Point_B",
			"Wheelset_A1","Wheelset_A2","Wheelset_B1","Wheelset_B2"]:
		var point: Vector3 = rig.pick(name).global_position
		joints[name] = [point.x,point.y,point.z]
	for child in app.track.get_children():
		if child is MeshInstance3D and child.material_override == app.track.wood:
			store_mesh(child,"table")
	for piece in app.track.pieces:
		for rail in piece.get_children():
			if rail is MeshInstance3D and rail.mesh.surface_get_material(0) == app.track.steel:
				store_mesh(rail,"rail/"+str(piece.name))
	stream.close()
	var meta := FileAccess.open(dest.path_join("scene.json"),FileAccess.WRITE)
	meta.store_string(JSON.stringify({"meshes":meshes,"joints":joints,
		"length":route.length,"straight":route.straight,"radius":route.radius,
		"gauge":route.gauge,"version":Engine.get_version_info().string}, "", true, true))
	meta.close()

	# Include exact joints, dense approaches and both signs of accumulated travel.
	var stations := []
	for part in route.parts:
		var n := ceili(part.length/0.1)
		for j in n:
			stations.append(part.start + part.length*j/n)
	var half: float = route.length*0.5
	for seam in [0.0,route.straight,half,half+route.straight]:
		for j in range(-400,401):
			stations.append(fposmod(seam+j*0.025,route.length))
	stations.sort()
	stream = FileAccess.open(dest.path_join("poses.bin"),FileAccess.WRITE)
	for direction in [1,-1]:
		for station in stations:
			var s: float = station*direction
			app.solver.place(s)
			var values := [s,app.solver.front.rotation.y,app.solver.back.rotation.y]
			for node in [body,app.solver.front,app.solver.back]:
				values.append_array(planar(node))
			stream.store_buffer(PackedFloat64Array(values).to_byte_array())
	stream.close()
	app.free()
	quit()
