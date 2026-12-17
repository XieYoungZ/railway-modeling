extends Control
## A live thumbnail of the saved geometry, also used for the two starting layouts.
const Route := preload("res://scripts/railway/starter_route.gd")
const Finish := preload("res://scripts/ui/dcc_style.gd")
var sections: Array = []
var props: Array = []
var train := Vector3.INF
var large := false

func setup(board: RefCounted, oval: bool, full: bool) -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	large = full
	if board:
		sections = board.path.by_id.values()
		props = board.layout.props.values()
		if board.on_rails():
			train = board.path.route.sample(board.position_m())
	elif oval:
		var route := Route.new()
		route.build()
		sections.assign(route.parts)

func _map(p: Vector3, unit: float) -> Vector2:
	return size*.5 + Vector2(p.x, p.z)*unit

func _draw() -> void:
	var unit := minf(size.x/262, size.y/152)
	var bounds := Rect2(size*.5-Vector2(121,66)*unit, Vector2(242,132)*unit)
	draw_style_box(Finish.surface(Color("303232"),4,Color("50534f")),bounds)
	if large:
		for x in range(-110,111,10):
			for y in range(-60,61,10):
				draw_circle(size*.5+Vector2(x,y)*unit,0.95,Color("ffffff29"))
	for part in sections:
		var points := PackedVector2Array()
		var n := 16 if part.radius else 1
		for i in n+1:
			var p: Vector3 = part.pose * Route.local_pose(part.length*i/n,part.radius).origin
			points.append(_map(p,unit))
		draw_polyline(points,Color("101415"),maxf(4.0,unit*5.6),true)
		draw_polyline(points,Color("d8ded9"),maxf(1.5,unit*3.5),true)
		if large:
			draw_polyline(points,Color("373c3d"),unit*1.5,true)
			draw_circle(points[0],unit*1.8,Finish.AMBER,true,-1,true)
	for item in props:
		draw_circle(_map(Vector3(item.x,0,item.z),unit),maxf(2.0,unit*1.7),Color("ae8358"))
	if train.is_finite():
		var p := _map(train,unit)
		draw_circle(p,6,Finish.WELL,true,-1,true)
		draw_circle(p,4,Finish.AMBER,true,-1,true)
	if sections.is_empty():
		var origin := size*.5
		for axis in [Vector2.RIGHT,Vector2.DOWN]:
			draw_line(origin-axis*6,origin+axis*6,Finish.DIM,1.5,true)
