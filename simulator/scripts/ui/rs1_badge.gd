extends RefCounted
## C&NW 1066, side elevation. The long hood and FrameA face +X on R24.
const INK := Color("142c2d")
const STEEL := Color("465756")
const GREEN := Color("105041")
const GOLD := Color("f7c34f")
const BRASS := Color("b77d28")
const LIGHT := Color("ffe59c")

static func draw(host: Control, at: Vector2, flipped: bool) -> void:
	host.draw_set_transform(at+Vector2(184 if flipped else 0,0),0,Vector2(-1 if flipped else 1,1))
	host.draw_line(Vector2(13,60),Vector2(171,60),Color("142c2d24"),2)
	# Rounded tank, battery box and two B-B trucks, at the R24 pivot spacing.
	for x in [74,89]:
		host.draw_circle(Vector2(x,52),5.5,INK,true,-1,true)
	host.draw_rect(Rect2(74,47,15,10.5),INK)
	host.draw_rect(Rect2(72,49,19,6),STEEL)
	host.draw_rect(Rect2(95,47,21,11),INK)
	host.draw_rect(Rect2(97,49,17,7),STEEL)
	for x in [75,88,105]:
		host.draw_rect(Rect2(x,48,1.5,9),INK)
	for pivot in [42,142]:
		_truck(host,pivot)
	host.draw_rect(Rect2(5,43,174,4),INK)
	host.draw_rect(Rect2(9,44,166,1),STEEL)
	for x in [2,175]:
		host.draw_rect(Rect2(x,50,7,4),INK)
		host.draw_rect(Rect2(x+4 if x==2 else x-1,45,5,12),INK)
	for x in [10,166]:
		host.draw_rect(Rect2(x,46,8,10),INK)
		for y in [47,51,55]:
			host.draw_rect(Rect2(x,y,8,1),GOLD)

	# Hood doors, shaded sill, raised radiator fan and exhaust stack.
	host.draw_rect(Rect2(18,18,145,25),GOLD)
	host.draw_rect(Rect2(18,40,145,3),BRASS)
	host.draw_rect(Rect2(18,21,145,1),LIGHT)
	host.draw_colored_polygon(PackedVector2Array([
		Vector2(18,21),Vector2(18,18),Vector2(21,16),Vector2(160,16),
		Vector2(163,18),Vector2(163,21)]),GREEN)
	host.draw_rect(Rect2(77,14,60,2),GREEN)
	host.draw_rect(Rect2(143,14,15,2),INK)
	for x in [30,69]:
		var top := 10 if x == 69 else 13
		host.draw_rect(Rect2(x-2,top,4,17-top),STEEL)
		host.draw_rect(Rect2(x-3,top,6,1.5),INK)
	for x in [20,30,64,72,80,88,96,104,112,120,128,136]:
		host.draw_line(Vector2(x,22),Vector2(x,40),Color("b77d2880"),0.8,true)
		for y in [24,26,36,38]:
			host.draw_rect(Rect2(x+2,y,4,1),BRASS)
	host.draw_rect(Rect2(144,22,16,16),INK)
	for x in range(146,160,2):
		host.draw_rect(Rect2(x,23,1,14),STEEL)
	host.draw_rect(Rect2(162,22,3,5),GREEN)
	host.draw_rect(Rect2(164,23,2,3),LIGHT)

	# Cab overhang, divided side glazing and reflected sky.
	host.draw_rect(Rect2(39,12,23,31),GREEN)
	host.draw_rect(Rect2(39,12,23,3),INK)
	host.draw_colored_polygon(PackedVector2Array([
		Vector2(35,13),Vector2(37,9),Vector2(40,8),Vector2(61,8),
		Vector2(64,9),Vector2(66,13)]),GREEN)
	host.draw_rect(Rect2(39,9,23,1),Color("599076"))
	host.draw_rect(Rect2(41,16,19,13),INK)
	for x in [42,51]:
		host.draw_rect(Rect2(x,17,8,10),Color("416677"))
		host.draw_colored_polygon(PackedVector2Array([
			Vector2(x,17),Vector2(x+8,17),Vector2(x+8,20),Vector2(x,24)]),Color("94babc"))
	host.draw_polyline(PackedVector2Array([Vector2(8,46),Vector2(17,32),Vector2(38,32)]),GREEN,1.3,true)
	host.draw_polyline(PackedVector2Array([Vector2(63,32),Vector2(165,32),Vector2(175,46)]),GREEN,1.3,true)
	for x in [17,27,38,63,80,97,114,131,148,165]:
		host.draw_line(Vector2(x,32),Vector2(x,43),GREEN,1.1,true)

	# Keep the cab number legible in both orientations.
	host.draw_set_transform(Vector2.ZERO,0)
	host.draw_string(ThemeDB.fallback_font,at+Vector2(122 if flipped else 39,39),
		"1066",HORIZONTAL_ALIGNMENT_CENTER,23,8,LIGHT)

static func _truck(host: Control, x: int) -> void:
	for axle in [x-15,x+15]:
		host.draw_circle(Vector2(axle,54),5.8,INK,true,-1,true)
		host.draw_circle(Vector2(axle,54),4.2,STEEL,true,-1,true)
	host.draw_rect(Rect2(x-18,47,36,7),INK)
	host.draw_rect(Rect2(x-14,54,28,2),INK)
	for axle in [x-15,x+15]:
		host.draw_rect(Rect2(axle-3,49,6,6),STEEL)
		host.draw_circle(Vector2(axle,52),1.5,INK,true,-1,true)
	for y in [49,51,53]:
		host.draw_rect(Rect2(x-4,y,8,1),Color("8c9890"))
