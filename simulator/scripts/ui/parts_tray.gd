extends Control
## The tray browses the catalogue. Selection never reserves or places a piece.
const DATA := preload("res://assets/tracks.json")
const FONT := preload("res://assets/Label.otf")
const TABS := ["首盒","直轨","弯轨","特殊"]
const PER_PAGE := 6
const GAP := 8.0
const PANEL := Color("242829")
const INK := Color("fffefa")
const AMBER := Color("f4b458")
const FOG := Color("c6c9c7")
const SEAM := Color("525658")
const SHADOW := Color("131517")

var app: Node
var tab := 0
var page := 0
var groups := [[],[],[],[]]
var _hot := ""
var _down := ""
var _display := []

func setup(controller: Node) -> void:
	app = controller
	mouse_filter = MOUSE_FILTER_STOP
	mouse_force_pass_scroll_events = false
	mouse_exited.connect(_release)
	visibility_changed.connect(_release)
	var kit: Dictionary = DATA.data.ovals["M1-PC"]
	for code in ["S248PC",kit.curve] + kit.far_left_to_right + kit.near_left_to_right:
		if code not in groups[0]:
			groups[0].append(code)
	for code in DATA.data.pieces:
		var spec: Dictionary = DATA.data.pieces[code]
		var index := 2 if spec.kind == "curve" else (1 if spec.role == "standard" else 3)
		groups[index].append(code)

func sync(width: float) -> void:
	size = Vector2(width,154)
	# The HUD also syncs during placement drags. Redraw only changed cards.
	var state := [width,tab,page,app.part_code,app.session.creative,app.n_units]
	for code in _codes():
		state.append(_available(code))
	if state != _display:
		_display = state
		queue_redraw()

func _codes() -> Array:
	return groups[tab].slice(page*PER_PAGE,(page+1)*PER_PAGE)

func _available(code: String) -> int:
	var counts: Dictionary = app.session.path.get("counts",{})
	return maxi(0,app.session.owned.get(code,0)-counts.get(code,0))

func _pages() -> int:
	return ceili(groups[tab].size()/float(PER_PAGE))

func _span() -> float:
	return minf(size.x-28,1080)

func _tab_rect(index: int) -> Rect2:
	return Rect2((size.x-_span())*0.5+index*86,7,82,32)

func _arrow(direction: int) -> Rect2:
	return Rect2((size.x+_span())*0.5-(36 if direction>0 else 134),7,36,32)

func _tile(index: int) -> Rect2:
	var step := (_span()+GAP)/PER_PAGE
	return Rect2((size.x-_span())*0.5+index*step,46,step-GAP,96)

# Viewport coordinates include the workshop's responsive HUD transform.
func tile_center(code: String) -> Vector2:
	var i := _codes().find(code)
	return get_global_transform_with_canvas()*_tile(i).get_center() if i >= 0 else Vector2(-1,-1)

func tab_center(index: int) -> Vector2:
	return get_global_transform_with_canvas()*_tab_rect(index).get_center()

func page_center(direction: int) -> Vector2:
	return get_global_transform_with_canvas()*_arrow(direction).get_center()

func _hit(at: Vector2) -> String:
	for i in TABS.size():
		if _tab_rect(i).has_point(at):
			return TABS[i]
	if page > 0 and _arrow(-1).has_point(at):
		return "prev"
	if page+1 < _pages() and _arrow(1).has_point(at):
		return "next"
	var codes := _codes()
	for i in codes.size():
		if _tile(i).has_point(at):
			return codes[i]
	return ""

func _hover(target: String) -> void:
	if target != _hot:
		_hot = target
		mouse_default_cursor_shape = CURSOR_POINTING_HAND if target else CURSOR_ARROW
		queue_redraw()

func _release() -> void:
	_down = ""
	_hover("")

func _gui_input(event: InputEvent) -> void:
	if not event is InputEventMouse:
		return
	accept_event()
	_hover(_hit(event.position))
	if not event is InputEventMouseButton:
		return
	var target := ""
	match event.button_index:
		MOUSE_BUTTON_LEFT:
			if event.pressed:
				_down = _hot
				queue_redraw()
				return
			if _down == _hot:
				target = _hot
		MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_LEFT:
			if event.pressed:
				target = "prev"
		MOUSE_BUTTON_WHEEL_DOWN,MOUSE_BUTTON_WHEEL_RIGHT:
			if event.pressed:
				target = "next"
		_:
			return
	_down = ""
	if target in TABS:
		tab = TABS.find(target)
		page = 0
	elif target in ["prev","next"]:
		page = clampi(page+(-1 if target == "prev" else 1),0,_pages()-1)
	elif target:
		app.pick_part(target)
	_hover(_hit(event.position))
	sync(size.x)
	queue_redraw()

func _plate(rect: Rect2, fill: Color, edge: Color, thickness := 1) -> void:
	var style := StyleBoxFlat.new()
	style.bg_color = fill
	style.border_color = edge
	style.set_border_width_all(thickness)
	style.set_corner_radius_all(5)
	draw_style_box(style,rect)

func _label(rect: Rect2, baseline: float, text: String, px: int, ink: Color, align := HORIZONTAL_ALIGNMENT_CENTER) -> void:
	draw_string(FONT,rect.position+Vector2(0,baseline),text,align,rect.size.x,px,ink)

func _draw() -> void:
	if not app:
		return
	draw_rect(Rect2(Vector2.ZERO,size),PANEL)
	draw_rect(Rect2(0,0,size.x,1),SHADOW)
	draw_rect(Rect2(0,1,size.x,1),SEAM)
	for i in TABS.size():
		var rect := _tab_rect(i)
		var active := i == tab
		if _hot == TABS[i]:
			_plate(rect,SHADOW if _down == _hot else Color("383c3f"),SEAM)
		if i:
			draw_rect(Rect2(rect.position+Vector2(-3,6),Vector2(1,20)),Color("414446"))
		if active:
			draw_rect(Rect2(rect.position+Vector2(8,31),Vector2(rect.size.x-16,2)),AMBER)
		_label(rect,22,"%s  %d" % [TABS[i],groups[i].size()],15,AMBER if active else INK)
	var right := (size.x+_span())*0.5
	if _pages() > 1:
		_label(Rect2(right-232,7,86,32),21,"滚轮翻页",14,FOG)
	_label(Rect2(right-98,7,62,32),21,"%d / %d" % [page+1,_pages()],14,INK)
	for direction in [-1,1]:
		var enabled: bool = page+direction >= 0 and page+direction < _pages()
		var target := "prev" if direction < 0 else "next"
		var rect := _arrow(direction)
		var fill := Color("3b3e42") if enabled else Color("202325")
		if _hot == target:
			fill = SHADOW if _down == target else Color("515457")
		_plate(rect,fill,SEAM if enabled else Color("373b3e"))
		var mid := rect.get_center()
		for side in [-1,1]:
			draw_line(mid+Vector2(-3*direction,6*side),mid+Vector2(3*direction,0),INK if enabled else Color("686c70"),2,true)
	var codes := _codes()
	for i in codes.size():
		_card(_tile(i),codes[i])

func _measure(spec: Dictionary) -> String:
	if spec.kind == "curve":
		if app.n_units:
			return "R%d · %d°" % [spec.radius_mm,spec.angle_deg]
		return "R%.2f m" % spec.radius_m
	return "%d mm" % spec.length_mm if app.n_units else "%.2f m" % spec.length_m

func _card(rect: Rect2, code: String) -> void:
	var selected: bool = code == app.part_code
	var bg := Color("37352d") if selected else Color("2b2e30")
	var edge := AMBER if selected else SEAM
	if _hot == code:
		bg = bg.lightened(0.075)
		if not selected:
			edge = Color("83878b")
	if _down == code:
		bg = bg.darkened(0.18)
	_plate(Rect2(rect.position+Vector2(0,2),rect.size),SHADOW,SHADOW)
	_plate(rect,bg,edge,2 if selected else 1)
	if not selected:
		draw_rect(Rect2(rect.position+Vector2(5,1),Vector2(rect.size.x-10,1)),Color("ffffff14"))
	var tight := rect.size.x < 129
	var pad := 6 if tight else 9
	var count := _available(code)
	var note := "无限" if app.session.creative else "×%d" % count
	var qty_px := 12 if tight else 14
	var width := FONT.get_string_size(note,HORIZONTAL_ALIGNMENT_LEFT,-1,qty_px).x+6
	var badge := Rect2(rect.end.x-pad-width,rect.position.y+6,width,20)
	if selected:
		_plate(badge,AMBER,AMBER)
	var dim := Color("a9acae") if not count and not app.session.creative else FOG
	_label(badge,15,note,qty_px,SHADOW if selected else dim)
	# At 708 px the longest SKU shares a 106 px card with the quantity.
	var title := Rect2(rect.position+Vector2(pad,0),Vector2(rect.size.x-2*pad-width-2,26))
	var px := 14 if tight else 16
	while px > 11 and FONT.get_string_size(code,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x > title.size.x:
		px -= 1
	_label(title,21,code,px,INK,HORIZONTAL_ALIGNMENT_LEFT)
	var spec: Dictionary = DATA.data.pieces[code]
	_icon(rect.get_center(),rect.size.x,code,spec)
	_label(rect.grow(-pad),85-pad,_measure(spec),14,FOG,HORIZONTAL_ALIGNMENT_LEFT)

# All layers share the same oblique projection, including the joint at either
# end. Compress lengths to keep short pieces readable at the smallest scale.
func _icon(center: Vector2, width: float, code: String, spec: Dictionary) -> void:
	var angle := deg_to_rad(spec.get("angle_deg",0))
	var mm: float = spec.radius_mm*angle if angle else spec.length_mm
	var length := minf(130,width-24)*sqrt(mm/280.0)
	var steps := maxi(6,roundi(length/4.4))
	var path := PackedVector2Array()
	var left := PackedVector2Array()
	var right := PackedVector2Array()
	var sleepers := PackedVector2Array()
	var clips := PackedVector2Array()
	var radius := length/angle if angle else 0.0
	if spec.role == "feeder":
		center.y -= 4
	draw_set_transform_matrix(Transform2D(Vector2(1,-0.08),Vector2(0.20,0.93),center))
	for i in steps+1:
		var t := float(i)/steps-0.5
		var normal := Vector2(-sin(t*angle),cos(t*angle))
		var point := Vector2(length*t,0)
		if angle:
			point = Vector2(-normal.x,(1+cos(angle/2))*0.5-normal.y)*radius
		path.append(point)
		left.append(point-normal*4.4)
		right.append(point+normal*4.4)
		if i > 0 and i < steps:
			sleepers.append(point-normal*7.5)
			sleepers.append(point+normal*7.5)
			for side in [-1,1]:
				clips.append(point+normal*side*2.7)
				clips.append(point+normal*side*6.1)
	# Chamfered ballast, sleeper clips, then the bright running surfaces.
	draw_polyline(path,Color("00000078"),24,true)
	draw_polyline(path,Color("62676c"),22,true)
	draw_polyline(path,Color("c0c2c0"),20,true)
	draw_polyline(path,Color("85898c"),18,true)
	draw_polyline(path,Color("6e7275"),15,true)
	if spec.role == "rerailer":
		_rerailer(length)
	else:
		draw_multiline(sleepers,Color("dad8ce") if code.ends_with("PC") else Color("584335"),2.5,true)
		draw_multiline(clips,Color("383b3d"),2.4,true)
	if spec.role == "feeder":
		_feeder()
	for rail in [left,right]:
		draw_polyline(rail,Color("252729"),3.5,true)
		draw_polyline(rail,Color("b2b8bc"),1.9,true)
		draw_polyline(rail,Color("fffdf5"),0.95,true)
	# The mating rail joiners sit on opposite sides of the two ends.
	for side in [-1,1]:
		var tip := right[-1] if side > 0 else left[0]
		var tangent: Vector2 = Vector2.RIGHT.rotated(angle*side*0.5)*side
		draw_line(tip-tangent,tip+tangent*4,Color("555a5e"),4,true)
		draw_line(tip-tangent,tip+tangent*4,Color("e0e1dc"),1.4,true)
	draw_set_transform_matrix(Transform2D.IDENTITY)

func _rerailer(length: float) -> void:
	var half := length*0.5
	for side in [-1,1]:
		var ramp := PackedVector2Array([Vector2(-half*0.72,side*9),Vector2(half*0.72,side*9),
			Vector2(half*0.43,side*20),Vector2(-half*0.43,side*20)])
		draw_colored_polygon(ramp,Color("cacac6"))
		for i in range(-3,4):
			var x := half*0.12*i
			draw_line(Vector2(x,side*11),Vector2(x,side*19),Color("929495"),1,true)
	draw_rect(Rect2(-half,-9,length,18),Color("b8b9b6"))
	draw_colored_polygon(PackedVector2Array([Vector2(-half,0),Vector2(-half*0.7,-2),Vector2(half*0.7,-2),
		Vector2(half,0),Vector2(half*0.7,2),Vector2(-half*0.7,2)]),Color("f2efe8"))

func _feeder() -> void:
	draw_line(Vector2(-2,15),Vector2(-2,22),Color("c28330"),2,true)
	draw_line(Vector2(1,15),Vector2(1,22),Color("f1ede2"),2,true)
	draw_rect(Rect2(-7,7,14,8),Color("383c40"))
	draw_rect(Rect2(-5,12,10,6),Color("a76821"))
	draw_rect(Rect2(-5,13,10,3),AMBER)
