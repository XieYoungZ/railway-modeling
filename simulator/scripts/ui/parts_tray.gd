extends Control
## The tray browses the catalogue. Selection never reserves or places a piece.
const DATA := preload("res://assets/tracks.json")
const FONT := preload("res://assets/Label.otf")
const TABS := ["首盒","直轨","弯轨","特殊"]
const PER_PAGE := 6
const GAP := 8.0
const PINE := Color("102f2c")
const PAPER := Color("fffaf0")
const GOLD := Color("f8bd62")
const PALE := Color("b9d1c7")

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
	var state := [width,tab,page,app.part_code,app.session.creative]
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

func _plate(rect: Rect2, color: Color) -> void:
	var style := StyleBoxFlat.new()
	style.bg_color = color
	style.set_corner_radius_all(7)
	draw_style_box(style,rect)

func _label(rect: Rect2, baseline: float, text: String, px: int, ink: Color) -> void:
	draw_string(FONT,rect.position+Vector2(0,baseline),text,HORIZONTAL_ALIGNMENT_CENTER,rect.size.x,px,ink)

func _draw() -> void:
	if not app:
		return
	draw_rect(Rect2(Vector2.ZERO,size),PINE)
	for i in TABS.size():
		var rect := _tab_rect(i)
		var active := i == tab
		if active or _hot == TABS[i]:
			_plate(rect,Color("2c5049") if active else Color("1c423d"))
		_label(rect,22,"%s  %d" % [TABS[i],groups[i].size()],15,GOLD if active else PAPER)
	var right := (size.x+_span())*0.5
	if _pages() > 1:
		_label(Rect2(right-232,7,86,32),21,"滚轮翻页",14,PALE)
	_label(Rect2(right-98,7,62,32),21,"%d / %d" % [page+1,_pages()],14,PAPER)
	for direction in [-1,1]:
		var enabled: bool = page+direction >= 0 and page+direction < _pages()
		var target := "prev" if direction < 0 else "next"
		var rect := _arrow(direction)
		_plate(rect,Color("356259") if _hot == target else Color("20433d"))
		var mid := rect.get_center()
		for side in [-1,1]:
			draw_line(mid+Vector2(-3*direction,6*side),mid+Vector2(3*direction,0),PAPER if enabled else Color("54726a"),2,true)
	var codes := _codes()
	for i in codes.size():
		_card(_tile(i),codes[i])

func _card(rect: Rect2, code: String) -> void:
	var selected: bool = code == app.part_code
	var bg := GOLD if selected else (PAPER if _hot == code else Color("e9ece1"))
	if _down == code:
		bg = bg.darkened(0.09)
	_plate(rect,bg)
	var mid := rect.get_center()
	_icon(Vector2(mid.x,rect.position.y+24),rect.size.x,code)
	_label(rect,61,code,15,PINE)
	var count := _available(code)
	var note := "无限" if app.session.creative else "可用  %d" % count
	var ink := Color("176252") if count or app.session.creative else Color("626b64")
	_label(rect,83,note,14,PINE if selected else ink)
	if selected:
		var p := rect.position+Vector2(rect.size.x-11,11)
		draw_circle(p,7,PINE,true,-1,true)
		draw_polyline(PackedVector2Array([p+Vector2(-3,0),p+Vector2(-1,2),p+Vector2(3,-2)]),GOLD,1.6,true)

# Keep the catalogue angle. Compress lengths slightly to keep short pieces
# legible at the narrowest window. Both rails follow the same circular bed.
func _icon(center: Vector2, width: float, code: String) -> void:
	var spec: Dictionary = DATA.data.pieces[code]
	var angle := deg_to_rad(spec.get("angle_deg",0))
	var mm: float = spec.radius_mm*angle if angle else spec.length_mm
	var length := minf(115,width-26)*sqrt(mm/280.0)
	var steps := maxi(4,roundi(length/5))
	var path := PackedVector2Array()
	var left := PackedVector2Array()
	var right := PackedVector2Array()
	var sleepers := PackedVector2Array()
	var radius := length/angle if angle else 0.0
	for i in steps+1:
		var t := float(i)/steps-0.5
		var normal := Vector2(-sin(t*angle),cos(t*angle))
		var point := center+Vector2(length*t,0)
		if angle:
			point = center+Vector2(-normal.x,(1+cos(angle/2))*0.5-normal.y)*radius
		path.append(point)
		left.append(point-normal*4.5)
		right.append(point+normal*4.5)
		if i > 0 and i < steps:
			sleepers.append(point-normal*7.5)
			sleepers.append(point+normal*7.5)
	draw_polyline(path,Color("47534e"),20,true)
	draw_polyline(path,Color("939d96"),18,true)
	draw_multiline(sleepers,Color("d1d0bf") if code.ends_with("PC") else Color("57473a"),2.6,true)
	if spec.role == "feeder":
		draw_rect(Rect2(center+Vector2(-6,6),Vector2(12,8)),PINE)
		draw_rect(Rect2(center+Vector2(-4,9),Vector2(8,3)),GOLD)
	elif spec.role == "rerailer":
		var end := length*0.44
		for sign_y in [-1,1]:
			draw_polyline(PackedVector2Array([center+Vector2(-end,0),center+Vector2(-end*0.55,sign_y*2),
				center+Vector2(end*0.55,sign_y*2),center+Vector2(end,0)]),Color("faf2d9"),2,true)
	for rail in [left,right]:
		draw_polyline(rail,Color("253432"),3.5,true)
		draw_polyline(rail,Color("f9fcf9"),1.4,true)
