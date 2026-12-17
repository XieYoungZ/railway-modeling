extends RefCounted
## Solve each rigid truck's chord first, then fit the body between its pivots.
## A shared tangent would make an axle leave the rail at a straight/curve join.
const Route := preload("res://scripts/railway/starter_route.gd")
const HALF_BASE := 1.4224
const HALF_SPAN := 4.7244
var route: Route
var body: Node3D
var front: Node3D
var back: Node3D

func _init(path: Route, model: Node3D) -> void:
	route = path
	body = model
	front = model.find_child("FrameA", true, false)
	back = model.find_child("FrameB", true, false)

func chord(s: float) -> Transform3D:
	var d := HALF_BASE
	var a := route.sample(s + d)
	var b := route.sample(s - d)
	d *= 2 * HALF_BASE / a.distance_to(b)
	a = route.sample(s + d)
	b = route.sample(s - d)
	return Transform3D(Basis(Vector3.UP, atan2(b.z-a.z, a.x-b.x)), (a+b)*0.5)

func place(s: float, flipped := false) -> void:
	# During preview the graph is immutable. Swap pivots and face both trucks
	# along the negative tangent, just as on the committed reversed route.
	var d := -HALF_SPAN if flipped else HALF_SPAN
	var a: Transform3D
	var b: Transform3D
	for iteration in 3:
		a = chord(s+d)
		b = chord(s-d)
		d *= 2 * HALF_SPAN / a.origin.distance_to(b.origin)
	var axis := a.origin - b.origin
	body.position = (a.origin + b.origin) * 0.5
	body.rotation.y = atan2(-axis.z, axis.x)
	var heading := body.rotation.y + (PI if flipped else 0.0)
	front.rotation.y = angle_difference(heading, a.basis.get_euler().y)
	back.rotation.y = angle_difference(heading, b.basis.get_euler().y)
