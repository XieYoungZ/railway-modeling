extends Node3D
## PP05. Prototype metres; origin on the ground, seat front along local +Z.
## All placements share a single mesh and material.
const LENGTH := 2.4
const DEPTH := 0.9
const LEG_X := 0.94
const IRON := Color("174c3a")
const RIM := Color("27644e")
const BRASS := Color("ce9954")
const TIMBER := [Color("ac5e30"), Color("ba7039"), Color("a6552b"), Color("b56531")]
static var _bench: ArrayMesh
static var _outline: ArrayMesh
static var _arrow: ArrayMesh
static var _positive: StandardMaterial3D
static var _negative: StandardMaterial3D
var _footprint: MeshInstance3D
var _pointer: MeshInstance3D

func _init() -> void:
	if not _bench:
		_bench = _build()
	var seat := MeshInstance3D.new()
	seat.name = "Bench"
	seat.mesh = _bench
	add_child(seat)

func _ready() -> void:
	set_process(_pointer != null and _pointer.visible)

func set_preview(mode: String) -> void:
	var preview := mode == "valid" or mode == "invalid"
	if preview and not _footprint:
		if not _outline:
			_outline = _border()
			_arrow = _direction()
			_positive = _marker_material(Color("16aa69"))
			_negative = _marker_material(Color("dc3427"))
			# Keep the warning visible if the preview overlaps another object.
			_negative.no_depth_test = true
		_footprint = _marker(_outline)
		_pointer = _marker(_arrow)
		_pointer.position.z = DEPTH / 2 + 0.07
	if _footprint:
		for item in [_footprint, _pointer]:
			item.visible = preview
			item.material_override = _positive if mode == "valid" else _negative
	set_process(preview)
	if preview and is_inside_tree():
		_process(0.0)

func _process(_dt: float) -> void:
	if not _pointer or not _pointer.visible:
		return
	# Keep the direction legible in the overview without scaling the footprint.
	var camera := get_viewport().get_camera_3d()
	if camera and camera.projection == Camera3D.PROJECTION_ORTHOGONAL:
		var world_per_pixel := camera.size / maxf(1.0, get_viewport().get_visible_rect().size.y)
		_pointer.scale = Vector3.ONE * clampf(world_per_pixel * 30.0, 1.0, 9.0)

static func _build() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var finish := StandardMaterial3D.new()
	finish.vertex_color_use_as_albedo = true
	finish.vertex_color_is_srgb = true
	finish.roughness = 0.63
	st.set_material(finish)
	# Both seat and backrest slope toward the rear.
	for i in 5:
		_slat(st, Vector3(0, 0.45 + 0.007 * i, -0.182 + 0.12 * i), -0.058, 0.108, TIMBER[i % 4])
	for i in 4:
		_slat(st, Vector3(0, 0.59 + 0.143 * i, -0.234 - 0.03 * i), 1.364, 0.128, TIMBER[3 - i])
	for x in [-LEG_X, LEG_X]:
		_casting(st, x)
	_pipe(st, [Vector3(-LEG_X, 0.295, -0.213), Vector3(LEG_X, 0.295, -0.213)], 0.019, 0.019, IRON)
	st.index()
	return st.commit()

static func _casting(st: SurfaceTool, x: float) -> void:
	# Side-view profiles are (height, depth). Front and rear castings flare
	# into feet, with a curved lower stretcher between them.
	_profile(st, x, [[0.018, -0.364], [0.042, -0.364], [0.082, -0.306], [0.18, -0.232], [0.28, -0.224],
		[0.412, -0.239], [0.59, -0.275], [1.055, -0.373]], 0.035, 0.044)
	_profile(st, x, [[0.018, 0.364], [0.042, 0.364], [0.088, 0.317], [0.19, 0.258], [0.272, 0.256],
		[0.34, 0.272], [0.414, 0.321]], 0.035, 0.044)
	_profile(st, x, [[0.397, -0.246], [0.431, 0.346]], 0.031, 0.045)
	_profile(st, x, [[0.26, -0.224], [0.22, -0.151], [0.195, -0.071], [0.19, 0.017],
		[0.202, 0.105], [0.23, 0.183], [0.275, 0.258]], 0.018, 0.023)
	_profile(st, x, [[0.202, -0.057], [0.391, 0.091]], 0.013, 0.019)
	_profile(st, x, [[0.202, 0.071], [0.39, -0.08]], 0.013, 0.019)
	# Rolled front of each arm, returning into the back upright.
	_profile(st, x, [[0.391, 0.3], [0.416, 0.365], [0.461, 0.402], [0.527, 0.412],
		[0.59, 0.394], [0.641, 0.353], [0.678, 0.288], [0.691, 0.202],
		[0.693, -0.055], [0.69, -0.174], [0.667, -0.285]], 0.027, 0.043)
	_profile(st, x, [[0.699, 0.28], [0.712, 0.201], [0.715, -0.058], [0.709, -0.145]], 0.012, 0.048, RIM)
	for z in [-0.368, 0.368]:
		var foot := Vector3(x, 0, z)
		_pipe(st, [foot, foot + Vector3.UP * 0.025], 0.082, 0.065, IRON, 12)
		for side in [-1, 1]:
			_bolt(st, foot + Vector3(side * 0.048, 0.025, 0), Vector3.UP)
	_bolt(st, Vector3(x + signf(x) * 0.023, 0.29, 0.007), Vector3.RIGHT * signf(x))

static func _profile(st: SurfaceTool, x: float, yz: Array, radius: float, half_width: float, tint := IRON) -> void:
	var points := []
	for pair in yz:
		points.append(Vector3(x, pair[0], pair[1]))
	_pipe(st, points, radius, half_width, tint)

static func _bolt(st: SurfaceTool, p: Vector3, axis: Vector3) -> void:
	_pipe(st, [p, p + axis * 0.004], 0.017, 0.017, IRON)
	_pipe(st, [p + axis * 0.004, p + axis * 0.012], 0.011, 0.011, BRASS, 6)

static func _slat(st: SurfaceTool, center: Vector3, angle: float, width: float, tint: Color) -> void:
	var face := Vector3.UP.rotated(Vector3.RIGHT, angle)
	var depth := Vector3.RIGHT.cross(face)
	var cross_section := []
	# Rounded longitudinal edges and a bevel on each end grain.
	const R := 0.009
	for corner in 4:
		var y := (0.023 - R) * (1 if corner == 0 or corner == 3 else -1)
		var z := (width * 0.5 - R) * (1 if corner <= 1 else -1)
		for j in 4:
			var a := (corner + j / 3.0) * PI / 2
			cross_section.append(face * (y + R * cos(a)) + depth * (z + R * sin(a)))
	var rings := []
	for i in 4:
		var end := i == 0 or i == 3
		var ring := []
		var x := (LENGTH / 2 if end else LENGTH / 2 - 0.006) * (1 if i >= 2 else -1)
		for offset in cross_section:
			ring.append(center + Vector3.RIGHT * x + offset * (0.84 if end else 1.0))
		rings.append(ring)
	_skin(st, rings, tint)
	for x in [-LEG_X, LEG_X]:
		_bolt(st, center + Vector3.RIGHT * x + face * 0.023, face)

static func _pipe(st: SurfaceTool, points: Array, radius: float, half_width: float, tint: Color, sides := 8) -> void:
	var rings := []
	for i in points.size():
		var axis: Vector3 = (points[mini(i + 1, points.size() - 1)] - points[maxi(i - 1, 0)]).normalized()
		var u := Vector3.RIGHT if absf(axis.x) < 0.5 else Vector3.UP
		var v := axis.cross(u)
		var ring := []
		for j in sides:
			var angle := TAU * j / sides
			ring.append(points[i] + half_width * cos(angle) * u + radius * sin(angle) * v)
		rings.append(ring)
	_skin(st, rings, tint)

static func _skin(st: SurfaceTool, rings: Array, tint: Color) -> void:
	st.set_color(tint)
	var count: int = rings[0].size()
	for row in range(1, rings.size()):
		var a: Array = rings[row - 1]
		var b: Array = rings[row]
		for i in count:
			var j := (i + 1) % count
			_quad(st, a[i], b[i], b[j], a[j])
	st.set_color(tint.darkened(0.09))
	for i in range(1, count - 1):
		_triangle(st, rings[0][0], rings[0][i], rings[0][i + 1])
		_triangle(st, rings[-1][0], rings[-1][i + 1], rings[-1][i])

static func _triangle(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3) -> void:
	st.set_normal((c - a).cross(b - a).normalized())
	st.add_vertex(a)
	st.add_vertex(b)
	st.add_vertex(c)

static func _quad(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3) -> void:
	_triangle(st, a, b, c)
	_triangle(st, a, c, d)

func _marker(mesh: ArrayMesh) -> MeshInstance3D:
	var item := MeshInstance3D.new()
	item.mesh = mesh
	item.position.y = 0.013
	item.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(item)
	return item

static func _marker_material(color: Color) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.vertex_color_use_as_albedo = true
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.albedo_color = color
	return mat

static func _border() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var outer := []
	var inner := []
	for xz in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
		outer.append(Vector3(xz.x * LENGTH / 2, 0, xz.y * DEPTH / 2))
		inner.append(Vector3(xz.x * (LENGTH / 2 - 0.065), 0, xz.y * (DEPTH / 2 - 0.065)))
	st.set_color(Color(1, 1, 1, 0.85))
	for i in 4:
		_quad(st, outer[i], outer[(i + 1) % 4], inner[(i + 1) % 4], inner[i])
	st.set_color(Color(1, 1, 1, 0.1))
	_quad(st, inner[0], inner[1], inner[2], inner[3])
	return st.commit()

static func _direction() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_color(Color(1, 1, 1, 0.95))
	_triangle(st, Vector3(-0.27, 0, 0.14), Vector3(0.27, 0, 0.14), Vector3(0, 0, 0.43))
	_quad(st, Vector3(-0.092, 0, 0), Vector3(0.092, 0, 0), Vector3(0.092, 0, 0.14), Vector3(-0.092, 0, 0.14))
	return st.commit()
