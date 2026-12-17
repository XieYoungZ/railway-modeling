extends Control
## A live thumbnail of the saved geometry, also used for the two starting layouts.
const Route := preload("res://scripts/railway/starter_route.gd")
const Finish := preload("res://scripts/ui/dcc_style.gd")
const Ground := preload("res://scripts/ui/ground_style.gd")
const Boards := preload("res://scripts/construction/baseboards.gd")
var grid := Boards.ORIGIN
var centre := Vector2.ZERO
var ground := "maple":
	set(value):
		ground = value
		queue_redraw()
var sections: Array = []
var props: Array = []
var train := Vector3.INF
var large := false

func setup(board: RefCounted, oval: bool, full: bool) -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	large = full
	if board:
		ground = board.ground
		grid = board.path.get("boards",Boards.ORIGIN)
		sections = board.path.by_id.values()
		props = board.layout.props.values()
		if board.on_rails():
			train = board.path.route.sample(board.position_m())
	elif oval:
		var route := Route.new()
		route.build()
		sections.assign(route.parts)

func _map(p: Vector3, unit: float) -> Vector2:
	return size*.5 + (Vector2(p.x,p.z)-centre)*unit

func _draw() -> void:
	var bounds := Boards.bounds(grid)
	centre = bounds.get_center()
	var unit := minf(size.x/(bounds.size.x+20),size.y/(bounds.size.y+20))
	if grid.size()>1:
		# Even on a long chain, keep the train marker inside the slot.
		unit = minf((size.x-12)/bounds.size.x,(size.y-12)/bounds.size.y)
	var sample: Color = Ground.SWATCHES[ground]
	var paper := sample.lerp(Finish.WELL,0.34 if Finish.light else 0.48)
	var edge := paper.darkened(0.24) if Finish.light else paper.lightened(0.14)
	var skin := Finish.surface(paper,4 if grid.size()==1 else 0,edge)
	var dot := Color("23292935") if Finish.light else Color("ffffff29")
	for cell in grid:
		var rect := Boards.rect(cell)
		var origin := size*.5+(rect.get_center()-centre)*unit
		draw_style_box(skin,Rect2(origin-rect.size*unit*.5,rect.size*unit))
		if large and grid.size()==1 and unit>0.4:
			for x in range(-110,111,10):
				for y in range(-60,61,10):
					draw_circle(origin+Vector2(x,y)*unit,0.95,dot)
	# At save-slot scale several scenery outlines can touch the same rail pixel.
	# Keep the route legible against all three surfaces.
	var foliage := Color("32634f") if Finish.light else Color("86c99b")
	var structure := Color("905138") if Finish.light else Color("ecc39b")
	for item in props:
		var tree: bool = item.code=="scenery.pine"
		var ink := foliage if tree else structure
		draw_circle(_map(Vector3(item.x,0,item.z),unit),maxf(1.4,unit*(1.7 if tree else 2.4)),ink)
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
	if train.is_finite():
		var p := _map(train,unit)
		draw_circle(p,6,Finish.WELL,true,-1,true)
		draw_circle(p,4,Finish.AMBER,true,-1,true)
	if sections.is_empty() and props.is_empty():
		var origin := _map(Vector3.ZERO,unit)
		for axis in [Vector2.RIGHT,Vector2.DOWN]:
			draw_line(origin-axis*6,origin+axis*6,Finish.DIM,1.5,true)
