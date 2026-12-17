extends RefCounted
## Small catalogue illustrations shared by the workshop and home collection.
## Draw only during Control redraw, without a separate 3D viewport per item.
const Catalog := preload("res://scripts/construction/scenery_catalog.gd")
const IRON := Color("223e3d")
const TRIM := Color("fff1c8")
const PANE := Color("598190")
const TIMBER := Color("764535")
const SHADOW := Color("0b0e125a")

static func draw(canvas: Control, center: Vector2, width: float, code: String, zoom := 1.0) -> void:
	var scale := minf(zoom,(width-16)/104.0)
	var slope := 0.0 if code in [Catalog.PINE,Catalog.LAMP] else -0.12
	canvas.draw_set_transform_matrix(Transform2D(Vector2(1,slope)*scale,Vector2.DOWN*scale,center))
	match code:
		Catalog.STATION: _building(canvas,true)
		Catalog.HOUSE: _building(canvas,false)
		Catalog.PINE: _pine(canvas)
		Catalog.BENCH: _bench(canvas)
		Catalog.LAMP: _lamp(canvas)
		Catalog.FENCE: _fence(canvas)
	canvas.draw_set_transform_matrix(Transform2D.IDENTITY)

# A front face, with the left edge and top receding up to the left.
static func _box(c: Control, x: float, y: float, w: float, h: float, d: float, color: Color) -> void:
	var a := Vector2(x,y)
	var b := Vector2(x+w,y)
	var f := Vector2(x,y+h)
	var v := Vector2(-d,-d*0.65)
	c.draw_colored_polygon([a,a+v,b+v,b],color.lightened(0.32))
	c.draw_colored_polygon([a,f,f+v,a+v],color.darkened(0.3))
	c.draw_rect(Rect2(x,y,w,h),color)

static func _building(c: Control, station: bool) -> void:
	var left := -29 if station else -12
	var span := 72 if station else 38
	var lintel := 0 if station else -10
	var wall := Color("eed8ab") if station else Color("f3d19a")
	var roof := Color("ca6346") if station else Color("59788e")
	var peak := Vector2(left-9,lintel-14)
	c.draw_line(Vector2(left-7,17),Vector2(left+span+3,17),SHADOW,7,true)
	_box(c,left,lintel,span,19-lintel,16,wall)
	if station:
		c.draw_rect(Rect2(left,14,span,5),Color("326765"))
	else:
		_box(c,left,3,span,16,16,Color("af6f51"))
		_box(c,left,3,span,1,16,TRIM)
	_box(c,left-1,18,span+2,3,16,Color("938e82"))
	for y in range(lintel+2,18,3):
		c.draw_line(Vector2(left,y),Vector2(left+span,y),Color("78523545"),1)
	for i in [0,1]:
		var edge: int = left+i*span
		c.draw_rect(Rect2(edge-1,lintel,2,18-lintel),TIMBER)
		for y in ([6] if station else [-7,7]):
			var x: int = edge+5 if i == 0 else edge-(21 if station else 12)
			var w := 16 if station else 7
			c.draw_rect(Rect2(x-1,y-1,w+2,10),TIMBER)
			c.draw_rect(Rect2(x,y,w,8),PANE)
			c.draw_rect(Rect2(x,y,w,2),Color("a3c2c1"))
			c.draw_rect(Rect2(x+w*0.5,y,1,8),TRIM)
			c.draw_rect(Rect2(x-1,y+8,w+2,1.5),TRIM)
	_box(c,4,4,8,14,1,TIMBER)
	c.draw_rect(Rect2(5,5,6,7),PANE)
	c.draw_rect(Rect2(7.5,5,1,7),TRIM)
	# Gable, tin seams and raised ridge.
	var eave := Vector2(left-1,lintel+1)
	var edge := Vector2(span+4,0)
	c.draw_colored_polygon([peak,eave,eave-Vector2(18,11)],wall.darkened(0.33))
	c.draw_colored_polygon([peak,peak+edge,eave+edge,eave],roof)
	for x in range(0,span+4,5):
		c.draw_line(peak+Vector2(x,0),eave+Vector2(x,0),roof.darkened(0.3),1,true)
	c.draw_line(peak,peak+edge,roof.lightened(0.3),2,true)
	c.draw_line(eave,eave+edge,roof.darkened(0.48),2,true)
	if station:
		for x in [-25,41]:
			c.draw_rect(Rect2(x,5,2,15),TIMBER)
		_box(c,-27,4,74,2,6,Color("396668"))
		c.draw_circle(Vector2(8,1),5.3,IRON,true,-1,true)
		c.draw_circle(Vector2(8,1),4,TRIM,true,-1,true)
		c.draw_polyline([Vector2(6,-1),Vector2(8,1),Vector2(11,0)],IRON,1,true)
	else:
		_box(c,17,-20,5,9,2,Color("b9764b"))
		_box(c,18,-21,6,2,3,Color("a86643"))
		_box(c,1,4,17,2,4,IRON)

static func _bench(c: Control) -> void:
	for x in [-28,28]:
		c.draw_line(Vector2(x-5,12),Vector2(x+12,20),SHADOW,5,true)
		for d in [0,10]:
			_box(c,x+d,-3,3,15+d*0.6,2,IRON.lightened(0.18))
			_box(c,x-1+d,12+d*0.6,5,2,2,IRON)
		c.draw_line(Vector2(x,-15),Vector2(x+1,3),IRON,4,true)
	for i in 3:
		_box(c,-37,-16+i*5,73,4,1.5,Color("cf7743"))
		_box(c,-33+i*4,1+i*2.8,73,2,4,Color("b15b33"))
	for x in [-28,28]:
		c.draw_polyline([Vector2(x,-6),Vector2(x+10,-2),Vector2(x+11,6)],IRON,3,true)
		c.draw_line(Vector2(x,-7),Vector2(x+10,-3),Color("71917c"),1.5,true)

static func _fence(c: Control) -> void:
	c.draw_line(Vector2(-42,15),Vector2(45,15),SHADOW,5,true)
	for y in [-7,6]:
		_box(c,-40,y,81,5,3,Color("dbc69f"))
	for i in range(-40,41,10):
		var h := 32 if abs(i) == 40 else 27
		_box(c,i-2,15-h,6,h,2.5,TRIM)
		c.draw_circle(Vector2(i+1,7),0.9,Color("92694c"))

static func _pine(c: Control) -> void:
	const GREEN := [Color("296550"),Color("388064"),Color("5a995d"),Color("8fba72")]
	c.draw_line(Vector2(-10,24),Vector2(11,24),SHADOW,4,true)
	_box(c,-2,8,6,16,2,Color("966038"))
	for i in 4:
		var y := 15-i*7
		var w := 19-i*3
		var tip := Vector2(0,y-21)
		var rim := Vector2(1,y+3)
		c.draw_colored_polygon([tip,Vector2(-w,y),rim,Vector2(w,y)],GREEN[i])
		c.draw_colored_polygon([tip,rim,Vector2(w,y)],Color("173e4188"))
		c.draw_colored_polygon([tip,Vector2(-w,y),Vector2(-w*0.42,y-1)],Color("fff8be2e"))

static func _lamp(c: Control) -> void:
	c.draw_line(Vector2(-6,24),Vector2(9,24),SHADOW,4,true)
	_box(c,-1,-7,3,30,2,Color("648184"))
	_box(c,-3,16,7,7,1,Color("416762"))
	_box(c,-5,22,11,3,2,Color("537672"))
	c.draw_circle(Vector2(0,-14),14,Color("ffb84713"),true,-1,true)
	c.draw_colored_polygon([Vector2(-7,-19),Vector2(7,-19),Vector2(5,-9),Vector2(-5,-9)],Color("ffd47d"))
	c.draw_rect(Rect2(-4,-19,6,9),TRIM)
	for i in [-1,1]:
		c.draw_line(Vector2(i*7,-19),Vector2(i*5,-8),IRON,1.5,true)
	_box(c,-6,-9,12,2,1,IRON)
	c.draw_colored_polygon([Vector2(-10,-19),Vector2(0,-26),Vector2(10,-19)],Color("628c87"))
	c.draw_line(Vector2(-10,-19),Vector2(10,-19),IRON,2,true)
