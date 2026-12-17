extends RefCounted
## Rigid constant-radius exhibit. Units are m, s, rad, except for the km/h dial.
const LayoutScale := preload("res://scripts/core/layout_scale.gd")
const RADIUS := 180.0
const PANTO_LENGTH := 1.46
var model: Node3D
var kind: int
var axles: Array[Node3D] = []
var radii: Array[float] = []
var running := false
var speed := 8.0
var direction := 1
var meters := 0.0
var curve := 0
var arms := [0.0, 0.86]
var targets := [0.0, 0.86]

func bind(root: Node3D, index: int) -> void:
	model = root
	kind = index
	axles.clear()
	radii.clear()
	for end in ["A","B"]:
		for key in (["1","2"] if kind == 0 else ["D0","D1","D2","P0","P1"]):
			var name: String = ("Wheelset_" if kind == 0 else "Axle") + end + str(key)
			var axle := pick(name)
			axles.append(axle)
			radii.append(axle.position.y if kind == 1 else 0.508)
	reset()

func pick(id: String) -> Node3D:
	return model.find_child(id,true,false) as Node3D

func reset() -> void:
	running = false
	speed = 8.0
	direction = 1
	meters = 0.0
	roll()
	steer(0)
	arms = [0.0, 0.86]
	targets = arms.duplicate()
	if kind == 1:
		for i in 2:
			pose_arm(i, arms[i])

func tick(dt: float) -> void:
	if running:
		meters += LayoutScale.distance_m(direction * speed, dt)
		roll()
	if kind == 1:
		for i in 2:
			if arms[i] != targets[i]:
				pose_arm(i,move_toward(arms[i],targets[i],dt/1.6))

func roll() -> void:
	for i in axles.size():
		axles[i].rotation.z = fmod(-meters / radii[i], TAU)

func pose_arm(i: int, value: float) -> void:
	arms[i] = clampf(value,0,1)
	var end: String = ["A","B"][i]
	var angle := lerpf(0.066,0.92,arms[i])
	for side in ["L","R"]:
		var sign_side := -1.0 if side == "L" else 1.0
		pick("Lower"+end+side).rotation.z = sign_side * angle
		pick("Upper"+end+side).rotation.z = -2.0 * sign_side * angle
	pick("Shoe"+end).position.y = 2 * PANTO_LENGTH * sin(angle)

# The reference point travels on the centreline. With a rigid B-B chassis,
# its origin is displaced inward by the sagitta of the two nested chords.
func align_rs1(side: int, radius_m: float) -> void:
	const HALF_AXLE_BASE := 1.4224
	const HALF_PIVOT_SPAN := 4.7244
	assert(kind == 0 and radius_m > Vector2(HALF_AXLE_BASE, HALF_PIVOT_SPAN).length())
	var radial := sqrt(radius_m * radius_m - HALF_AXLE_BASE * HALF_AXLE_BASE)
	model.position.z = side * (sqrt(radial * radial - HALF_PIVOT_SPAN * HALF_PIVOT_SPAN) - radius_m)
	for end in ["A","B"]:
		var frame := pick("Frame"+end)
		frame.rotation.y = side * asin(frame.position.x / radial)

func steer(side: int) -> void:
	curve = side
	if kind == 0:
		align_rs1(side, RADIUS)
	else:
		# Balance the middle driver and the two outer drivers around the rail arc.
		var half_base := 2.0828
		var pivot := 3.6068
		var hinge := sqrt(RADIUS*RADIUS - half_base*half_base/2.0 + pivot*pivot)
		for end in ["A","B"]:
			var f := 1.0 if end == "A" else -1.0
			var frame := pick("Frame"+end)
			frame.position.z = side * (hinge-RADIUS)
			frame.rotation.y = f * side * asin(pivot/hinge)
			var pilot := pick("Pilot"+end)
			var radial := sqrt(RADIUS*RADIUS - 1.2192*1.2192)
			var theta := f * side * 9.2964 / RADIUS
			var center := Vector3(f*9.2964,0,0)
			if side:
				center = Vector3(side * radial * sin(theta),0,side*(radial*cos(theta)-RADIUS))
			pilot.position = frame.transform.affine_inverse() * center
			pilot.rotation.y = theta - frame.rotation.y
