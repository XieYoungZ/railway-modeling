extends Control
## The five functions keep their order as the work area changes size.
const Finish := preload("res://scripts/ui/dcc_style.gd")
const Ground := preload("res://scripts/ui/ground_style.gd")
const ITEMS := {"build":"建造","cars":"车辆","drive":"行车","view":"视角","menu":"菜单"}
const CELL := 90.0
const HEIGHT := 60.0
const WIDTH := 5*CELL
const HEADER := 66.0
const BOTTOM := 96.0
# Both themes overlay the camera with the same dark gradient.
const OVERLAY_TEXT := Color("fffefa")
var app: Node
var hud: Control
var buttons := {}
var icons := {}
var current := ""
var popup := ""
var bar := Panel.new()
var sheet := Panel.new()
var camera_key: Button
var hide_key: Button
var restore_key: Button
var shade := GradientTexture2D.new()

func setup(controller: Node, owner_hud: Control) -> void:
	app = controller
	hud = owner_hud
	mouse_filter = MOUSE_FILTER_IGNORE
	for symbol in Finish.SYMBOLS:
		icons[symbol] = Finish.icon(Finish.SYMBOLS[symbol])
	shade.gradient = Gradient.new()
	shade.gradient.offsets = PackedFloat32Array([0,0.37,1])
	shade.gradient.colors = PackedColorArray([Color("0c0e10a9"),Color("0c0e1094"),Color("0c0e1000")])
	shade.fill_to = Vector2.DOWN
	add_child(bar)
	bar.draw.connect(draw_bar)
	bar.mouse_force_pass_scroll_events = false
	for i in ITEMS.size():
		var id: String = ITEMS.keys()[i]
		var b := add_button(bar,id,ITEMS[id],select.bind(id),id)
		b.position = Vector2(i*CELL+3,6)
		b.size = Vector2(CELL-6,HEIGHT-12)
		b.add_theme_constant_override("h_separation",7)
	camera_key = add_button(self,"camera","",select.bind("view"),"view")
	hide_key = add_button(self,"hide","",hide_hud,"eye")
	hide_key.tooltip_text = "隐藏界面  H"
	restore_key = add_button(app,"restore","",restore_hud,"eye")
	restore_key.tooltip_text = "恢复界面  H"
	restore_key.hide()
	hud.visibility_changed.connect(func():
		restore_key.visible = not hud.visible
		if not hud.visible:
			hud.pack.cancel()
			close())
	add_child(sheet)
	refresh_theme()
	sheet.mouse_force_pass_scroll_events = false
	sheet.hide()
	for id in ["save","units","all","follow"]:
		hud.buttons[id].reparent(sheet,false)
		buttons[id] = hud.buttons[id]
	add_button(sheet,"manage","沙盘管理",select.bind("manage"))
	add_button(sheet,"boards","桌板",app.open_boards)
	add_button(sheet,"ground","地表",select.bind("ground"))
	for id in Ground.LABELS:
		add_button(sheet,"ground_"+id,Ground.LABELS[id],app.set_ground.bind(id))
	add_button(sheet,"back_manage","返回管理",select.bind("manage"))
	add_button(sheet,"return","返回菜单",select.bind("menu"))
	for id in ["clear","example","kit"]:
		hud.buttons[id].reparent(sheet,false)
		buttons[id] = hud.buttons[id]
		buttons[id].pressed.connect(close)
	buttons.clear.text = "清空沙盘"
	add_button(sheet,"settings","设置",open_settings)
	add_button(sheet,"home","保存并返回主页",leave)
	add_button(sheet,"mute","静音",toggle_audio)
	add_button(sheet,"reset_pack","手柄归位",reset_pack)
	add_button(sheet,"above","俯视",overhead)
	add_button(sheet,"near","近看",closeup)
	for id in ["all","follow"]:
		buttons[id].pressed.connect(close)

func refresh_theme() -> void:
	bar.add_theme_stylebox_override("panel",Finish.surface(Finish.DOCK,7,Finish.LINE,7))
	sheet.add_theme_stylebox_override("panel",Finish.surface(Finish.CASE,7,Finish.LINE,8))

func add_button(parent: Node, id: String, title: String, action: Callable, symbol := "") -> Button:
	var b := Button.new()
	b.name = id
	b.text = title
	b.focus_mode = Control.FOCUS_NONE
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	b.mouse_force_pass_scroll_events = false
	b.add_theme_font_override("font",Finish.FONT)
	b.add_theme_font_size_override("font_size",15)
	if symbol:
		b.icon = icons[symbol]
		b.add_theme_constant_override("icon_max_width",21)
		b.expand_icon = true
		b.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	b.pressed.connect(action)
	parent.add_child(b)
	buttons[id] = b
	return b

func close() -> void:
	if popup:
		popup = ""
		sync()

func hide_hud() -> void:
	app.cancel()
	hud.visible = false
	app.update_camera()

func restore_hud() -> void:
	hud.visible = true
	app.refresh()

func leave() -> void:
	close()
	app.home_requested.emit()

func open_settings() -> void:
	close()
	app.settings_requested.emit()

func reset_pack() -> void:
	close()
	hud.open_handset(true)

func toggle_audio() -> void:
	app.toggle_mute()

func overhead() -> void:
	close()
	app.overview()
	app.tilt = 1.56
	app.refresh()
	app.changed()

func closeup() -> void:
	close()
	app.following = false
	app.focus = app.motion.model.position
	app.tilt = 0.38
	app.yaw = 0.34
	app.zoom = 7.8
	app.refresh()
	app.changed()

func select(id: String) -> void:
	if id in ["view","menu","manage","ground"]:
		popup = "" if popup == id else id
		sync()
		return
	close()
	if id == "build":
		if app.editor and app.tool == "cars":
			app.switch_tool("build")
		else:
			app.set_editor(not app.editor)
	elif id == "cars":
		if not app.editor:
			app.set_editor(true)
		if app.placement.active:
			app.placement.cancel()
		else:
			app.switch_tool("cars")
			if not app.motion.running and app.placed:
				app.placement.begin()
	elif id == "drive":
		if not app.on_rails():
			if app.placement.active:
				hud.message("请先放车，或按 Esc 取消")
			elif app.placed:
				select("cars")
			else:
				hud.message("请先铺轨，再选择车辆")
			return
		if app.editor or hud.pack.dismissed or hud.pack.folded:
			hud.open_handset()
		else:
			hud.pack.set_compact(true)
			app.refresh()

func sync() -> void:
	size = Vector2(hud.w,hud.size.y)
	bar.position = Vector2(size.x-WIDTH-22,size.y-HEIGHT-22)
	bar.size = Vector2(WIDTH,HEIGHT)
	current = app.tool if app.editor else "drive"
	if popup:
		current = "menu" if popup in ["manage","ground"] else popup
	elif not app.editor and hud.pack.dismissed:
		current = ""
	for id in ITEMS:
		Finish.button(buttons[id],"active" if current == id else "dock")
	camera_key.text = "跟车" if app.following else ("俯视" if app.tilt > 1.5 else ("全景" if app.is_overview() else "自由"))
	camera_key.position = Vector2(size.x-176,15)
	camera_key.size = Vector2(88,37)
	hide_key.position = Vector2(size.x-63,15)
	hide_key.size = Vector2(40,37)
	for key in [camera_key,hide_key]:
		Finish.button(key,"top")
	restore_key.scale = hud.scale
	restore_key.position = Vector2(hud.size.x-63,16)*hud.factor
	restore_key.size = Vector2(40,36)
	Finish.button(restore_key,"soft")
	buttons.units.text = "铁路尺寸" if app.n_units else "N 规格"
	buttons.follow.text = "退出跟车" if app.following else "跟车"
	buttons.mute.text = "恢复声音" if app.muted else "静音"
	buttons.save.disabled = app.read_only
	buttons.mute.disabled = false
	for id in ["near","follow","reset_pack"]:
		buttons[id].disabled = not app.on_rails() or app.placement.active
	var menu := ["save","units","mute","reset_pack","manage"]
	if app.library:
		menu.append_array(["settings","home"])
	buttons.home.text = ("结束查看" if app.read_only else "保存")+"并返回主页"
	var view := ["all","above","near","follow"]
	buttons.boards.disabled = app.read_only
	buttons.ground.disabled = app.read_only
	buttons.ground.text = "地表  ·  "+Ground.LABELS[app.session.ground]
	var group := menu
	match popup:
		"view": group = view
		"manage": group = ["boards","ground","kit","example","clear","return"]
		"ground": group = ["ground_maple","ground_grass","ground_desert","back_manage"]
	var rows := ceili(group.size()/2.0)
	sheet.size = Vector2(314,17+48*rows)
	sheet.position = bar.position+Vector2(WIDTH-314,-sheet.size.y-12)
	sheet.visible = popup != ""
	for id in buttons:
		if buttons[id].get_parent() != sheet:
			continue
		buttons[id].visible = group.has(id)
	for i in group.size():
		var b: Button = buttons[group[i]]
		b.position = Vector2(11+(i%2)*150,11+int(i/2)*48)
		b.size = Vector2(292 if b == buttons.home else 142,42)
		if group[i].begins_with("ground_"):
			var surface: String = group[i].trim_prefix("ground_")
			Ground.style_button(b,surface,surface==app.session.ground)
			continue
		Finish.button(b,"ink" if b == buttons.home or (b == buttons.follow and app.following) else "soft")
	queue_redraw()
	bar.queue_redraw()

func _draw() -> void:
	draw_texture_rect(shade,Rect2(0,0,size.x,111),false)
	var left := Vector2(28,40)
	var title: String = app.board_name if app.board_name else "铁路沙盘"
	if app.read_only:
		title = "只读 · " + title
	if title.length() > 14:
		title = title.left(13) + "…"
	var width := Finish.FONT.get_string_size(title,HORIZONTAL_ALIGNMENT_LEFT,-1,18).x
	draw_string(Finish.FONT,left,title,HORIZONTAL_ALIGNMENT_LEFT,-1,18,OVERLAY_TEXT)
	draw_circle(left+Vector2(width+16,-7),2.2,Finish.GOLD,true,-1,true)
	var summary: String = "%d 节    /    " % app.placed+hud.distance_label(app.session.path.length)
	if app._awaiting_disk:
		summary = "写入中，请勿关闭网页"
	draw_string(Finish.FONT,left+Vector2(width+31,-1),summary,HORIZONTAL_ALIGNMENT_LEFT,-1,15,OVERLAY_TEXT)
	draw_line(Vector2(size.x-73,25),Vector2(size.x-73,41),Color("ffffff66"),1)
	draw_polyline(PackedVector2Array([Vector2(size.x-98,31),Vector2(size.x-94,35),Vector2(size.x-90,31)]),OVERLAY_TEXT,1.5,true)

func draw_bar() -> void:
	for i in range(1,5):
		bar.draw_line(Vector2(CELL*i,11),Vector2(CELL*i,HEIGHT-11),Finish.LINE if Finish.light else Color("ffffff28"))
	var slot := ITEMS.keys().find(current)
	if slot >= 0:
		bar.draw_rect(Rect2(CELL*slot+12,HEIGHT-3,CELL-24,3),Finish.AMBER)
