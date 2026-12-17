extends Control
## This view reads the common collection only. Construction and vehicle
## placement are the only places where a board's usage can reduce availability.
signal request_kit()
signal request_expansion()
signal tab_selected(index: int)
signal use_vehicle()

const Style := preload("res://scripts/ui/dcc_style.gd")
const Badge := preload("res://scripts/ui/rs1_badge.gd")
const Layout := preload("res://scripts/construction/layout.gd")
const Scenery := preload("res://scripts/construction/scenery_catalog.gd")
const Art := preload("res://scripts/ui/scenery_art.gd")
const Route := preload("res://scripts/railway/starter_route.gd")
const Stock := preload("res://assets/stock.json")
const TABS := ["套装","车辆","轨件","景物"]
const ROWS := 6
var border := Style.LINE if Style.light else Color("3c4142")

var tab := 0
var page := 0
var owned := {}
var kit := false
var route := Route.new()
var codes := []
var keys := {}
var loco := Control.new()
var thumbnails := []

# Use the same drawn parts and proportions as the tray on the table.
class TrackArt extends "res://scripts/ui/parts_tray.gd":
	var code := ""
	func _draw() -> void:
		if code:
			_icon(Vector2.ZERO,140,code,DATA.data.pieces[code])

func setup(profile, has_kit: bool, vehicles: bool, initial_tab := -1) -> void:
	size = Vector2(1024,488)
	kit = has_kit
	# Until browser sync succeeds the claim must remain available for retry.
	owned = profile.owned.duplicate() if kit else {}
	route.build()
	codes = route.counts.keys()
	for code in Route.DATA.data.pieces:
		if not route.counts.has(code):
			codes.append(code)
	for i in TABS.size():
		_button("tab%d" % i,TABS[i],Rect2(i*110,0,106,44),_select.bind(i))
	_button("kit","打开首盒",Rect2(666,423,330,44),request_kit.emit)
	_button("expansion","领取免费扩展" if kit else "先打开首盒",Rect2(666,423,330,44),
		request_expansion.emit if kit else request_kit.emit)
	_button("vehicle","选择沙盘",Rect2(666,423,330,44),use_vehicle.emit)
	_button("parts","查看轨件",Rect2(666,423,330,44),_select.bind(2))
	_button("prev","上一页",Rect2(760,443,86,40),_turn.bind(-1))
	_button("next","下一页",Rect2(938,443,86,40),_turn.bind(1))
	loco.mouse_filter = MOUSE_FILTER_IGNORE
	loco.position = Vector2(45,174)
	loco.scale = Vector2.ONE*2.85
	loco.draw.connect(Badge.draw.bind(loco,Vector2.ZERO,false))
	add_child(loco)
	for i in ROWS:
		var art := TrackArt.new()
		art.mouse_filter = MOUSE_FILTER_IGNORE
		add_child(art)
		thumbnails.append(art)
	_select(initial_tab if initial_tab >= 0 else (1 if vehicles else 0))

func disable_grants() -> void:
	keys.kit.disabled = true
	keys.expansion.disabled = true

func _button(id: String, title: String, box: Rect2, callback: Callable) -> void:
	var b := Button.new()
	b.name = id
	b.text = title
	b.position = box.position
	b.size = box.size
	b.mouse_default_cursor_shape = CURSOR_POINTING_HAND
	b.add_theme_font_override("font",Style.FONT)
	b.add_theme_font_size_override("font_size",16)
	b.pressed.connect(callback)
	Style.button(b,"soft" if id in ["prev","next"] else "gold")
	add_child(b)
	keys[id] = b

func _select(index: int) -> void:
	tab = index
	tab_selected.emit(tab)
	for i in TABS.size():
		Style.button(keys["tab%d" % i],"active" if i == tab else "dock")
	keys.kit.visible = tab == 0 and not kit
	keys.expansion.visible = tab == 3 and not owned.has(Layout.BENCH)
	keys.parts.visible = tab == 0 and kit
	keys.vehicle.visible = tab == 1
	keys.prev.visible = tab == 2
	keys.next.visible = tab == 2
	loco.visible = tab == 1
	_turn(0)

func _pages() -> int:
	return ceili(codes.size()/float(ROWS))

func _turn(direction: int) -> void:
	page = clampi(page+direction,0,_pages()-1)
	keys.prev.disabled = page == 0
	keys.next.disabled = page == _pages()-1
	for i in ROWS:
		var art: TrackArt = thumbnails[i]
		var index := page*ROWS+i
		art.visible = tab == 2 and index < codes.size()
		if art.visible:
			art.code = codes[index]
			art.position = Vector2(92,133+i*54)
			art.queue_redraw()
	queue_redraw()

func _gui_input(event: InputEvent) -> void:
	if tab != 2 or not event is InputEventMouseButton or not event.pressed:
		return
	if event.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
		_turn(1 if event.button_index == MOUSE_BUTTON_WHEEL_DOWN else -1)
		accept_event()

func _text(x: float, y: float, message: String, px := 16, ink := Style.TEXT, numeric := false) -> void:
	draw_string(Style.DIGITS if numeric else Style.FONT,Vector2(x,y),message,HORIZONTAL_ALIGNMENT_LEFT,-1,px,ink)

func _draw() -> void:
	if keys.is_empty():
		return
	draw_rect(Rect2(0,44,1024,1),Style.LINE)
	draw_rect(Rect2(tab*110+12,43,82,3),Style.AMBER)
	_text(837,28,"所有沙盘共享持有量",15,Style.DIM)
	if tab == 2:
		_tracks()
		return
	draw_style_box(Style.surface(Style.WELL,7,border),Rect2(0,66,614,422))
	draw_style_box(Style.surface(Style.CASE,7,border),Rect2(638,66,386,422))
	match tab:
		0: _starter()
		1: _vehicle()
		3: _scenery()

func _heading(label: String, title: String, caption: String) -> void:
	_text(26,105,label,15,Style.DIM)
	_text(26,459,caption,18)
	_text(666,124,title,29)
	draw_rect(Rect2(666,146,330,1),Style.LINE)

func _field(i: int, label: String, value: String, ink := Style.TEXT) -> void:
	var y := 182+38*i
	_text(666,y,label,16,Style.DIM)
	_text(996-Style.FONT.get_string_size(value,HORIZONTAL_ALIGNMENT_LEFT,-1,17).x,y,value,17,ink)

func _starter() -> void:
	_heading("M1-PC    /    "+Route.DATA.data.ovals["M1-PC"].item,
		"M1-PC 基础套装","%d 节轨件     /     全长 %.2f m" % [route.parts.size(),route.length])
	# Project the actual 16-piece recipe. Leave narrow seams at each joint.
	var scale_px := 492.0/(route.straight+route.radius*2)
	for part in route.parts:
		var path := PackedVector2Array()
		for i in 25:
			var point := route.sample(part.start+lerpf(0.45,part.length-0.45,i/24.0))
			path.append(Vector2(307,265)+Vector2(point.x,point.z)*scale_px)
		draw_polyline(path,Color("666b6c"),12,true)
		draw_polyline(path,Color("c9ccc8"),7,true)
		draw_polyline(path,Color("45494b"),4,true)
		if part.info.role in ["feeder","rerailer"]:
			draw_rect(Rect2(path[12]-Vector2(8,10),Vector2(16,20)),Style.AMBER,false,2)
	_text(247,276,"R%d   /   %d°" % [Route.DATA.data.pieces[Layout.CURVE].radius_mm,
		Route.DATA.data.pieces[Layout.CURVE].angle_deg],24,Style.TEXT,true)
	_text(666,178,"盒内清单",15,Style.DIM)
	_text(922,178,"已入库" if kit else "未领取",15,Style.AMBER)
	for i in route.counts.size():
		var code: String = codes[i]
		_text(666,215+i*34,code,17)
		_text(952,215+i*34,"× %d" % route.counts[code],17,Style.DIM)

func _vehicle() -> void:
	var spec: Dictionary = Stock.data[0]
	_heading("C&NW    /    1066",spec.name,"柴油机车     /     游戏赠车")
	draw_rect(Rect2(39,346,536,3),Color("b6bcbc"))
	draw_rect(Rect2(39,352,536,1),Style.LINE)
	_field(0,"车号","C&NW 1066")
	_field(1,"最高速度","%.1f km/h" % spec.max_speed_kmh)
	_field(2,"车钩间距","%.2f m" % spec.coupler_span_m)
	_field(3,"轨距","%.3f m" % (spec.gauge_mm/1000.0))
	_field(4,"持有","1 台",Style.AMBER)
	_text(666,393,"每张沙盘都能放置这台机车。",16,Style.DIM)

func _scenery() -> void:
	var claimed := owned.has(Layout.BENCH)
	_text(22,104,"建筑与景物",18)
	_text(413,104,"创意模式下全部可用",16,Style.DIM)
	var i := 0
	for group in Scenery.GROUPS:
		for code in group:
			var corner := Vector2(21+(i%3)*194,126+floori(i/3.0)*174)
			draw_style_box(Style.surface(Style.CASE,5,border),Rect2(corner,Vector2(184,162)))
			Art.draw(self,corner+Vector2(92,49),172,code,1.35)
			draw_string(Style.FONT,corner+Vector2(0,111),Scenery.LABELS[code],HORIZONTAL_ALIGNMENT_CENTER,184,18,Style.TEXT)
			var caption := "仅限创意模式"
			if code == Layout.BENCH:
				caption = "持有 %d 张" % owned[code] if claimed else "免费扩展"
			draw_string(Style.FONT,corner+Vector2(0,139),caption,HORIZONTAL_ALIGNMENT_CENTER,184,15,
				Style.AMBER if code == Layout.BENCH else Style.DIM)
			i += 1
	_text(666,124,"免费扩展",29)
	draw_rect(Rect2(666,146,330,1),Style.LINE)
	_field(0,"站前长椅","1 张")
	_field(1,"S124PC 直轨","2 节")
	_field(2,"领取状态","已入库" if claimed else "未领取",Style.AMBER)
	draw_rect(Rect2(666,287,330,1),Style.LINE)
	_text(666,325,"每份收藏限领一次，各沙盘独立使用。",16,Style.DIM)
	if not kit:
		_text(666,359,"打开 M1-PC 首盒后即可领取。",16,Style.DIM)
	elif claimed:
		_text(666,371,"在「建造 → 建筑与景物 → 小物件」",16)
		_text(666,401,"中选择站前长椅，点击桌面摆放。",16)

func _tracks() -> void:
	var headers := {180:"轨件",332:"品番",460:"类别",611:"N 规格",793:"铁路尺寸",942:"持有"}
	for x in headers:
		_text(x,89,headers[x],15,Style.DIM)
	for i in ROWS:
		var index := page*ROWS+i
		if index >= codes.size():
			break
		var code: String = codes[index]
		var spec: Dictionary = Route.DATA.data.pieces[code]
		var qty: int = owned.get(code,0)
		var y := 139+i*54
		draw_rect(Rect2(0,y-33,1024,53),Style.CASE if i%2 == 0 else Style.DOCK)
		_text(180,y,code,17)
		_text(332,y,spec.item,16,Style.DIM)
		var category := "弯轨" if spec.kind == "curve" else "直轨"
		if spec.role == "feeder":
			category = "供电轨"
		elif spec.role == "rerailer":
			category = "复轨器"
		_text(460,y,category,16,Style.DIM)
		if spec.kind == "curve":
			_text(611,y,"R%d  /  %d°" % [spec.radius_mm,spec.angle_deg])
			_text(793,y,"R%.2f m" % spec.radius_m)
		else:
			_text(611,y,"%d mm" % spec.length_mm)
			_text(793,y,"%.2f m" % spec.length_m)
		_text(942,y,"× %d" % qty,17,Style.AMBER if qty else Style.DISABLED)
	_text(0,470,"%d 种轨件    /    创意模式可使用全部轨件" % codes.size(),15,Style.DIM)
	_text(872,470,"%d / %d" % [page+1,_pages()],16)
