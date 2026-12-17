extends "res://scripts/ui/starter_hud.gd"
## Screen-space guides follow the actual rail endpoints and RS-1 couplers.
const Badge := preload("res://scripts/ui/rs1_badge.gd")
const ACTION_HEIGHT := 58.0
const Props := preload("res://scripts/construction/scenery_catalog.gd")
const Handset := preload("res://scripts/ui/dcc_handset.gd")
const Dock := preload("res://scripts/ui/dcc_dock.gd")
const Finish := preload("res://scripts/ui/dcc_style.gd")
const TRAY_HEIGHT := 154.0
var dock := Dock.new()
const Tray := preload("res://scripts/ui/parts_tray.gd")
const Snap := preload("res://scripts/construction/track_snap.gd")
const Layout := preload("res://scripts/construction/layout.gd")
var tray := Tray.new()
var buttons := {}
var w := 0.0
var _edge := 0.0
var was_editing := false
var was_folded := false
var _mint: Color:
	get: return Color("00694d") if Finish.light else Color("94e4c3")

func setup(controller: Node) -> void:
	pack = Handset.new()
	super.setup(controller)
	pack.changed.connect(handset_changed)
	rebuild.hide()
	add_child(tray)
	tray.setup(app)
	key("trial","首盒试车",app.try_kit,"铺好 M1-PC，放上 RS-1 并打开跟车视角")
	key("boards","桌板",app.open_boards,"切换地表、扩建或拆下空桌板")
	key("select","选择",app.clear_selection,"放下手中的零件  Esc")
	key("creative","创意模式",app.builder.mode.bind(true),"轨道和景物不限量，收藏保持不变")
	key("limited","套装模式",app.choose_kit_mode,"按本盘剩余数量摆放")
	key("rotate","旋转  R",app.builder.rotate,"R 旋转 15°，Shift + R 反向")
	key("flip","换端  F",app.builder.swap_ends,"切换 A / B 端，改变弯轨方向")
	key("magnet","吸附  T",app.builder.toggle_snap,"T 切换端口吸附")
	key("move","移动  G",app.builder.lift,"G 拿起所选物件")
	key("copy","复制",app.builder.copy,"保留方向，连续放置相同零件")
	key("take","收回",app.builder.remove,"Delete")
	key("save","保存",app.manual_save,"S")
	key("units","N 规格",app.toggle_units,"N")
	key("all","全景",app.show_all,"Esc")
	key("follow","跟车",app.toggle_follow,"C")
	key("rails","换轨",app.swap_track,"S248PC 和两节 S124PC 等长互换")
	key("train","收车",app.toggle_train)
	key("face","翻转车头    F",app.placement.flip)
	key("drop","确认放车",app.placement.commit,"Enter")
	key("back","取消",app.placement.cancel,"Esc")
	key("collect","收回机车",app.toggle_train,"Delete")
	key("clear","清空",app.plan_layout.bind("clear"))
	key("example","分段示例",app.plan_layout.bind("example"))
	key("kit","重铺首盒",app.plan_layout.bind("kit"))
	key("get","领取免费扩展",app.claim,"每份收藏一次，含两节 S124PC 和一张站前长椅")
	key("inspect","近看",app.focus_selection)
	key("ok","确认换轨",app.confirm,"Enter")
	key("cancel","取消",app.cancel,"Esc")
	key("undo","撤销",app.undo,"Ctrl + Z")
	key("redo","重做",app.undo.bind(true),"Ctrl + Y")

	add_child(dock)
	dock.setup(app,self)
	# Keep editor controls above the dock's soft header gradient.
	for id in ["boards","select","undo","redo"]:
		buttons[id].z_index = 1

func refresh_theme() -> void:
	dock.refresh_theme()
	pack.queue_redraw()
	tray.queue_redraw()
	sync()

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
		pack.position = Vector2(20,76)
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
	return Dock.BOTTOM+(TRAY_HEIGHT+ACTION_HEIGHT if app.editor else 0.0)

func vehicle_card_visible() -> bool:
	return app.editor and app.tool == "cars"

func sync() -> void:
	var screen := get_viewport().get_visible_rect().size
	factor = clampf(minf(screen.x/1030,screen.y/740),0.01,1.8)
	scale = Vector2.ONE*factor
	size = screen/factor
	sidebar_width = 0.0
	w = size.x
	panel.hide()
	tray.visible = app.editor and not vehicle_card_visible()
	tray.position = Vector2(0,size.y-TRAY_HEIGHT-Dock.BOTTOM)
	if tray.visible:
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
	for b in buttons.values():
		if b.get_parent()==self:
			b.visible = false
	dock.sync()
	if app.can_try_kit():
		show_key("trial",240 if tray.visible else 22,size.y-75,133,"gold",true,44)
	if app.editor:
		if tray.visible:
			build_actions()
		else:
			vehicle_actions()
	queue_redraw()

# Keep the drawer and the camera stationary while the actions change.
func action_key(id: String, width: float, tone := "soft", enabled := true) -> void:
	_edge -= width+6
	show_key(id,_edge,size.y-bottom_margin()+10,width,tone,enabled)

func build_actions() -> void:
	var b: RefCounted = app.builder
	var unlimited: bool = app.session.creative
	var free: bool = not app.on_rails() or b.is_prop()
	var picking: bool = not b.code and not app.intent
	show_key("boards",w-524,15,76,"soft",not app.read_only)
	show_key("select",w-436,15,76,"ink" if picking else "soft")
	show_key("undo",w-348,15,72,"soft",not app.session.past.is_empty())
	show_key("redo",w-270,15,72,"soft",not app.session.future.is_empty())
	show_key("limited",20,size.y-75,99,"soft" if unlimited else "ink",true,44)
	show_key("creative",125,size.y-75,99,"ink" if unlimited else "soft",true,44)
	if not unlimited and not app.session.claimed():
		show_key("get",386 if app.can_try_kit() else 240,size.y-75,140,"soft",not app.read_only,44)
	_edge = w-10
	if app.intent:
		buttons.cancel.text = "取消"
		action_key("cancel",80)
		buttons.ok.text = {"clear":"确认清空","kit":"确认重铺","example":"确认试铺","split":"确认换轨","merge":"确认合并"}[app.intent.action]
		action_key("ok",110,"gold",not app.problem)
		return
	if b.code:
		buttons.cancel.text = "取消  Esc" if b.moving else "完成"
		action_key("cancel",96 if b.moving else 76,"ink")
	if not free:
		buttons.train.text = "停车后收车" if app.motion.running else "收车"
		action_key("train",114,"soft",not app.motion.running)
	if b.selected:
		if app.swap_action():
			buttons.rails.text = "换轨" if app.swap_action()=="split" else "合并"
			action_key("rails",68,"ink")
		if free:
			action_key("take",68)
			action_key("copy",68)
			action_key("rotate",82)
			action_key("move",82)
		action_key("inspect",68)
	elif b.placing() and free:
		if b.moving:
			action_key("take",68)
			buttons.ok.text = "确认移动"
			action_key("ok",94,"gold",not b.problem and not b.proposal.is_empty())
		if not b.is_prop():
			buttons.magnet.text = "吸附  T" if b.magnet else "吸附关  T"
			action_key("magnet",94,"ink" if b.magnet else "soft")
			action_key("flip",84)
		action_key("rotate",84)

func vehicle_actions() -> void:
	_edge = w-10
	if app.placement.active:
		action_key("back",78)
		action_key("drop",110,"gold",not app.placement.target.is_empty() and not app.placement.problem)
		action_key("face",126)
	elif not app.on_rails():
		buttons.train.text = "选择位置"
		action_key("train",110,"gold",app.placed > 0)
	if app.on_rails():
		action_key("collect",105,"soft",not app.motion.running)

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

func _caption(title: String, detail: String, warn := false) -> void:
	var y := size.y-bottom_margin()
	var width := _edge-42
	draw_circle(Vector2(21,y+20),3,Finish.ERROR if warn else Finish.AMBER,true,-1,true)
	write(Vector2(33,y+25),title,17,Finish.TEXT,width)
	write(Vector2(33,y+46),detail,14,Finish.ERROR if warn else Finish.DIM,width)

func build_caption() -> void:
	var b: RefCounted = app.builder
	if app.intent:
		var heading: String = {"clear":"清空沙盘","example":"试铺闭环与独立直线","kit":"重铺 M1-PC",
			"split":"S248PC   →   2 × S124PC","merge":"2 × S124PC   →   S248PC"}[app.intent.action]
		var tip := "替换全部轨件与景物，保留桌板。可撤销。"
		if app.selected_site():
			tip = "两端保持连接   /   39.68 m   ·   248 mm"
		_caption(heading,app.explain(app.problem) if app.problem else tip,not app.problem.is_empty())
		return
	if not b.code:
		var path: Dictionary = app.session.path
		var count := "%d 条线路    /    %d 个闭环    /    %d 个空闲端口" % [path.routes.size(),loop_count(),path.open_ports.size()]
		var tip := "点击已摆物件进行编辑，或从下方选择零件"
		if app.on_rails():
			tip = "可以布置景物，修改线路请先停车收车"
		elif not app.placed:
			tip = "从下方选零件，点击桌面摆放"
		_caption(count,tip)
		return
	var code: String = b.code
	var name_text: String = Props.LABELS.get(code,code)
	var action := "已选中" if b.selected else ("移动中" if b.moving else ("连续摆放" if b.is_prop() else "连续铺轨"))
	var title := name_text+"    /    "+action
	var detail := ""
	if b.is_prop():
		var dims: Vector3 = Props.SIZES[code]
		detail = "%.1f × %.1f m    /    高 %.1f m" % [dims.x,dims.z,dims.y]
	else:
		var spec: Dictionary = Tray.DATA.data.pieces[code]
		var curved: bool = spec.kind == "curve"
		var metres := "R %.2f m" % spec.radius_m if curved else "%.2f m" % spec.length_m
		var model := "R %d mm" % spec.radius_mm if curved else "%d mm" % spec.length_mm
		detail = ("%s   ·   %s" % ([model,metres] if app.n_units else [metres,model]))
		if curved:
			detail += "   ·   %d°" % spec.angle_deg
		detail += "    /    品番 "+str(spec.item)
	if b.placing():
		var angle: float = b.heading
		if not b.is_prop() and b.proposal and b.proposal.links:
			var mid: Transform3D = Layout.pose(b.proposal.piece)*Snap.geometry(code).middle
			angle = mid.basis.get_euler().y+(PI if b.flip else 0.0)
		title += "    ·    %d°" % posmod(roundi(rad_to_deg(angle)),360)
		if not b.is_prop():
			title += "    ·    "+("B 端" if b.flip else "A 端")
	var no_stock: bool = not app.session.creative and b.placing() and not b.moving and b.stock_left()<=0
	if no_stock:
		detail = "套装余量不足，可切换创意模式"
		if b.is_prop() and b.code != Layout.BENCH:
			detail = "这件景物仅限创意模式"
		elif not app.session.claimed() and code in [Layout.SHORT,Layout.BENCH]:
			detail = "领取免费扩展可获得两节 S124PC 和一张长椅"
	elif app.on_rails() and not b.is_prop() and b.placing():
		detail = "请先停车并收车，再铺轨"
	elif b.problem:
		detail = app.explain(b.problem)
	_caption(title,detail,no_stock or not b.problem.is_empty())

func highlight(points: PackedVector2Array, tint: Color) -> void:
	draw_polyline(points,Color(tint,0.45),15,true)
	draw_polyline(points,Finish.WELL,4,true)
	draw_polyline(points,tint,2,true)
	for at in [points[0],points[-1]]:
		draw_circle(at,6,Finish.WELL,true,-1,true)
		draw_circle(at,4,tint,true,-1,true)

func prop_guide(frame: Transform3D, code: String, tint: Color) -> void:
	var extent: Vector3 = Props.SIZES[code]*0.5
	var border := PackedVector2Array()
	for corner in [Vector2(-1,-1),Vector2(1,-1),Vector2(1,1),Vector2(-1,1),Vector2(-1,-1)]:
		var point := frame*Vector3(corner.x*extent.x,0,corner.y*extent.z)
		border.append(app.camera.unproject_position(point)/factor)
	var base: Vector2 = app.camera.unproject_position(frame.origin)/factor
	if border[0].distance_to(border[2]) < 22:
		draw_arc(base,12,0,TAU,36,Finish.WELL,4,true)
		draw_arc(base,12,0,TAU,36,tint,2,true)
	else:
		draw_polyline(border,Finish.WELL,4,true)
		draw_polyline(border,tint,2,true)
	var front: Vector2 = app.camera.unproject_position(frame*Vector3(0,0,extent.z))/factor
	var dir := (front-base).normalized()
	var tip := base+dir*maxf(21,base.distance_to(front)+10)
	draw_colored_polygon(PackedVector2Array([tip,tip-dir*8+dir.orthogonal()*5,tip-dir*8-dir.orthogonal()*5]),tint)

func guides() -> void:
	if app.placement.active:
		vehicle_guides()
		return
	if not tray.visible:
		return
	var b: RefCounted = app.builder
	var tint := Finish.ERROR if b.problem or app.problem else _mint
	if b.placing():
		if not b.is_prop():
			parts_guides()
		elif b.proposal:
			prop_guide(b.prop_ghost.transform,b.code,tint)
		return
	if app.intent and not app.selected_site():
		return
	if b.selected:
		if b.is_prop():
			prop_guide(app.prop_nodes[b.selected].transform,b.code,Finish.AMBER)
		elif app.selected_site():
			var id: String = app.selected_site()
			for key in ([id] if app.intent.action=="split" else [id+".a",id+".b"]):
				rail_guide(key,tint)
		else:
			rail_guide(b.selected,Finish.AMBER)
	if b.hot and not app.intent and b.hot!=b.selected:
		if b.hot_prop:
			prop_guide(app.prop_nodes[b.hot].transform,app.session.layout.props[b.hot].code,Finish.TEXT)
		else:
			rail_guide(b.hot,Finish.TEXT)
	if not app.on_rails():
		ports()

func rail_guide(id: String, tint: Color) -> void:
	var points := PackedVector2Array()
	for point in app.rail_points(id):
		points.append(app.camera.unproject_position(point)/factor)
	highlight(points,tint)

func ports() -> void:
	for pair in app.builder.sockets():
		var socket := Layout.outward(app.session.path.by_id[pair[0]],pair[1])
		var pos: Vector2 = app.camera.unproject_position(socket.origin)/factor
		draw_circle(pos,7,Finish.WELL,true,-1,true)
		draw_circle(pos,5,Finish.AMBER,true,-1,true)
		draw_circle(pos,2,Finish.WELL,true,-1,true)

func _draw() -> void:
	if not app or not app.session.layout:
		return
	if app.editor:
		guides()
		draw_rect(Rect2(0,size.y-bottom_margin(),w,ACTION_HEIGHT),Finish.WELL)
		if vehicle_card_visible():
			draw_rect(Rect2(0,tray.position.y,w,TRAY_HEIGHT),Finish.CASE)
			vehicle_dock()
			vehicle_caption()
		else:
			build_caption()
	if not app.on_rails() and not app.editor and not app.can_try_kit():
		box(Rect2(22,size.y-80,324,50),Finish.WELL,7)
		write(Vector2(38,size.y-49),"点击「车辆」放车" if app.placed else "请选择「建造」开始铺轨",16,Finish.TEXT)
	var caption: String = notice if notice else app.save_warning
	if caption:
		var text_w := FONT.get_string_size(caption,HORIZONTAL_ALIGNMENT_LEFT,-1,15).x+32
		box(Rect2((w-text_w)/2,66,text_w,36),Finish.WELL,7)
		write(Vector2(0,90),caption,15,Finish.AMBER if app.save_warning else Finish.TEXT,w,HORIZONTAL_ALIGNMENT_CENTER)

func parts_guides() -> void:
	var b: RefCounted = app.builder
	if app.on_rails():
		return
	if b.magnet:
		ports()
	if not b.proposal:
		return
	var frame := Layout.pose(b.proposal.piece)
	var shape := Snap.geometry(b.code)
	var color := Finish.ERROR if b.problem else (Finish.AMBER if b.state == "closed" else _mint)
	for point in [frame.origin,frame*shape.tip.origin]:
		var p: Vector2 = app.camera.unproject_position(point)/factor
		draw_circle(p,7,Finish.WELL,true,-1,true)
		draw_circle(p,5,color,true,-1,true)
	var mid: Vector2 = app.camera.unproject_position(frame*shape.middle.origin)/factor
	var label: String = {"free":"放置","snap":"吸附","closed":"闭环","invalid":"无法放置"}[b.state]
	var mark: String = "B" if b.flip else "A"
	var caption := "%s  ·  %s 端" % [label,mark]
	mid.x = clampf(mid.x,70,w-70)
	mid.y = clampf(mid.y-45,78,size.y-bottom_margin()-30)
	box(Rect2(mid-Vector2(66,0),Vector2(132,28)),Finish.WELL,7)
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
		box(card.grow(3),_mint,12)
	box(card,Finish.WELL,8)
	box(Rect2(corner+Vector2(10,14),Vector2(5,82)),Finish.AMBER,2)
	Badge.draw(self,corner+Vector2(25,20),p.flipped)
	var text := corner+Vector2(222,31)
	write(text,"C&NW   /   1066",13,Finish.DIM)
	write(text+Vector2(0,28),"ALCO RS-1",19,Finish.TEXT)
	write(text+Vector2(0,54),distance_label(Layout.COUPLER_A_M-Layout.COUPLER_B_M),14,Finish.DIM)
	var guide := corner+Vector2(383,33)
	var heading := "拖动机车到轨道"
	var tip := "也可点击车卡，再点轨道"
	if not app.placed:
		heading = "先铺一段轨道"
		tip = "在「建造」中选一节 S248PC"
	elif p.active:
		heading = "选择上轨位置"
		tip = "对准轨道，点击或松开鼠标"
	elif app.motion.running:
		heading = "列车运行中"
		tip = "停车后可以移车或收车"
	elif app.on_rails():
		heading = "RS-1 已停放"
		tip = "拖动车卡或机车，重新选择位置"
	write(guide,heading,20,Finish.AMBER)
	write(guide+Vector2(0,30),tip,15,Finish.TEXT)
	write(guide+Vector2(0,56),"F   翻转车头     ·     Esc   取消" if p.active else "闭环可绕行    /    尽头自动停车",14,Finish.DIM)

func vehicle_caption() -> void:
	var p: RefCounted = app.placement
	var title := "%d 条线路    /    %d 个闭环" % [app.session.path.routes.size(),loop_count()]
	var detail := "点击或拖动车卡，选择上轨位置"
	if not app.placed:
		detail = "请先在「建造」中铺轨"
	elif p.target:
		var line: RefCounted = app.session.path.routes[p.target.component]
		title = "线路 %02d    /    %s    /    %s" % [p.target.component+1,"闭环" if line.closed else "开放线路",distance_label(line.length)]
		detail = p.reason() if p.problem else "已吸附，松开鼠标或回车放车"
	elif app.on_rails() and not p.active:
		detail = "已停稳，可以移车或收车"
		if app.motion.running:
			detail = "运行中，按空格停车"
		if app.at_end():
			detail = "已到尽头，按 F 换向后发车"
		elif not app.route.closed:
			detail += "    /    距尽头 "+distance_label(app.session.remaining_m())
	_caption(title,detail,not p.problem.is_empty())

func vehicle_guides() -> void:
	var p: RefCounted = app.placement
	if not p.target:
		if p.pointer.is_finite() and on_board(p.pointer):
			var pos: Vector2 = p.pointer/factor
			draw_arc(pos,12,0,TAU,24,Finish.WELL,4,true)
			draw_arc(pos,12,0,TAU,24,Finish.AMBER,2,true)
			draw_circle(pos,2,Finish.WELL)
			if p.dragging:
				var badge := pos+Vector2(15,-48)
				badge.x = clampf(badge.x,6,w-110)
				badge.y = maxf(badge.y,78)
				box(Rect2(badge,Vector2(104,41)),Finish.WELL,6)
				write(badge+Vector2(0,26),"RS-1    1066",14,Finish.TEXT,104,HORIZONTAL_ALIGNMENT_CENTER)
		return
	var line: RefCounted = app.session.path.routes[p.target.component]
	var s: float = p.target.s
	var center: Vector2 = app.camera.unproject_position(line.sample(s))/factor
	if p.problem:
		draw_circle(center,13,Finish.WELL)
		for sign_x in [-1,1]:
			var offset := Vector2(6*sign_x,6)
			draw_line(center-offset,center+offset,Finish.ERROR,3,true)
		return
	# Put an arrow beyond the long hood and a stop mark behind the short hood.
	# Use the rigid body frame, so these agree with the trucks on reversed arcs.
	var frame: Transform3D = app.motion.model.transform
	var front: Vector2 = app.camera.unproject_position(frame*Vector3(Layout.COUPLER_A_M,1,0))/factor
	var rear: Vector2 = app.camera.unproject_position(frame*Vector3(Layout.COUPLER_B_M,1,0))/factor
	var axis := (front-rear).normalized()
	var side := axis.orthogonal()
	for end in [front+axis*7,rear-axis*7]:
		draw_line(end-side*11,end+side*11,Finish.WELL,5,true)
		draw_line(end-side*10,end+side*10,_mint,2,true)
	var tip := front+axis*28
	draw_colored_polygon(PackedVector2Array([tip,tip-axis*16+side*11,tip-axis*16-side*11]),Finish.WELL)
	draw_colored_polygon(PackedVector2Array([tip-axis*4,tip-axis*14+side*7,tip-axis*14-side*7]),Finish.AMBER)
