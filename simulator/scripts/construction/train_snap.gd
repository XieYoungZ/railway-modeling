extends RefCounted
## Pick in screen space so tracks at a shallow viewing angle still compete
## by visible distance. Only the caller decides whether the vehicle fits.
const Route := preload("res://scripts/railway/starter_route.gd")

# Cursor-relative homogeneous pixels let us subdivide in world space without
# calling the camera again. For an orthographic camera w is always one.
static func _project(camera: Camera3D, point: Vector3, cursor: Vector2) -> Vector3:
	var pixel := camera.unproject_position(point) - cursor
	var w := 1.0
	if camera.projection != Camera3D.PROJECTION_ORTHOGONAL:
		w = -camera.global_basis.z.dot(point - camera.global_position)
	return Vector3(pixel.x*w,pixel.y*w,w)

# Return (fraction of arc length, distance in pixels). A circular arc lies
# inside the triangle formed by its endpoints and their tangent intersection.
# Bound the error of its chord by that third point, then refine only candidates
# that could still be nearest. Each subdivision halves the swept angle.
static func _closest(a: Vector3, b: Vector3, handle: Vector3, half_turn: float, limit: float) -> Vector2:
	var start := Vector2(a.x,a.y)/a.z
	var end := Vector2(b.x,b.y)/b.z
	var axis := end-start
	var t := clampf(-start.dot(axis)/axis.length_squared(),0.0,1.0) if axis.length_squared() else 0.0
	var distance := (start + t*axis).length()
	if half_turn:
		var control := Vector2(handle.x,handle.y)/handle.z
		var error := control.distance_to(Geometry2D.get_closest_point_to_segment(control,start,end))
		if distance > limit + error:
			return Vector2(INF,INF)
		if error > 0.000025 and half_turn > 0.0001:
			var weight := cos(half_turn)
			var left := (a + weight*handle)/(1.0+weight)
			var right := (b + weight*handle)/(1.0+weight)
			var mid := (left+right)*0.5
			var first := _closest(a,mid,left,half_turn*0.5,limit)
			var last := _closest(mid,b,right,half_turn*0.5,minf(limit,first.y))
			if first.y <= last.y:
				return Vector2(first.x*0.5,first.y)
			return Vector2(0.5+last.x*0.5,last.y)
	# Convert the screen fraction back to a fraction along the physical chord.
	return Vector2(t*a.z/lerpf(b.z,a.z,t),distance)

static func nearest(routes: Array, camera: Camera3D, cursor: Vector2, radius_px := 22.0) -> Dictionary:
	var hit := {}
	var best := radius_px
	for component in routes.size():
		var route: Route = routes[component]
		for part in route.parts:
			# Use the traversal frame, not the physical B port. When entering B
			# that port is the start, and the radius is negative.
			var pose: Transform3D = part.pose
			var r: float = part.radius
			var span: float = part.length
			var tip := pose * Route.local_pose(span,r).origin
			var a := _project(camera,pose.origin,cursor)
			var b := _project(camera,tip,cursor)
			if a.z <= 0.0 or b.z <= 0.0:
				continue
			var half_turn := span/(2.0*absf(r)) if r else 0.0
			var handle := Vector3.ZERO
			if r:
				handle = _project(camera,pose.origin + pose.basis.x*absf(r)*tan(half_turn),cursor)
				if handle.z <= 0.0:
					continue
			var candidate := _closest(a,b,handle,half_turn,best)
			if candidate.y > best + 0.001:
				continue
			var offset := span*candidate.x
			var world := pose * Route.local_pose(offset,r).origin
			var distance := camera.unproject_position(world).distance_to(cursor)
			if distance > best or (hit and distance == best):
				continue
			best = distance
			var s: float = part.start + offset
			hit = {"component":component,"s":0.0 if route.closed and s >= route.length else s,
				"distance_px":distance}
	return hit
