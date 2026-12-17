extends Control
## The tray browses the catalogue. Selection never reserves or places a piece.
const DATA := preload("res://assets/tracks.json")
const Style := preload("res://scripts/ui/dcc_style.gd")
const Catalog := preload("res://scripts/construction/scenery_catalog.gd")
const Art := preload("res://scripts/ui/scenery_art.gd")
const FONT := Style.FONT
const GROUPS := ["轨道","建筑与景物"]
const TABS := [["首盒","直轨","弯轨","特殊件"],["车站","楼房","树木","小物件"]]
const HOUSE := "M2 11l7-6 7 6M4 10v10h10V10M8 20v-6h3v6M16 4h5v16h-4m1-11h3m-3 5h3"
const PER_PAGE := 6
const GAP := 8.0
var _seam: Color:
	get: return Style.LINE if Style.light else Color("525658")
var _shadow: Color:
	get: return Color("d0cfc8") if Style.light else Color("131517")
var _hover_fill: Color:
	get: return Color("e1e1da") if Style.light else Color("383c3f")

var app: Node
var group := 0
var tab: int:
	get: return _tabs[group]
	set(value): _tabs[group] = value
var page: int:
	get: return _pages_by_tab[group][tab]
	set(value): _pages_by_tab[group][tab] = value
var _tabs := [0,0]
var _pages_by_tab := [[0,0,0,0],[0,0,0,0]]
var _catalogue := [[[],[],[],[]],Catalog.GROUPS]
var _symbols := []
var _hot := ""
var _down := ""
var _display := []

func setup(controller: Node) -> void:
	app = controller
	mouse_filter = MOUSE_FILTER_STOP
	mouse_force_pass_scroll_events = false
	mouse_exited.connect(_release)
	visibility_changed.connect(_release)
	_symbols = [Style.icon(Style.SYMBOLS.build),Style.icon(HOUSE)]
	var tracks: Array = _catalogue[0]
	var kit: Dictionary = DATA.data.ovals["M1-PC"]
	for code in ["S248PC",kit.curve] + kit.far_left_to_right + kit.near_left_to_right:
		if code not in tracks[0]:
			tracks[0].append(code)
	for code in DATA.data.pieces:
		var spec: Dictionary = DATA.data.pieces[code]
		var index := 2 if spec.kind == "curve" else (1 if spec.role == "standard" else 3)
		tracks[index].append(code)

func sync(width: float) -> void:
	size = Vector2(width,154)
	# The HUD also syncs during placement drags. Redraw only changed cards.
	var state := [width,group,tab,page,app.part_code,app.session.creative,app.n_units]
	for code in _codes():
		state.append(_available(code))
	if state != _display:
		_display = state
		queue_redraw()

func _codes() -> Array:
	return _catalogue[group][tab].slice(page*PER_PAGE,(page+1)*PER_PAGE)

# Copying from the board should reveal the source without clearing the new tool.
func reveal(code: String) -> void:
	var target := 1 if Catalog.LABELS.has(code) else 0
	var sections: Array = _catalogue[target]
	var section: int = _tabs[target]
	if code not in sections[section]:
		section = sections.find_custom(func(row): return code in row)
	if section >= 0:
		group = target
		tab = section
		page = floori(sections[tab].find(code)/float(PER_PAGE))
		sync(size.x)

func _available(code: String) -> int:
	var counts: Dictionary = app.session.path.get("counts",{})
	return maxi(0,app.session.owned.get(code,0)-counts.get(code,0))

func _pages() -> int:
	return ceili(_catalogue[group][tab].size()/float(PER_PAGE))

func _span() -> float:
	return size.x-28

func _group_rect(index: int) -> Rect2:
	return Rect2(14,4,88,38) if index == 0 else Rect2(106,4,134,38)

func _tab_rect(index: int) -> Rect2:
	var stride := minf(90,(size.x-416)/4.0)
	return Rect2(262+index*stride,6,stride-4,34)

func _arrow(direction: int) -> Rect2:
	return Rect2(size.x-14-(36 if direction>0 else 134),7,36,32)

func _tile(index: int) -> Rect2:
	var step := (_span()+GAP)/PER_PAGE
	return Rect2(14+index*step,46,step-GAP,96)

# Viewport coordinates include the workshop's responsive HUD transform.
func tile_center(code: String) -> Vector2:
	var i := _codes().find(code)
	return get_global_transform_with_canvas()*_tile(i).get_center() if i >= 0 else Vector2(-1,-1)

func group_center(index: int) -> Vector2:
	return get_global_transform_with_canvas()*_group_rect(index).get_center()

func tab_center(index: int) -> Vector2:
	return get_global_transform_with_canvas()*_tab_rect(index).get_center()

func page_center(direction: int) -> Vector2:
	return get_global_transform_with_canvas()*_arrow(direction).get_center()

func _hit(at: Vector2) -> String:
	for i in GROUPS.size():
		if _group_rect(i).has_point(at):
			return GROUPS[i]
	for i in TABS[group].size():
		if _tab_rect(i).has_point(at):
			return TABS[group][i]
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
	var before := [group,tab,page]
	if target in GROUPS:
		group = GROUPS.find(target)
	elif target in TABS[group]:
		tab = TABS[group].find(target)
	elif target in ["prev","next"]:
		page = clampi(page+(-1 if target == "prev" else 1),0,_pages()-1)
	elif target:
		app.pick_part(target)
	if before != [group,tab,page]:
		app.clear_selection()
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
	draw_rect(Rect2(Vector2.ZERO,size),Style.CASE)
	draw_rect(Rect2(0,0,size.x,1),_shadow)
	draw_rect(Rect2(0,1,size.x,1),_seam)
	for i in GROUPS.size():
		var rect := _group_rect(i)
		var active := i == group
		var tint := Style.AMBER if active else Style.DIM
		if _hot == GROUPS[i]:
			_plate(rect,_shadow if _down == _hot else _hover_fill,_seam)
		if active:
			draw_rect(Rect2(rect.position+Vector2(6,35),Vector2(rect.size.x-12,3)),Style.AMBER)
		draw_texture_rect(_symbols[i],Rect2(rect.position+Vector2(11,9),Vector2(20,20)),false,tint)
		_label(rect.grow_side(SIDE_LEFT,-38),25,GROUPS[i],16,tint,HORIZONTAL_ALIGNMENT_LEFT)
	draw_rect(Rect2(250,11,1,24),_seam)
	for i in TABS[group].size():
		var rect := _tab_rect(i)
		var title: String = TABS[group][i]
		if i == tab or _hot == title:
			var active := Color("d5d6ce") if Style.light else Color("43494c")
			var fill := active if i == tab else _hover_fill
			_plate(rect,_shadow if _down == title else fill,_seam if i == tab else fill)
		_label(rect,23,title,16,Style.TEXT if i == tab else Style.DIM)
	if _pages() > 1:
		_pager()
	var codes := _codes()
	for i in codes.size():
		_card(_tile(i),codes[i])

func _pager() -> void:
	var right := size.x-14
	if right-232 > _tab_rect(3).end.x:
		_label(Rect2(right-232,7,86,32),21,"滚轮翻页",14,Style.DIM)
	_label(Rect2(right-98,7,62,32),21,"%d / %d" % [page+1,_pages()],14,Style.TEXT)
	for direction in [-1,1]:
		var enabled: bool = page+direction >= 0 and page+direction < _pages()
		var target := "prev" if direction < 0 else "next"
		var rect := _arrow(direction)
		var fill := Style.WELL if Style.light else Color("3b3e42")
		var edge := _seam
		var ink := Style.TEXT
		if not enabled:
			fill = Style.CASE if Style.light else Color("202325")
			edge = _shadow if Style.light else Color("373b3e")
			ink = Style.DISABLED if Style.light else Color("686c70")
		elif _hot == target:
			var hover := _hover_fill if Style.light else Color("515457")
			fill = _shadow if _down == target else hover
		_plate(rect,fill,edge)
		var mid := rect.get_center()
		for side in [-1,1]:
			draw_line(mid+Vector2(-3*direction,6*side),mid+Vector2(3*direction,0),ink,2,true)

func _measure(spec: Dictionary) -> String:
	if spec.kind == "curve":
		if app.n_units:
			return "R%d · %d°" % [spec.radius_mm,spec.angle_deg]
		return "R%.2f m" % spec.radius_m
	return "%d mm" % spec.length_mm if app.n_units else "%.2f m" % spec.length_m

func _card(rect: Rect2, code: String) -> void:
	var selected: bool = code == app.part_code
	var bg := Style.WELL if Style.light else Color("2b2e30")
	if selected:
		bg = Color("fff0d3") if Style.light else Color("37352d")
	var edge := Style.AMBER if selected else _seam
	if _hot == code:
		bg = bg.darkened(0.035) if Style.light else bg.lightened(0.075)
		if not selected:
			edge = Style.DIM if Style.light else Color("83878b")
	if _down == code:
		bg = bg.darkened(0.08 if Style.light else 0.18)
	_plate(Rect2(rect.position+Vector2(0,2),rect.size),_shadow,_shadow)
	_plate(rect,bg,edge,2 if selected else 1)
	if not selected:
		draw_rect(Rect2(rect.position+Vector2(5,1),Vector2(rect.size.x-10,1)),Color("ffffff14"))
	var tight := rect.size.x < 129
	var pad := 6 if tight else 9
	var scenery := Catalog.LABELS.has(code)
	var count := _available(code)
	var note := "无限" if app.session.creative else "×%d" % count
	if scenery and not app.session.creative and code != Catalog.BENCH:
		note = "创意"
	var qty_px := 12 if tight else 14
	var width := FONT.get_string_size(note,HORIZONTAL_ALIGNMENT_LEFT,-1,qty_px).x+6
	var badge := Rect2(rect.end.x-pad-width,rect.position.y+6,width,20)
	if selected:
		_plate(badge,Style.GOLD,Style.GOLD)
	var dim := Style.DIM
	if not count and not app.session.creative:
		dim = Color("656962") if Style.light else Color("a9acae")
	_label(badge,15,note,qty_px,Style.ON_GOLD if selected else dim)
	if scenery:
		Art.draw(self,rect.get_center()+Vector2(0,-7),rect.size.x,code)
		_label(rect,86,Catalog.LABELS[code],16,Style.AMBER if selected else Style.TEXT)
		return
	# At 708 px the longest SKU shares a 106 px card with the quantity.
	var title := Rect2(rect.position+Vector2(pad,0),Vector2(rect.size.x-2*pad-width-2,26))
	var px := 14 if tight else 16
	while px > 11 and FONT.get_string_size(code,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x > title.size.x:
		px -= 1
	_label(title,21,code,px,Style.TEXT,HORIZONTAL_ALIGNMENT_LEFT)
	var spec: Dictionary = DATA.data.pieces[code]
	_icon(rect.get_center(),rect.size.x,code,spec)
	_label(rect.grow(-pad),85-pad,_measure(spec),14,Style.DIM,HORIZONTAL_ALIGNMENT_LEFT)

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
	draw_rect(Rect2(-5,13,10,3),Color("f4b458"))
