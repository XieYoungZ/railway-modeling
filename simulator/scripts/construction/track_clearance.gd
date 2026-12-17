extends RefCounted
## Planar interference between rigid 4 m roadbeds, independent of port links.
const Layout := preload("res://scripts/construction/layout.gd")
const INSET := Layout.EPS_M * 0.5
const HALF_WIDTH := 2.0 - INSET
const MAX_SAGITTA := Layout.EPS_M * 0.15

# Local outlines are shared by all instances of the same catalogue piece.
# Inset each side by half the joint tolerance. Flat ends can touch without
# being linked, even when the neighbouring piece is traversed backwards.
static var _shapes := {}

static func _shape(part: Dictionary) -> Dictionary:
	if _shapes.has(part.code):
		return _shapes[part.code]
	var points := PackedVector2Array()
	var r: float = part.radius
	if r == 0.0:
		points.append(Vector2(INSET, -HALF_WIDTH))
		points.append(Vector2(part.length - INSET, -HALF_WIDTH))
		points.append(Vector2(part.length - INSET, HALF_WIDTH))
		points.append(Vector2(INSET, HALF_WIDTH))
	else:
		# In the A-end frame the centre is (0, -r). Limit chord error on
		# the outer edge, then walk the inner and outer arcs in opposite order.
		var sweep: float = part.length / r
		var steps := ceili(sweep / (2.0 * acos(1.0 - MAX_SAGITTA / (r + HALF_WIDTH))))
		for edge in [r - HALF_WIDTH, r + HALF_WIDTH]:
			var trim := asin(INSET / edge)
			for i in steps + 1:
				var t := float(i if edge < r else steps - i) / steps
				var angle := lerpf(trim, sweep - trim, t)
				points.append(Vector2(edge * sin(angle), edge * cos(angle) - r))
	var bounds := Rect2(points[0], Vector2.ZERO)
	for point in points:
		bounds = bounds.expand(point)
	_shapes[part.code] = {"points":points, "bounds":bounds}
	return _shapes[part.code]

static func _frame(pose: Transform3D) -> Transform2D:
	return Transform2D(Vector2(pose.basis.x.x, pose.basis.x.z),
		Vector2(pose.basis.z.x, pose.basis.z.z), Vector2(pose.origin.x, pose.origin.z))

# Check just the candidate against the rest of the compiled network. Use
# intrinsic A-to-B poses, never the possibly reversed route traversal.
static func conflicts(network: Dictionary, id: String) -> bool:
	var parts: Dictionary = network.by_id
	var shape := _shape(parts[id])
	var frame := _frame(parts[id].pose)
	var bounds: Rect2 = frame * shape.bounds
	var polygon: PackedVector2Array = frame * shape.points
	# Validated mates meet within both position and angular tolerance.
	# All current pieces turn <= 45 degrees, so each mate stays on its
	# own side of the joint plane apart from that allowed end-face error.
	var adjacent := [id]
	for mate in network.mates[id].values():
		adjacent.append(mate[0])
	for other_id in parts:
		if other_id in adjacent:
			continue
		var other: Dictionary = parts[other_id]
		var other_shape := _shape(other)
		var other_frame := _frame(other.pose)
		if not bounds.intersects(other_frame * other_shape.bounds):
			continue
		if not Geometry2D.intersect_polygons(polygon, other_frame * other_shape.points).is_empty():
			return true
	return false
