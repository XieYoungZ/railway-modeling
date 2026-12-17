extends RefCounted
## Oval recipe, with the front straight traversed from left to right.
## All positions in this scene are prototype metres, including the GLB.
const DATA := preload("res://assets/tracks.json")
const Units := preload("res://scripts/core/layout_scale.gd")
var units := Units.new(DATA.data.reference_scale_denominator)
var parts: Array[Dictionary] = []
var counts := {}
var length := 0.0
var closed := true
var straight := 0.0
var radius := 0.0
var gauge: float = DATA.data.prototype_gauge_m

func build(kit := "M1-PC") -> void:
	parts.clear()
	closed = true
	counts.clear()
	length = 0.0
	straight = 0.0
	var recipe: Dictionary = DATA.data.ovals[kit]
	var specs: Dictionary = DATA.data.pieces
	var arc: Dictionary = specs[recipe.curve]
	radius = units.mm_to_prototype_m(arc.radius_mm)
	var turn := deg_to_rad(arc.angle_deg)
	var far: Array = recipe.far_left_to_right.duplicate()
	far.reverse()
	var bend: Array = []
	bend.resize(int(recipe.pieces_per_end))
	bend.fill(recipe.curve)
	for code in recipe.near_left_to_right:
		straight += units.mm_to_prototype_m(specs[code].length_mm)
	var pose := Transform3D(Basis.IDENTITY, Vector3(-straight / 2, 0, radius))
	for code in recipe.near_left_to_right + bend + far + bend:
		var info: Dictionary = specs[code]
		var r := radius if info.kind == "curve" else 0.0
		var span := r * turn if r else units.mm_to_prototype_m(info.length_mm)
		var part := {"code":code, "pose":pose, "radius":r, "length":span, "start":length, "info":info}
		parts.append(part)
		counts[code] = counts.get(code, 0) + 1
		length += span
		pose = pose * local_pose(span, r)

static func local_pose(distance: float, r: float) -> Transform3D:
	if not r:
		return Transform3D(Basis.IDENTITY, Vector3(distance, 0, 0))
	var angle := distance / r
	return Transform3D(Basis(Vector3.UP, angle), Vector3(r*sin(angle), 0, r*(cos(angle)-1)))

# Index of the first missing or misaligned entrance, including the final seam.
func broken_joint(placed: Array) -> int:
	if placed.is_empty() or placed.size() > parts.size():
		return 0
	for i in placed.size():
		var p: Dictionary = parts[i]
		var exit_pose: Transform3D = placed[i] * local_pose(p.length, p.radius)
		if i == parts.size()-1 and not closed:
			return -1
		var next := (i + 1) % parts.size()
		if next >= placed.size():
			return next
		var entrance: Transform3D = placed[next]
		if exit_pose.origin.distance_to(entrance.origin) > 0.0005 or not exit_pose.basis.is_equal_approx(entrance.basis):
			return next
	return -1

func sample(s: float) -> Vector3:
	if parts.is_empty():
		return Vector3.ZERO
	var d := fposmod(s, length) if closed else clampf(s, 0, length)
	for i in range(parts.size() - 1, -1, -1):
		var part := parts[i]
		if d >= part.start:
			return part.pose * local_pose(d-part.start, part.radius).origin
	return parts[0].pose.origin
