extends RefCounted
## Small tabletop buildings and accessories, in prototype metres. All origins
## are on the ground at the footprint centre, with the front facing local +Z.
## Bake one vertex-coloured surface per model, shared even by the cursor.
const Catalog := preload("res://scripts/construction/scenery_catalog.gd")
const Bench := preload("res://scripts/railway/bench.gd")
const STONE := Color("acaba2")
const IVORY := Color("fff0cf")
const BEAM := Color("714634")
const TEAL := Color("326765")
const IRON := Color("294148")
const GOLD := Color("d8a550")
const GLASS := Color("5e8995")
static var _meshes := {}
static var _finish: StandardMaterial3D

var _surface := SurfaceTool.new()

static func create(code: String) -> Node3D:
	if code == Catalog.BENCH:
		return Bench.new()
	if not _meshes.has(code):
		var baker := new()
		var mesh: ArrayMesh = baker._bake(code)
		if not mesh:
			return null
		_meshes[code] = mesh
	var prop := MeshInstance3D.new()
	prop.mesh = _meshes[code]
	return prop

func _bake(code: String) -> ArrayMesh:
	if not _finish:
		_finish = StandardMaterial3D.new()
		_finish.vertex_color_use_as_albedo = true
		_finish.vertex_color_is_srgb = true
		_finish.roughness = 0.72
	_surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	_surface.set_material(_finish)
	match code:
		Catalog.STATION: _station()
		Catalog.HOUSE: _house()
		Catalog.PINE: _pine()
		Catalog.LAMP: _lamp()
		Catalog.FENCE: _fence()
		_: return null
	_surface.index()
	return _surface.commit()

func _triangle(a: Vector3, b: Vector3, c: Vector3) -> void:
	_surface.set_normal((c - a).cross(b - a).normalized())
	_surface.add_vertex(a)
	_surface.add_vertex(b)
	_surface.add_vertex(c)

func _quad(a: Vector3, b: Vector3, c: Vector3, d: Vector3) -> void:
	_triangle(a,b,c)
	_triangle(a,c,d)

func _box(p: Vector3, size: Vector3, tint: Color, axes := Basis.IDENTITY) -> void:
	_surface.set_color(tint)
	var half := axes.scaled_local(size / 2)
	for i in 3:
		var u := half[(i+1)%3]
		var v := half[(i+2)%3]
		var a := p + half[i]
		var b := p - half[i]
		_quad(a-u-v,a-u+v,a+u+v,a+u-v)
		_quad(b-u-v,b+u-v,b+u+v,b-u+v)

# Radii at each end of a tapered post. The optional tilt also allows the
# same primitive to form a wall clock facing the platform.
func _post(p: Vector3, height: float, base: float, top: float, tint: Color,
		sides := 10, axes := Basis.IDENTITY) -> void:
	_surface.set_color(tint)
	var q := p + axes.y*height
	for i in sides:
		var u := axes*Vector3.RIGHT.rotated(Vector3.DOWN,TAU*i/sides)
		var v := axes*Vector3.RIGHT.rotated(Vector3.DOWN,TAU*(i+1)/sides)
		_quad(p+u*base,p+v*base,q+v*top,q+u*top)
		_triangle(p,p+v*base,p+u*base)
		_triangle(q,q+u*top,q+v*top)

func _window(p: Vector3, width: float, height: float, angle := 0.0) -> void:
	var face := Basis(Vector3.UP,angle)
	_box(p,Vector3(width,height,0.14),BEAM,face)
	_box(p+face.z*0.08,Vector3(width-0.17,height-0.17,0.04),GLASS,face)
	_box(p+face.z*0.11,Vector3(0.06,height-0.14,0.05),IVORY,face)
	_box(p+face.z*0.11+Vector3.UP*height*0.16,Vector3(width-0.14,0.06,0.05),IVORY,face)
	_box(p+Vector3.DOWN*height/2,Vector3(width+0.19,0.1,0.36),IVORY,face)

func _door(p: Vector3, twin: bool, facing := 1) -> void:
	var w := 2.2 if twin else 1.16
	_box(p+Vector3.UP*1.16,Vector3(w,2.32,0.2),BEAM)
	for side in ([-1,1] if twin else [1]):
		var x: float = 0.52*side if twin else 0.0
		_box(p+Vector3(x,1.11,0.1*facing),Vector3(0.98,2.2,0.08),TEAL)
		_box(p+Vector3(x,1.52,0.14*facing),Vector3(0.78,1.09,0.04),GLASS.lightened(0.18))
		_box(p+Vector3(x,1.52,0.16*facing),Vector3(0.045,1.1,0.04),TEAL)
		_box(p+Vector3(x-0.4*side,0.95,0.19*facing),Vector3(0.05,0.34,0.07),GOLD)

# gable is the half span between the two end walls, not the roof overhang.
func _roof(ridge: Vector3, gable: float, run: float, rise: float, tile: Color) -> void:
	var slope := atan2(rise,run)
	var length := Vector2(rise,run).length()
	var width := 2*gable+0.94
	var ribs := roundi(width/0.58)
	for sign_x in [-1,1]:
		# Keep the lower edge of the gable just proud of the wall finish.
		var tip: Vector3 = ridge + Vector3.RIGHT*(gable+0.012)*sign_x
		_surface.set_color(IVORY)
		_triangle(tip,tip+Vector3(0,-rise,-run*sign_x),tip+Vector3(0,-rise,run*sign_x))
		_box(tip+Vector3(0,-rise/2,0),Vector3(0.16,rise,0.17),BEAM)
	for side in [-1,1]:
		var pitch := Basis(Vector3.RIGHT,side*slope)
		var middle := ridge + Vector3(0,-rise/2,run*side/2)
		_box(middle,Vector3(width,0.18,length),tile,pitch)
		for i in range(1,ribs):
			var x := (float(i)/ribs-0.5)*width
			_box(middle+Vector3.RIGHT*x+pitch.y*0.1,Vector3(0.043,0.044,length),
					tile.darkened(0.22),pitch)
		for x in [-width/2,width/2]:
			_box(middle+Vector3(x,-0.06,0),Vector3(0.12,0.27,length),BEAM,pitch)
		_box(ridge+Vector3(0,-rise-0.06,run*side),Vector3(width,0.22,0.12),BEAM)
	_box(ridge,Vector3(width+0.14,0.33,0.34),tile.darkened(0.2))

func _station() -> void:
	var tile := Color("b95437")
	_box(Vector3(0,0.18,0),Vector3(15.9,0.36,8.5),STONE)
	_box(Vector3(0,0.09,4.35),Vector3(3.8,0.18,0.3),STONE.lightened(0.2))
	_box(Vector3(0,2.25,-0.8),Vector3(14.6,3.8,6.0),IVORY)
	# Clapboard courses, green lower panels and dark timber corner posts.
	for side in [-1,1]:
		var z: float = -0.8+3.0*side
		_box(Vector3(0,0.78,z),Vector3(14.6,0.84,0.1),TEAL)
		for i in 11:
			_box(Vector3(0,1.21+i*0.26,z),Vector3(14.6,0.029,0.06),Color("d7bd92"))
		for x in [-7.23,-3.86,-1.4,1.4,3.86,7.23]:
			_box(Vector3(x,2.21,z),Vector3(0.18,3.71,0.2),BEAM)
		for x in [-5.6,-2.63,2.63,5.6]:
			_window(Vector3(x,1.99,z),2.48 if absf(x)>4 else 1.7,1.47,0 if side>0 else PI)
		_window(Vector3(7.3*side,1.99,-0.8),2.35,1.47,side*PI/2)
		_box(Vector3(7.3*side,0.78,-0.8),Vector3(0.1,0.84,6),TEAL)
		_box(Vector3(7.3*side,3.93,-0.8),Vector3(0.17,0.17,6.36),BEAM)
	_door(Vector3(0,0.36,2.2),true)
	_door(Vector3(0,0.36,-3.8),true,-1)
	_roof(Vector3(0,6.29,-0.8),7.3,3.55,2.43,tile)
	# A separate platform awning on four iron columns.
	for x in [-6.9,-1.52,1.52,6.9]:
		_box(Vector3(x,1.68,3.9),Vector3(0.13,2.64,0.13),TEAL)
		_box(Vector3(x,0.61,3.9),Vector3(0.23,0.5,0.23),IRON)
		for side in [-1,1]:
			_box(Vector3(x+0.23*side,2.75,3.9),Vector3(0.1,0.72,0.1),TEAL,
					Basis(Vector3.BACK,-side*PI/4))
	_box(Vector3(0,3.14,3.28),Vector3(14.92,0.17,2.18),TEAL,Basis(Vector3.RIGHT,0.12))
	_box(Vector3(0,2.97,4.33),Vector3(14.96,0.24,0.1),IRON)
	_clock(Vector3(0,3.64,4.18))

func _clock(p: Vector3) -> void:
	var face := Basis(Vector3.RIGHT,PI/2)
	_post(p,0.16,0.64,0.64,IRON,24,face)
	_post(p+Vector3.BACK*0.16,0.035,0.55,0.55,IVORY,24,face)
	for i in 12:
		var frame := Basis(Vector3.BACK,TAU*i/12)
		_box(p+Vector3.BACK*0.21+frame.y*0.465,Vector3(0.034,0.09,0.025),BEAM,frame)
	for hand in [Vector2(1.04,0.26),Vector2(-1.05,0.4)]:
		var frame := Basis(Vector3.BACK,hand.x)
		_box(p+Vector3.BACK*0.22+frame.y*hand.y/2,Vector3(0.05,hand.y,0.035),IRON,frame)

func _house() -> void:
	var brick := Color("af6f51")
	var slate := Color("4f697e")
	_box(Vector3(0,0.16,0),Vector3(8.21,0.32,7.25),STONE)
	_box(Vector3(0,1.63,0),Vector3(7.84,2.64,6.6),brick)
	_box(Vector3(0,4.27,0),Vector3(7.84,2.68,6.6),Color("f3d19a"))
	_box(Vector3(0,2.95,0),Vector3(8.07,0.15,6.81),IVORY)
	for side in [-1,1]:
		for h in [1.76,4.28]:
			_window(Vector3(2.42*side,h,3.3),1.68,1.4)
			_window(Vector3(2.42*side,h,-3.3),1.68,1.4,PI)
			for z in [-1.66,1.66]:
				_window(Vector3(3.92*side,h,z),1.42,1.4,side*PI/2)
	_window(Vector3(0,4.28,3.3),1.24,1.4)
	_window(Vector3(0,4.28,-3.3),1.24,1.4,PI)
	_door(Vector3(0,0.32,3.3),false)
	_door(Vector3(0,0.32,-3.3),false,-1)
	_box(Vector3(0,0.1,3.75),Vector3(1.67,0.2,0.47),STONE)
	_box(Vector3(0,2.68,3.62),Vector3(1.96,0.13,0.73),slate,Basis(Vector3.RIGHT,0.19))
	_roof(Vector3(0,7.45,0),3.92,3.83,2.11,slate)
	_box(Vector3(-2.71,6.59,-1.08),Vector3(0.71,2.31,0.8),brick)
	_box(Vector3(-2.71,7.79,-1.08),Vector3(0.91,0.19,0.98),BEAM)

func _pine() -> void:
	_post(Vector3.ZERO,7.5,0.24,0.06,BEAM)
	# Staggered bough tips keep the silhouette irregular, with no random
	# changes when restoring a table or rebuilding an undo snapshot.
	const TINTS := ["235344","29634d","337655","408450","56935b"]
	for i in TINTS.size():
		var y := 1.03+1.39*i
		var radius := 1.98-i*0.269
		var top := Vector3(0,minf(8.97,y+3.59),0)
		var bottom := Vector3(0,y+0.17,0)
		var points := PackedVector3Array()
		for j in 20:
			var branch := Vector3.RIGHT.rotated(Vector3.DOWN,TAU*j/20+i*0.25)
			points.append(branch*radius*(1.0 if j%2==0 else 0.73)+Vector3.UP*(y+j%2*0.27+0.14*sin(j*7.0)))
		for j in 20:
			var tint := Color(TINTS[i])
			_surface.set_color(tint.darkened(0.08*(j%2)))
			_triangle(points[j-1],points[j],top)
			_surface.set_color(tint.darkened(0.18))
			_triangle(points[j],points[j-1],bottom)

func _lamp() -> void:
	_post(Vector3.ZERO,0.14,0.26,0.22,IRON)
	_post(Vector3.UP*0.14,0.57,0.19,0.12,IRON)
	_post(Vector3.UP*0.71,0.06,0.14,0.14,GOLD)
	_post(Vector3.UP*0.77,2.04,0.089,0.062,IRON)
	_post(Vector3.UP*2.81,0.18,0.08,0.21,IRON)
	_post(Vector3.UP*2.99,0.08,0.28,0.26,GOLD,6)
	_post(Vector3.UP*3.07,0.51,0.24,0.32,Color("ffe6a4"),6)
	for i in 6:
		var frame := Basis(Vector3.UP,TAU*i/6)
		_box(Vector3.UP*3.325+frame.x*0.281,Vector3(0.037,0.54,0.04),IRON,
				frame*Basis(Vector3.BACK,-0.155))
	_post(Vector3.UP*3.58,0.06,0.42,0.42,IRON,6)
	_post(Vector3.UP*3.64,0.22,0.42,0.086,TEAL,6)
	_post(Vector3.UP*3.86,0.13,0.075,0.026,GOLD)

func _fence() -> void:
	for h in [0.31,0.87]:
		_box(Vector3(0,h,-0.066),Vector3(3.8,0.12,0.084),Color("d9c89d"))
	for side in [-1,1]:
		var x: float = side*1.89
		_box(Vector3(x,0.59,0),Vector3(0.17,1.18,0.17),IVORY)
		_box(Vector3(x,1.215,0),Vector3(0.22,0.09,0.22),IVORY)
	for i in range(-6,7):
		var x := i*0.273
		_box(Vector3(x,0.56,0.025),Vector3(0.14,0.97,0.1),IVORY)
		_box(Vector3(x,1.046,0.025),Vector3(0.099,0.099,0.105),IVORY,Basis(Vector3.BACK,PI/4))
		for h in [0.31,0.87]:
			_box(Vector3(x,h,0.077),Vector3(0.025,0.025,0.01),BEAM)
