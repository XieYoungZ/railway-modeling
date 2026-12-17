extends RefCounted
## The mouse selects a socket in screen space. After that choice the pose is
## a rigid transform, with the exact same acceptance test used on load.
const Layout := preload("res://scripts/construction/layout.gd")
const Route := preload("res://scripts/railway/starter_route.gd")
const PICK_PX := 19.0

static func geometry(code: String) -> Dictionary:
	var info: Dictionary = Route.DATA.data.pieces[code]
	var r: float = info.get("radius_m",0.0)
	var span: float = r*deg_to_rad(info.angle_deg) if r else info.length_m
	return {"tip":Route.local_pose(span,r),"middle":Route.local_pose(span/2,r)}

# While moving a piece, its former neighbours expose their occupied sockets.
# The original board remains intact until the command is accepted.
static func sockets(path: Dictionary, moving: String) -> Array:
	if moving.is_empty():
		return path.open_ports
	var result: Array = path.open_ports.filter(func(p): return p[0] != moving)
	result.append_array(path.mates[moving].values())
	return result

static func aim(path: Dictionary, ports: Array, camera: Camera3D, screen: Vector2, scale: float) -> Array:
	var best := PICK_PX * scale
	var found := []
	for pair in ports:
		var frame := Layout.outward(path.by_id[pair[0]],pair[1])
		var d := camera.unproject_position(frame.origin).distance_to(screen)
		if d < best:
			best = d
			found = pair
	return found

static func free_frame(shape: Dictionary, centre: Vector3, heading: float, flip: bool) -> Transform3D:
	# Pivot at half arc length. Changing the active end mirrors the bend
	# around the intended tangent without deforming or scaling the piece.
	var axis := Transform3D(Basis(Vector3.UP,heading+(PI if flip else 0.0)),centre)
	return axis * shape.middle.inverse()

static func solve(path: Dictionary, ports: Array, target: Array, id: String, code: String,
		centre: Vector3, heading: float, flip: bool) -> Dictionary:
	var shape := geometry(code)
	var frame := free_frame(shape,centre,heading,flip)
	var links := []
	if target:
		var socket := Layout.outward(path.by_id[target[0]],target[1])
		frame = socket.rotated_local(Vector3.UP,PI)*shape.tip.inverse() if flip else socket
		var entry := "B" if flip else "A"
		links.append([id,entry,target[0],target[1]])
		# Close a gap only if the *other* end lands exactly, including tangent.
		# A close screen projection must never stretch a rail to force closure.
		var exit: Transform3D = frame.rotated_local(Vector3.UP,PI) if flip else frame*shape.tip
		for other in ports:
			if other == target:
				continue
			if Layout.joint_fits(exit,Layout.outward(path.by_id[other[0]],other[1])):
				links.append([id,"A" if flip else "B",other[0],other[1]])
				break
	var piece := {"code":code,"x":frame.origin.x,"z":frame.origin.z,"yaw":frame.basis.get_euler().y}
	return {"id":id,"piece":piece,"links":links}
