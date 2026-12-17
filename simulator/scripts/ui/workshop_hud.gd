extends "res://scripts/ui/starter_hud.gd"
## Screen-space guides follow the actual rail endpoints and RS-1 couplers.
const Badge := preload("res://scripts/ui/rs1_badge.gd")
const WIDTH := 302.0
const Handset := preload("res://scripts/ui/dcc_handset.gd")
const Dock := preload("res://scripts/ui/dcc_dock.gd")
const Finish := preload("res://scripts/ui/dcc_style.gd")
const PINE := Finish.WELL
const DEEP := Finish.LINE
const DIM := Finish.DIM
const ACCENT := Finish.AMBER
const MINT := Color("94e4c3") # Valid placement only
const INVALID := Finish.ERROR
const TRAY_HEIGHT := 154.0
var dock := Dock.new()
const Tray := preload("res://scripts/ui/parts_tray.gd")
const Snap := preload("res://scripts/construction/track_snap.gd")
const Layout := preload("res://scripts/construction/layout.gd")
var tray := Tray.new()
var buttons := {}
var w := 0.0
var was_editing := false
var was_folded := false

func setup(controller: Node) -> void:
	pack = Handset.new()
	super.setup(controller)
	pack.changed.connect(handset_changed)
	rebuild.hide()
	add_child(tray)
	tray.setup(app)
	key("trial","首盒试车",app.try_kit,"铺好 M1-PC，放上 RS-1 并打开跟车视角")
	key("parts","零件",app.switch_tool.bind("parts"))
	key("creative","创意模式",app.builder.mode.bind(true),"无限使用轨件，不改变收藏")
	key("limited","套装模式",app.builder.mode.bind(false),"按本盘剩余数量铺设")
	key("rotate","旋转  R",app.builder.rotate,"R 旋转 15°，Shift + R 反向")
	key("flip","换端  F",app.builder.swap_ends,"切换 A / B 端，改变弯轨方向")
	key("magnet","吸附  T",app.builder.toggle_snap,"T 切换端口吸附")
	key("move","移动  G",func(): app.builder.set_move(not app.builder.move_tool),"G 切换铺轨与移动")
	key("take","收回轨件",app.builder.remove,"Delete")
	panel.mouse_force_pass_scroll_events = false
	key("save","保存",app.manual_save,"S")
	key("units","N 规格",app.toggle_units,"N")
	key("all","全景",app.show_all,"Esc")
	key("follow","跟车",app.toggle_follow,"C")
	key("rails","换轨",app.switch_tool.bind("track"))
	key("seat","长椅",app.switch_tool.bind("bench"))
	key("network","线路",app.switch_tool.bind("network"),"收车、拆轨、清空或重铺 M1-PC")
	key("train","收车",app.toggle_train)
	key("vehicle","车辆",app.placement.begin,"选择 RS-1 的上轨位置")
	key("face","翻转车头    F",app.placement.flip)
	key("drop","确认放车",app.placement.commit,"Enter")
	key("back","取消",app.placement.cancel,"Esc")
	key("collect","收回机车",app.toggle_train,"Delete")
	key("clear","清空",app.plan_layout.bind("clear"))
	key("example","分段示例",app.plan_layout.bind("example"))
	key("kit","重铺首盒",app.plan_layout.bind("kit"))
	key("get","领取免费扩展",app.claim)
	key("inspect","近看",app.focus_selection)
	key("turn","旋转 15°",app.rotate_bench,"R")
	key("remove","收回",app.remove_bench,"Delete")
	key("ok","确认换轨",app.confirm,"Enter")
	key("cancel","取消",app.cancel,"Esc")
	key("undo","撤销",app.undo,"Ctrl + Z")
	key("redo","重做",app.undo.bind(true),"Ctrl + Y")

	add_child(dock)
	dock.setup(app,self)

func key(id: String, title: String, call: Callable, hint := "") -> void:
	var b := Button.new()
	b.text = title
	b.name = id
	b.focus_mode = Control.FOCUS_NONE
	b.mouse_force_pass_scroll_events = false
	b.tooltip_text = hint
	b.add_theme_font_override("font",FONT)
	b.add_theme_font_size_override("font_size",15)
	b.pressed.connect(call)
	add_child(b)
	buttons[id] = b

func show_key(id: String, x: float, y: float, width: float, tone := "soft", enabled := true, height := 38) -> void:
	var b: Button = buttons[id]
	b.visible = true
	b.position = Vector2(x,y)
	b.size = Vector2(width,height)
	b.disabled = not enabled
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if enabled else Control.CURSOR_ARROW
	Finish.button(b,tone)

func handset_changed() -> void:
	position_pack()
	if pack.dismissed or not pack.visible:
		dock.sync()
	if not app.editor and app.zoom <= 1.0:
		app.update_camera()

func open_handset(reset_position := false) -> void:
	pack.dismissed = false
	was_folded = false
	pack.set_compact(false)
	if reset_position:
		pack.offset_from_home = Vector2.ZERO
	if app.editor:
		app.set_editor(false)
	else:
		app.refresh()

func position_pack() -> void:
	pack.visible = app.on_rails() and not pack.dismissed and not app.placement.active and (not app.editor or pack.pinned)
	if not pack.visible:
		return
	if app.editor and pack.folded:
		pack.position = Vector2(20,size.y-Dock.HEIGHT-23)
		return
	var home := Vector2(26,size.y-pack.size.y-26)
	if app.editor:
		home = Vector2(20,84)
	var at: Vector2 = home+pack.offset_from_home
	var limit := size.y-pack.size.y-bottom_margin()
	if not app.editor and at.x+pack.size.x < w-Dock.WIDTH-32:
		limit = size.y-pack.size.y-14
	pack.position = Vector2(clampf(at.x,10,w-pack.size.x-10),clampf(at.y,68,limit))
	pack.queue_redraw()

func bottom_margin() -> float:
	return Dock.BOTTOM+(TRAY_HEIGHT if app.editor else 0.0)

func vehicle_card_visible() -> bool:
	return app.editor and not tray.visible and (not app.on_rails() or app.placement.active or app.tool=="network")

func sync() -> void:
	var screen := get_viewport().get_visible_rect().size
	factor = clampf(minf(screen.x/1030,screen.y/740),0.01,1.8)
	scale = Vector2.ONE*factor
	size = screen/factor
	sidebar_width = WIDTH*factor if app.editor else 0.0
	w = size.x-sidebar_width/factor
	panel.visible = app.editor
	panel.position = Vector2(w,0)
	panel.size = Vector2(WIDTH,size.y)
	var parts: bool = app.editor and app.tool == "parts"
	tray.visible = parts
	tray.position = Vector2(0,size.y-TRAY_HEIGHT-Dock.BOTTOM)
	if parts:
		tray.sync(w)
	if was_editing != app.editor:
		if app.editor:
			was_folded = pack.folded
			if pack.pinned:
				pack.set_compact(true)
		else:
			pack.set_compact(was_folded)
		was_editing = app.editor
	position_pack()
	for id in buttons:
		if buttons[id].get_parent()==self:
			buttons[id].visible = false
	dock.sync()
	if app.can_try_kit():
		show_key("trial",22,size.y-75,148,"gold",true,44)
	if app.editor:
		var rail: bool = app.tool == "track"
		var network: bool = app.tool == "network"
		var selected: bool = not app.intent.is_empty()
		var has_bench: bool = app.session.layout.props.has("bench1")
		var x := w+20
		show_key("parts",x,78,49,"ink" if parts else "soft")
		show_key("network",x+53,78,49,"ink" if network else "soft")
		show_key("vehicle",x+106,78,50,"ink" if app.placement.active else "soft")
		show_key("rails",x+160,78,49,"ink" if rail else "soft")
		show_key("seat",x+213,78,49,"ink" if app.tool == "bench" else "soft")
		if app.placement.active:
			show_key("face",x,360,262,"gold",true,44)
			show_key("drop",x,416,165,"ink",not app.placement.target.is_empty() and not app.placement.problem,42)
			show_key("back",x+175,416,87,"soft",true,42)
			show_key("collect",x,size.y-110,262,"soft",app.on_rails())
			queue_redraw()
			return
		show_key("undo",x,size.y-110,127,"soft",not app.session.past.is_empty())
		show_key("redo",x+135,size.y-110,127,"soft",not app.session.future.is_empty())
		if parts:
			parts_buttons(x)
			queue_redraw()
			return
		if network:
			buttons.train.text = "收车" if app.on_rails() else "放车"
			var can_toggle: bool = not app.motion.running and app.placed > 0
			show_key("train",x,363,262,"gold",can_toggle,42)
			show_key("clear",x,417,60,"soft",app.placed > 0 or has_bench)
			show_key("example",x+68,417,93)
			show_key("kit",x+169,417,93)
		elif not app.session.claimed() and not app.session.creative:
			show_key("get",x,363,262,"gold",true,42)
		elif rail:
			show_key("inspect",x,365,262,"soft",selected)
		else:
			show_key("inspect",x,365,73,"soft",selected or has_bench)
			show_key("turn",x+81,365,100,"soft",selected or has_bench)
			show_key("remove",x+189,365,73,"soft",has_bench)
		if network:
			buttons.ok.text = {"clear":"确认清空","kit":"确认重铺","example":"确认试铺","remove":"确认拆除"}.get(app.intent.get("action",""),"确认")
		else:
			buttons.ok.text = "确认放置" if not rail else ("合并长轨" if app.intent.get("action") == "merge" else "确认换轨")
		show_key("ok",x,size.y-181,169,"ink",selected and app.problem.is_empty(),42)
		show_key("cancel",x+177,size.y-181,85,"soft",selected,42)
	queue_redraw()

func on_board(at: Vector2) -> bool:
	var p := at/factor
	if pack.visible and pack.get_rect().has_point(p):
		return false
	if dock.sheet.visible and dock.sheet.get_rect().has_point(p):
		return false
	return Rect2(0,Dock.HEADER,w,size.y-Dock.HEADER-bottom_margin()).has_point(p)

func box(rect: Rect2, color: Color, radius := 8) -> void:
	var style := StyleBoxFlat.new()
	style.bg_color = color
	style.set_corner_radius_all(radius)
	draw_style_box(style,rect)

func rail_icon(x: float, y: float, length: float, color: Color) -> void:
	var count := maxi(4,roundi(length/8))
	for i in count:
		var a := x+length*(i+0.5)/count
		draw_rect(Rect2(a-1.6,y-10,3.2,20),color.darkened(0.22))
	for offset in [-5,5]:
		draw_line(Vector2(x,y+offset),Vector2(x+length,y+offset),color,2.5,true)

func diagram(x: float, rail: bool) -> void:
	box(Rect2(x,136,262,144),PINE)
	if rail:
		var merge: bool = app.intent.get("action") == "merge"
		write(Vector2(x+16,162),"S248PC",15,ACCENT)
		write(Vector2(x+16,234),"2 × S124PC",15,MINT)
		var long_text := "248 mm" if app.n_units else "39.68 m"
		var short_text := "2 × 124 mm" if app.n_units else "2 × 19.84 m"
		write(Vector2(x+110,162),long_text,14,Finish.TEXT,136,HORIZONTAL_ALIGNMENT_RIGHT)
		write(Vector2(x+110,234),short_text,14,Finish.TEXT,136,HORIZONTAL_ALIGNMENT_RIGHT)
		rail_icon(x+16,184,230,ACCENT)
		rail_icon(x+16,255,111,MINT)
		rail_icon(x+135,255,111,MINT)
		write(Vector2(x+123,215),"↑" if merge else "↓",17,Finish.TEXT)
	else:
		write(Vector2(x+16,163),"站前长椅",16,ACCENT)
		write(Vector2(x+125,163),"2.4 × 0.9 m",14,Finish.TEXT,120,HORIZONTAL_ALIGNMENT_RIGHT)
		for i in 3:
			box(Rect2(x+49,181+i*10,164,8),Color("c98652").lightened(i*0.09),2)
		for a in [x+65,x+189]:
			box(Rect2(a,178,8,80),MINT,3)
			box(Rect2(a-4,255,16,3),MINT,1)
		box(Rect2(x+45,219,172,10),Color("dda064"),2)
		box(Rect2(x+45,229,172,6),Color("975737"),2)
		for a in [x+58,x+184]:
			draw_arc(Vector2(a+9,218),9,PI,TAU,24,MINT,3,true)

func loop_count() -> int:
	var count := 0
	for line in app.session.path.routes:
		if line.closed:
			count += 1
	return count

func distance_label(meters: float) -> String:
	if app.n_units:
		return "%.1f mm" % app.route.units.prototype_m_to_mm(meters)
	return "%.2f m" % meters

func network_panel(x: float) -> void:
	var path: Dictionary = app.session.path
	var loops := loop_count()
	var ports: int = path.open_ports.size()
	box(Rect2(x,136,262,144),PINE)
	draw_line(Vector2(x+131,150),Vector2(x+131,266),DEEP)
	draw_line(Vector2(x+14,208),Vector2(x+248,208),DEEP)
	var totals := [app.placed,path.routes.size(),loops,ports]
	var labels := ["轨件","线路","闭环","空闲端口"]
	for i in 4:
		var at := Vector2(x+18+(i%2)*128,163 if i < 2 else 231)
		var color := Finish.TEXT
		if i == 2 and loops:
			color = MINT
		if i == 3 and ports:
			color = ACCENT
			draw_circle(at+Vector2(71,-5),5,ACCENT,true,-1,true)
			draw_circle(at+Vector2(71,-5),2,PINE,true,-1,true)
		write(at,labels[i],14,DIM)
		write(at+Vector2(0,31),str(totals[i]),25,color)

	var title := "选择轨件"
	var detail := "点击直轨或弯轨，确认后拆除"
	match app.intent.get("action",""):
		"clear":
			title = "清空沙盘"
			detail = "收回全部轨件和长椅"
		"example":
			title = "试铺两条独立线路"
			detail = "用首盒替换为闭环和开口直线"
		"kit":
			title = "重铺 M1-PC"
			detail = "收回长椅，替换为 16 节环线"
		"remove":
			var part: Dictionary = path.by_id.get(app.intent.id,{})
			title = "拆除 " + str(part.get("code","轨件"))
			detail = "确认后将轨件收回库存"
		_:
			if app.on_rails():
				title = "列车运行中" if app.motion.running else "列车已停稳"
				detail = "停车后可以移车或收车" if app.motion.running else "拖动机车移位，收车后可拆轨"
				if app.at_end():
					title = "已到线路尽头"
					detail = "按 F 换向，再按空格发车"
				elif not app.route.closed:
					if app.motion.running and app.actual_speed_kmh() < app.motion.speed:
						title = "正在自动减速"
					detail = "距尽头 " + distance_label(app.session.remaining_m()) + "   ·   自动停车"
			elif not app.placed:
				title = "暂无轨件"
				detail = "重铺首盒后即可放车"
			elif ports:
				title = "线路有开口"
				detail = "黄色圆点标出空闲端口"
	if app.problem:
		detail = app.explain(app.problem)
	write(Vector2(x,316),title,18,Finish.TEXT)
	write(Vector2(x,342),detail,15,INVALID if app.problem else DIM)
	write(Vector2(x,484),"以上操作会替换整盘，可撤销",14,DIM,262,HORIZONTAL_ALIGNMENT_CENTER)

func inspector() -> void:
	draw_rect(Rect2(w,0,WIDTH,size.y),Finish.CASE)
	var x := w+20
	var parts: bool = app.tool == "parts"
	write(Vector2(x,42),"车辆上轨" if app.placement.active else ("轨道零件" if parts else "自由建造"),23,Finish.TEXT)
	write(Vector2(x,40),"RS-1    /    01" if app.placement.active else ("PARTS    /    33" if parts else "WORKSHOP"),13,DIM,262,HORIZONTAL_ALIGNMENT_RIGHT)
	draw_line(Vector2(x,size.y-124),Vector2(x+262,size.y-124),Finish.LINE)
	write(Vector2(x,size.y-31),"右键平移    中键旋转    滚轮缩放",14,DIM)
	if app.placement.active:
		vehicle_panel(x)
		return
	if parts:
		parts_panel(x)
		return
	if app.tool == "network":
		network_panel(x)
		return
	var rail: bool = app.tool == "track"
	var selected: bool = not app.intent.is_empty()
	var stock: Dictionary = app.session.owned
	var counts: Dictionary = app.session.path.counts
	var has_bench: bool = app.session.layout.props.has("bench1")
	diagram(x,rail)
	var title := "选择一段直轨" if rail else "在桌面上放置长椅"
	var detail := "点击带圆点的轨段预览" if rail else "单击或拖动定位，按 R 旋转"
	if rail and not selected:
		for id in app.sites():
			if not app.session.layout.tracks.has(id):
				title = "点击短轨可合并为长轨"
				detail = "合并后可在别处使用这两节短轨"
				break
	if rail and selected:
		var merge: bool = app.intent.action == "merge"
		title = "短轨合并为一节长轨" if merge else "等长替换为两节短轨"
		detail = "已对齐两端接口"
	elif not rail and selected:
		title = "移动长椅" if has_bench else "放置长椅"
		detail = "按 R 旋转 15°，回车确认"
	if app.problem:
		detail = app.explain(app.problem)
		if app.problem == "shortage" and rail:
			title = "还缺 2 节 S124PC"
	elif not app.session.claimed() and not app.session.creative:
		detail = "扩展含 2 节 S124PC 和 1 张长椅"
	if rail and not selected and app.sites().is_empty():
		title = "暂无可替换的直轨"
		detail = "在「线路」中重铺首盒"
	write(Vector2(x,316),title,18,Finish.TEXT)
	write(Vector2(x,342),detail,15,INVALID if app.problem else DIM)
	draw_line(Vector2(x,424),Vector2(x+262,424),Finish.LINE)
	write(Vector2(x,451),"创意模式" if app.session.creative else "可用库存",15,DIM)
	write(Vector2(x,451),"已铺 %d 节" % app.placed,14,DIM,262,HORIZONTAL_ALIGNMENT_RIGHT)
	if app.session.creative:
		write(Vector2(x,481),"轨件不限量      长椅可移动",16,Finish.TEXT)
		return
	write(Vector2(x,481),"长轨  %d       短轨  %d       长椅  %d" % [
		stock.get("S248PC",0)-counts.get("S248PC",0),stock.get("S124PC",0)-counts.get("S124PC",0),
		stock.get(app.Layout.BENCH,0)-int(has_bench)],16,Finish.TEXT)

func highlight(points: PackedVector2Array, tint: Color) -> void:
	draw_polyline(points,Color(tint,0.45),15,true)
	draw_polyline(points,PINE,4,true)
	draw_polyline(points,tint,2,true)
	for at in [points[0],points[-1]]:
		draw_circle(at,6,PINE,true,-1,true)
		draw_circle(at,4,tint,true,-1,true)

func network_guides() -> void:
	var path: Dictionary = app.session.path
	var selected: String = app.intent.get("id","")
	for id in [app.hover,selected]:
		if not path.by_id.has(id):
			continue
		var points := PackedVector2Array()
		for point in app.rail_points(id):
			points.append(app.camera.unproject_position(point)/factor)
		var tint := INVALID if app.problem else MINT
		highlight(points,tint if id == selected else Finish.TEXT)
		if id == selected or not selected:
			var part: Dictionary = path.by_id[id]
			var tag: String = part.code + "   ·   " + distance_label(part.length)
			var at := points[0].lerp(points[-1],0.5) if points.size() == 2 else points[points.size() >> 1]
			at.x = clampf(at.x,92,w-92)
			box(Rect2(at-Vector2(88,45),Vector2(176,28)),PINE,6)
			write(Vector2(at.x-88,at.y-26),tag,14,tint if id == selected else Finish.TEXT,176,HORIZONTAL_ALIGNMENT_CENTER)
		if app.hover == selected:
			break
	for port in path.open_ports:
		var ends: PackedVector3Array = app.rail_points(port[0])
		var pos: Vector2 = app.camera.unproject_position(ends[0] if port[1] == "A" else ends[-1])/factor
		draw_circle(pos,8,PINE,true,-1,true)
		draw_circle(pos,6,ACCENT,true,-1,true)
		draw_circle(pos,2.5,PINE,true,-1,true)

func guides() -> void:
	if app.placement.active:
		vehicle_guides()
	elif app.tool == "parts":
		parts_guides()
	elif app.tool == "network":
		network_guides()
	elif app.tool == "track":
		for id in app.sites():
			var ends: PackedVector3Array = app.site_segment(id)
			var a: Vector2 = app.camera.unproject_position(ends[0])/factor
			var b: Vector2 = app.camera.unproject_position(ends[1])/factor
			var mid := (a+b)*0.5
			var sel: bool = app.selected_site() == id
			var hot: bool = app.hover == id
			var split: bool = not app.session.layout.tracks.has(id)
			var color := MINT if not app.problem else INVALID
			if app.problem == "shortage":
				color = ACCENT
			if sel or hot:
				highlight(PackedVector2Array([a,b]),color if sel else Finish.TEXT)
			if not sel or app.intent.action == "split":
				draw_circle(mid,7 if sel or hot else 5,PINE,true,-1,true)
				draw_circle(mid,4 if sel or hot else 2.5,color if sel else (MINT if split else Finish.TEXT),true,-1,true)
			if sel:
				var tag := "2 × S124PC" if app.intent.action == "split" else "S248PC"
				box(Rect2(mid-Vector2(55,44),Vector2(110,27)),PINE,6)
				write(Vector2(mid.x-55,mid.y-25),tag,14,color,110,HORIZONTAL_ALIGNMENT_CENTER)
	elif app.ghost.visible or app.bench.visible:
		var pos: Vector3 = app.ghost.position if app.ghost.visible else app.bench.position
		var center: Vector2 = app.camera.unproject_position(pos)/factor
		if app.zoom < 3.0:
			draw_arc(center,13,0,TAU,36,PINE,4,true)
			draw_arc(center,13,0,TAU,36,INVALID if app.problem else MINT,2,true)

func _draw() -> void:
	if not app or not app.session.layout:
		return
	if app.editor:
		guides()
	if vehicle_card_visible():
		box(Rect2(0,size.y-bottom_margin(),w,TRAY_HEIGHT),Finish.CASE,0)
		vehicle_dock()
	if app.editor:
		inspector()
	if not app.on_rails() and not app.editor and not app.can_try_kit():
		box(Rect2(22,size.y-80,324,50),PINE,7)
		write(Vector2(38,size.y-49),"点击「车辆」放车" if app.placed else "请选择「建造」开始铺轨",16,Finish.TEXT)
	var caption: String = notice if notice else app.save_warning
	if caption:
		var text_w := FONT.get_string_size(caption,HORIZONTAL_ALIGNMENT_LEFT,-1,15).x+32
		box(Rect2((w-text_w)/2,66,text_w,36),PINE,7)
		write(Vector2(0,90),caption,15,ACCENT if app.save_warning else Finish.TEXT,w,HORIZONTAL_ALIGNMENT_CENTER)

func parts_buttons(x: float) -> void:
	var b: RefCounted = app.builder
	var unlimited: bool = app.session.creative
	var parked: bool = not app.on_rails()
	var has_item: bool = parked and (not b.move_tool or not b.moving.is_empty())
	show_key("creative",x,130,127,"ink" if unlimited else "soft",true,35)
	show_key("limited",x+135,130,127,"soft" if unlimited else "ink",true,35)
	show_key("rotate",x,398,82,"soft",has_item)
	show_key("flip",x+90,398,82,"soft",has_item)
	show_key("magnet",x+180,398,82,"ink" if b.magnet else "soft",parked)
	buttons.move.text = "取消  Esc" if b.move_tool else "移动  G"
	show_key("move",x,446,127,"ink" if b.move_tool else "soft",parked and app.placed > 0,42)
	if b.moving:
		show_key("take",x+135,446,127,"gold",true,42)
	else:
		buttons.train.text = "放车" if parked else "收车"
		show_key("train",x+135,446,127,"gold",app.placed > 0 if parked else not app.motion.running,42)

func parts_panel(x: float) -> void:
	var b: RefCounted = app.builder
	var code: String = b.code
	var spec: Dictionary = Tray.DATA.data.pieces[code]
	var curved: bool = spec.kind == "curve"
	var role: String = {"feeder":"供电轨","rerailer":"复轨器"}.get(spec.role,"弯轨" if curved else "直轨")
	var heading := fposmod(rad_to_deg(b.heading),360.0)
	if b.proposal and b.proposal.links:
		var joint: Transform3D = Layout.pose(b.proposal.piece)*Snap.geometry(code).middle
		heading = fposmod(rad_to_deg(joint.basis.get_euler().y)+(180 if b.flip else 0),360)
	box(Rect2(x,179,262,134),PINE)
	write(Vector2(x+15,209),code,21,Finish.TEXT)
	write(Vector2(x+16,208),spec.item,14,DIM,230,HORIZONTAL_ALIGNMENT_RIGHT)
	var metres := "R %.2f m" % spec.radius_m if curved else "%.2f m" % spec.length_m
	var model := "R %d mm" % spec.radius_mm if curved else "%d mm" % spec.length_mm
	var labels := [model,metres] if app.n_units else [metres,model]
	write(Vector2(x+15,243),labels[0],18,ACCENT)
	write(Vector2(x+16,242),labels[1],15,Finish.TEXT,230,HORIZONTAL_ALIGNMENT_RIGHT)
	draw_line(Vector2(x+16,259),Vector2(x+246,259),Finish.LINE,1.2)
	var kind := role + ("  %d°" % spec.angle_deg if curved else "")
	write(Vector2(x+15,291),kind,15,DIM)
	write(Vector2(x+15,291),"%s 端   ·   %s°" % ["B" if b.flip else "A",str(snappedf(heading,0.1))],15,Finish.TEXT,231,HORIZONTAL_ALIGNMENT_RIGHT)
	var values := [str(app.session.owned.get(code,0)),str(app.session.path.counts.get(code,0)),
		"无限" if app.session.creative else str(b.stock_left())]
	for i in 3:
		var left := x+i*88
		write(Vector2(left,341),["持有","本盘已用","可用"][i],14,DIM,86,HORIZONTAL_ALIGNMENT_CENTER)
		write(Vector2(left,375),values[i],20,Finish.TEXT if values[i] != "0" or i != 2 else INVALID,86,HORIZONTAL_ALIGNMENT_CENTER)
		if i:
			draw_line(Vector2(left,331),Vector2(left,377),Finish.LINE)
	var title := "点击桌面放置" if not app.placed else "点击黄圈接轨"
	var detail := "选好零件后移动鼠标，R 旋转 15°" if not app.placed else "点击空白处可另起一条线路"
	var warn := false
	if app.on_rails():
		title = "列车运行中" if app.motion.running else "列车已停稳"
		detail = "按空格停车，再收车铺轨" if app.motion.running else "点击收车后可改动线路"
		if app.at_end():
			title = "已到线路尽头"
			detail = "到「线路」换向，或收车铺轨"
	elif b.problem:
		title = "暂时不能放置"
		detail = app.explain(b.problem)
		warn = true
	elif b.move_tool:
		title = "移动轨件" if b.moving else "点选或拖动已有轨件"
		detail = "点击落位，Esc 取消，Delete 收回" if b.moving else "可拆开两端连接，原件不扣库存"
	elif not app.session.creative and b.stock_left() == 0:
		title = "此零件已用完" if app.session.owned.has(code) else "套装中没有此零件"
		detail = "换一件或切到创意模式"
		warn = true
	elif b.state == "closed":
		title = "两端吻合，可闭环"
		detail = "点击完成，再放车试跑"
	elif b.state == "snap":
		title = "已对齐 %d 个端口" % b.proposal.links.size()
		detail = "点击接轨，F 切换弯向或接入端"
	elif not b.magnet:
		title = "吸附已关"
		detail = "自由放置，按 T 恢复自动连接"
	elif loop_count() and app.session.path.open_ports.is_empty():
		title = "闭环已完成"
		detail = "可放车试跑，或另起一条线路"
	write(Vector2(x,523),title,18,Finish.TEXT)
	write(Vector2(x,551),detail,15,INVALID if warn else DIM)

func parts_guides() -> void:
	var b: RefCounted = app.builder
	if app.on_rails():
		return
	var graph: Dictionary = app.session.path
	if b.hot and graph.by_id.has(b.hot):
		var points := PackedVector2Array()
		for world in app.rail_points(b.hot):
			points.append(app.camera.unproject_position(world)/factor)
		highlight(points,Finish.TEXT)
	if b.magnet:
		for pair in b.sockets():
			var socket := Layout.outward(graph.by_id[pair[0]],pair[1])
			var pos: Vector2 = app.camera.unproject_position(socket.origin)/factor
			draw_circle(pos,7,PINE,true,-1,true)
			draw_circle(pos,5,ACCENT,true,-1,true)
			draw_circle(pos,2,PINE,true,-1,true)
	if not b.proposal:
		return
	var frame := Layout.pose(b.proposal.piece)
	var shape := Snap.geometry(b.code)
	var color := INVALID if b.problem else (ACCENT if b.state == "closed" else MINT)
	for point in [frame.origin,frame*shape.tip.origin]:
		var p: Vector2 = app.camera.unproject_position(point)/factor
		draw_circle(p,7,PINE,true,-1,true)
		draw_circle(p,5,color,true,-1,true)
	var mid: Vector2 = app.camera.unproject_position(frame*shape.middle.origin)/factor
	var label: String = {"free":"放置","snap":"吸附","closed":"闭环","invalid":"无法放置"}[b.state]
	var mark: String = "B" if b.flip else "A"
	var caption := "%s  ·  %s 端" % [label,mark]
	mid.x = clampf(mid.x,70,w-70)
	mid.y = clampf(mid.y-45,78,size.y-189)
	box(Rect2(mid-Vector2(66,0),Vector2(132,28)),PINE,7)
	write(Vector2(mid.x-66,mid.y+20),caption,14,color,132,HORIZONTAL_ALIGNMENT_CENTER)

func card_rect() -> Rect2:
	return Rect2((w-644)*0.5,size.y-Dock.BOTTOM-132,352,110)

func card_hit(at: Vector2) -> bool:
	return vehicle_card_visible() and not app.motion.running and not dock.popup and card_rect().has_point(at/factor)

func vehicle_dock() -> void:
	var p: RefCounted = app.placement
	var card := card_rect()
	var corner := card.position
	if p.active:
		box(card.grow(3),MINT,12)
	box(card,PINE,8)
	box(Rect2(corner+Vector2(10,14),Vector2(5,82)),ACCENT,2)
	Badge.draw(self,corner+Vector2(25,20),p.flipped)
	var text := corner+Vector2(222,31)
	write(text,"C&NW   /   1066",13,DIM)
	write(text+Vector2(0,28),"ALCO RS-1",19,Finish.TEXT)
	write(text+Vector2(0,54),distance_label(Layout.COUPLER_A_M-Layout.COUPLER_B_M),14,DIM)
	var guide := corner+Vector2(383,33)
	var heading := "拖动机车到轨道"
	var tip := "也可点击车卡，再点轨道"
	if not app.placed:
		heading = "先铺一段轨道"
		tip = "在「零件」中选一节 S248PC"
	elif p.active:
		heading = "选择上轨位置"
		tip = "对准轨道，点击或松开鼠标"
	elif app.motion.running:
		heading = "列车运行中"
		tip = "停车后可以移车或收车"
	elif app.on_rails():
		heading = "RS-1 已停放"
		tip = "拖动车卡或机车，重新选择位置"
	write(guide,heading,20,ACCENT)
	write(guide+Vector2(0,30),tip,15,Finish.TEXT)
	write(guide+Vector2(0,56),"F   翻转车头     ·     Esc   取消" if p.active else "闭环可绕行    /    尽头自动停车",14,DIM)

func vehicle_panel(x: float) -> void:
	var p: RefCounted = app.placement
	var title := "等待吸附"
	var detail := "移到轨道上预览机车位置"
	var name := "选择线路"
	var length := "—"
	var kind := "共 %d 条" % app.session.path.routes.size()
	var tint := DIM
	if not app.placed:
		title = "桌面上没有轨道"
		detail = "先从「零件」开始铺轨"
	elif p.target:
		var line: RefCounted = app.session.path.routes[p.target.component]
		name = "线路   %02d" % (p.target.component+1)
		length = distance_label(line.length)
		kind = "闭环" if line.closed else "开放线路"
		tint = MINT if line.closed else ACCENT
		title = "已吸附，可放车"
		detail = "车头朝箭头方向，按 F 翻转" if line.closed else "沿箭头行车，到尽头自动停车"
		if p.problem:
			title = "无法放车"
			detail = p.reason()
	box(Rect2(x,136,262,138),PINE)
	write(Vector2(x+16,170),name,20,Finish.TEXT)
	write(Vector2(x+14,169),kind,14,tint,232,HORIZONTAL_ALIGNMENT_RIGHT)
	draw_line(Vector2(x+16,187),Vector2(x+246,187),DEEP,2)
	write(Vector2(x+16,216),"线路长度",14,DIM)
	write(Vector2(x+14,216),length,16,Finish.TEXT,232,HORIZONTAL_ALIGNMENT_RIGHT)
	write(Vector2(x+16,250),"车钩间距",14,DIM)
	write(Vector2(x+14,250),distance_label(Layout.COUPLER_A_M-Layout.COUPLER_B_M),16,Finish.TEXT,232,HORIZONTAL_ALIGNMENT_RIGHT)
	write(Vector2(x,309),title,18,INVALID if p.problem else Finish.TEXT)
	write(Vector2(x,336),detail,15,DIM)
	write(Vector2(x,490),"回车确认    /    Esc 取消",14,DIM,262,HORIZONTAL_ALIGNMENT_CENTER)

func vehicle_guides() -> void:
	var p: RefCounted = app.placement
	if not p.target:
		if p.pointer.is_finite() and on_board(p.pointer):
			var pos: Vector2 = p.pointer/factor
			draw_arc(pos,12,0,TAU,24,PINE,4,true)
			draw_arc(pos,12,0,TAU,24,ACCENT,2,true)
			draw_circle(pos,2,PINE)
			if p.dragging:
				var badge := pos+Vector2(15,-48)
				badge.x = clampf(badge.x,6,w-110)
				badge.y = maxf(badge.y,78)
				box(Rect2(badge,Vector2(104,41)),PINE,6)
				write(badge+Vector2(0,26),"RS-1    1066",14,Finish.TEXT,104,HORIZONTAL_ALIGNMENT_CENTER)
		return
	var line: RefCounted = app.session.path.routes[p.target.component]
	var s: float = p.target.s
	var center: Vector2 = app.camera.unproject_position(line.sample(s))/factor
	if p.problem:
		draw_circle(center,13,PINE)
		for sign_x in [-1,1]:
			var offset := Vector2(6*sign_x,6)
			draw_line(center-offset,center+offset,INVALID,3,true)
		return
	# Put an arrow beyond the long hood and a stop mark behind the short hood.
	# Use the rigid body frame, so these agree with the trucks on reversed arcs.
	var frame: Transform3D = app.motion.model.transform
	var front: Vector2 = app.camera.unproject_position(frame*Vector3(Layout.COUPLER_A_M,1,0))/factor
	var rear: Vector2 = app.camera.unproject_position(frame*Vector3(Layout.COUPLER_B_M,1,0))/factor
	var axis := (front-rear).normalized()
	var side := axis.orthogonal()
	for end in [front+axis*7,rear-axis*7]:
		draw_line(end-side*11,end+side*11,PINE,5,true)
		draw_line(end-side*10,end+side*10,MINT,2,true)
	var tip := front+axis*28
	draw_colored_polygon(PackedVector2Array([tip,tip-axis*16+side*11,tip-axis*16-side*11]),PINE)
	draw_colored_polygon(PackedVector2Array([tip-axis*4,tip-axis*14+side*7,tip-axis*14-side*7]),ACCENT)
