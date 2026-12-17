extends Control
const PowerPack := preload("res://scripts/ui/power_pack.gd")
const FONT := preload("res://assets/Label.otf")
const PAPER := Color("fffaf0")
const INK := Color("123e36")
const PALE := Color("b9d1c7")
const MUTED := Color("567069")
const GOLD := Color("ffd184")
const ORANGE := Color("b3441e")
const SIDE := 332.0
var app: Node
var bar := HBoxContainer.new()
var top := HBoxContainer.new()
var sidebar_width := 0.0
var signature := ""
var panel: Panel
var factor := 1.0
var pack: Control
var rebuild := HBoxContainer.new()
var notice := ""
var notice_until := 0

func message(value: String) -> void:
	notice = value
	notice_until = Time.get_ticks_msec() + 2100
	set_process(true)
	queue_redraw()

func _process(_dt: float) -> void:
	if Time.get_ticks_msec() >= notice_until:
		notice = ""
		queue_redraw()
		set_process(false)

func setup(controller: Node) -> void:
	app = controller
	mouse_filter = MOUSE_FILTER_IGNORE
	for box in [bar,top]:
		add_child(box)
		box.add_theme_constant_override("separation",8)
	panel = Panel.new()
	panel.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	add_child(panel)
	panel.add_child(rebuild)
	action(rebuild,"重新拼装",app.show_tray,true)
	if pack == null:
		pack = PowerPack.new()
	add_child(pack)
	pack.setup(app)
	set_process(false)

func action(row: HBoxContainer, title: String, call: Callable, primary := false, tip := "", disabled := false) -> void:
	var btn := Button.new()
	btn.text = title
	btn.tooltip_text = tip
	btn.disabled = disabled
	btn.focus_mode = Control.FOCUS_NONE
	btn.mouse_default_cursor_shape = Control.CURSOR_ARROW if disabled else Control.CURSOR_POINTING_HAND
	btn.add_theme_font_override("font",FONT)
	btn.add_theme_font_size_override("font_size",16)
	btn.custom_minimum_size = Vector2(FONT.get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT,-1,16).x+33,42)
	for state in ["normal","hover","pressed","disabled"]:
		var bg := StyleBoxFlat.new()
		bg.bg_color = GOLD if primary else PAPER
		if state in ["hover","pressed"]:
			bg.bg_color = Color("ffb853") if primary else Color("dcf3df")
		if state == "disabled":
			bg.bg_color = Color("91ada2")
		bg.set_corner_radius_all(8)
		btn.add_theme_stylebox_override(state,bg)
		btn.add_theme_color_override("font_color" if state == "normal" else "font_"+state+"_color",INK)
	btn.pressed.connect(call)
	row.add_child(btn)

func controls() -> void:
	for box in [bar,top]:
		for child in box.get_children():
			box.remove_child(child)
			child.queue_free()
	if app.stage != app.Stage.BOX:
		action(top,"保存",app.manual_save,false,"S")
	action(top,"N 规格" if not app.n_units else "铁路尺寸",app.toggle_units,false,"N")
	match app.stage:
		app.Stage.BOX:
			action(bar,"免费开箱",app.open_box,true)
		app.Stage.TRAY, app.Stage.BUILD:
			if app.stage == app.Stage.BUILD:
				action(bar,"收回盒中",app.show_tray)
				action(bar,"撤回",func(): app.assemble(app.placed-1),false,"",app.placed==0)
			if app.placed < app.route.parts.size():
				action(bar,"铺下一节",func(): app.assemble(app.placed+1))
			action(bar,"一键铺完",func(): app.assemble(app.route.parts.size()),true)
		app.Stage.DRIVE:
			action(top,"收起" if app.inventory else "收藏册",app.toggle_inventory)
			action(top,"全景" if app.following else "跟车",app.toggle_follow,false,"C")
			action(top,"复位",app.reset,false,"0")

func sync() -> void:
	var screen := get_viewport().get_visible_rect().size
	factor = minf(1.25,minf(screen.x/956,screen.y/658))
	scale = Vector2.ONE*factor
	size = screen/factor
	sidebar_width = SIDE*factor if app.inventory else 0.0
	panel.visible = app.inventory
	panel.position = Vector2(size.x-SIDE,0)
	panel.size = Vector2(SIDE,size.y)
	var state := str([app.stage,app.placed,app.inventory,app.n_units,app.following])
	pack.visible = app.stage == app.Stage.DRIVE
	rebuild.visible = app.inventory and pack.visible
	rebuild.position = Vector2(23,596)
	pack.position = Vector2((size.x-sidebar_width/factor-PowerPack.WIDTH)*0.5,size.y-144)
	pack.queue_redraw()
	if signature != state:
		signature = state
		controls()
	var w := size.x-sidebar_width/factor
	for box in [bar,top]:
		box.reset_size()
	top.position = Vector2(w-22-top.size.x,19)
	bar.position = Vector2((w-bar.size.x)/2,size.y-68)
	queue_redraw()

func write(at: Vector2, value: String, px := 16, color := PAPER, width := -1.0, align := HORIZONTAL_ALIGNMENT_LEFT) -> void:
	draw_string(FONT,at,value,align,width,px,color)

func book() -> void:
	var x := size.x-SIDE
	draw_rect(Rect2(x,0,SIDE,size.y),PAPER)
	x += 23
	write(Vector2(x,36),"01    /    我的收藏",15,ORANGE)
	write(Vector2(x,78),"M1-PC",30,INK)
	write(Vector2(x+129,76),"20-854   ·   已开箱",15,MUTED)
	write(Vector2(x,108),"6 种轨件     /     共 16 节     /     已铺 %d" % app.placed,15,INK)
	var y := 132
	for code in app.route.counts:
		var p: Dictionary = app.route.DATA.data.pieces[code]
		var kind: String = {"standard":"弯轨" if p.kind=="curve" else "直轨","feeder":"供电轨","rerailer":"复轨直轨"}[p.role]
		draw_line(Vector2(x,y), Vector2(x+SIDE-46,y),Color("dddace"),1)
		write(Vector2(x,y+23),code+"   "+kind,16,INK)
		write(Vector2(x+239,y+23),"× %d" % app.route.counts[code],16,ORANGE)
		var model := "%.0f mm" % p.length_mm if p.kind=="straight" else "R%.0f mm" % p.radius_mm
		var real := "%.2f m" % p.length_m if p.kind=="straight" else "R%.2f m" % p.radius_m
		var pair := model+"  /  "+real if app.n_units else real+"  /  "+model
		write(Vector2(x,y+47),p.item+"     "+pair,14,MUTED)
		y += 64
	write(Vector2(x,y+23),"每节弯轨 45°   ·   等效比例 1:160",15,INK)
	write(Vector2(x,y+51),"RS-1 为另配的演示机车",14,MUTED)
	if not pack.visible:
		write(Vector2(x,y+83),"已收藏此盒" if app.saved else "本次收藏未写入本地",14,ORANGE)

func plan_points(i: int) -> PackedVector2Array:
	var part: Dictionary = app.route.parts[i]
	var vertices := PackedVector2Array()
	for j in 13:
		var pos: Vector3 = app.route.sample(part.start+part.length*j/12.0)
		vertices.append(app.camera.unproject_position(pos)/factor)
	return vertices

func hit_next(point: Vector2) -> bool:
	if app.placed >= app.route.parts.size():
		return false
	var vertices := plan_points(app.placed)
	for j in vertices.size()-1:
		if Geometry2D.get_closest_point_to_segment(point/factor,vertices[j],vertices[j+1]).distance_to(point/factor) < 17:
			return true
	return false

func blueprint() -> void:
	for i in range(app.placed,app.route.parts.size()):
		var line := plan_points(i)
		if i == app.placed:
			draw_polyline(line,INK,13,true)
			draw_polyline(line,GOLD,7,true)
			draw_circle(line[0],8,INK)
			draw_circle(line[0],4,GOLD)
		else:
			draw_polyline(line,Color("2d5a4d6e"),4,true)
			draw_circle(line[0],4,INK)
			draw_circle(line[0],2,PAPER)

func cover(w: float) -> void:
	var center := Vector2(w,size.y)*0.5
	var left := center-Vector2(167,66)
	var bg := StyleBoxFlat.new()
	bg.bg_color = PAPER
	bg.shadow_color = Color("54290732")
	bg.shadow_size = 9
	bg.shadow_offset = Vector2(1,5)
	bg.set_corner_radius_all(8)
	draw_style_box(bg,Rect2(left,Vector2(334,132)))
	draw_rect(Rect2(left+Vector2(0,11),Vector2(6,110)),ORANGE)
	write(left+Vector2(21,28),"FIRST LAYOUT     /     N   01",15,ORANGE)
	write(left+Vector2(20,83),"M1-PC",48,INK)
	write(left+Vector2(22,113),"单线基本套装     ·     20-854",16,MUTED)
	var a := left + Vector2(231,64)
	var b := a + Vector2(49,0)
	for r in [21,25]:
		draw_arc(a,r,PI/2,PI*1.5,36,INK,1.6,true)
		draw_arc(b,r,-PI/2,PI/2,36,INK,1.6,true)
		for d in [-r,r]:
			draw_line(a+Vector2(0,d),b+Vector2(0,d),INK,1.6,true)
	draw_circle(b+Vector2(0,23),5,ORANGE)

func _draw() -> void:
	if not app:
		return
	var w := size.x-sidebar_width/factor
	var model: bool = app.n_units
	var loop: float = app.route.units.prototype_m_to_mm(app.route.length) if model else float(app.route.length)
	var length := "%.1f mm" % loop if model else "%.2f m" % loop
	draw_rect(Rect2(0,0,w,80),Color("153830"))
	var foot := 152 if pack.visible else 84
	draw_rect(Rect2(0,size.y-foot,w,foot),Color("153830"))
	draw_rect(Rect2(24,20,5,40),GOLD)
	if not pack.visible or w >= 820:
		write(Vector2(43,33),"RAILWAY    /    01",13,PALE)
	write(Vector2(42,61),"M1-PC" if w < 695 else "M1-PC   单线基本套装",20)
	var caption := ""
	match app.stage:
		app.Stage.BOX:
			cover(w)
			caption = "第一盒    /    16 节轨道    ·    全长 "+length+"    ·    另配 RS-1"
		app.Stage.TRAY:
			caption = "轨件已入册    /    选一键铺完，或按图逐节铺设"
		app.Stage.BUILD:
			if app.placed < app.route.parts.size():
				blueprint()
				caption = "点击高亮轨段    /    已铺 %d / 16    ·    下一节   %s" % [app.placed,app.route.parts[app.placed].code]
		app.Stage.DRIVE:
			var s: float = app.motion.meters
			var trip := "%.1f mm" % app.route.units.prototype_m_to_mm(s) if model else "%.1f m" % s
			if w >= 980:
				var x := (w-PowerPack.WIDTH)*0.25
				write(Vector2(0,size.y-99),"行驶位移",14,PALE,2*x,HORIZONTAL_ALIGNMENT_CENTER)
				write(Vector2(0,size.y-66),trip,21,PAPER,2*x,HORIZONTAL_ALIGNMENT_CENTER)
				write(Vector2(0,size.y-37),"一圈   "+length,14,PALE,2*x,HORIZONTAL_ALIGNMENT_CENTER)
				x = w-x*2+18
				write(Vector2(x,size.y-101),"拖动旋钮调速",16,GOLD)
				write(Vector2(x,size.y-69),"空格启停    F 换向",14,PALE)
				write(Vector2(x,size.y-40),"C 跟车    H 隐藏",14,PALE)
			elif w >= 820:
				write(Vector2(234,50),trip+"    /    "+length,14,PALE)
			else:
				write(Vector2(43,33),"RS-1    /    "+trip,13,PALE)
	if notice:
		caption = notice
	elif app.save_warning:
		caption = app.save_warning
	if app.fault >= 0:
		caption = "第 %d 节入口未对齐，请重新拼装" % (app.fault+1)
	if not caption.is_empty():
		var width := FONT.get_string_size(caption,HORIZONTAL_ALIGNMENT_LEFT,-1,15).x+36
		var y := size.y-foot-24
		var bg := StyleBoxFlat.new()
		bg.bg_color = Color("153830ef")
		bg.set_corner_radius_all(14)
		draw_style_box(bg, Rect2((w-width)/2,y-20,width,31))
		write(Vector2(0,y+1),caption,15,PAPER,w,HORIZONTAL_ALIGNMENT_CENTER)
	if app.inventory:
		book()
