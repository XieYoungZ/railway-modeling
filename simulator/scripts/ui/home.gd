extends Control
## One home for local boards. Browsing and editing a draft never write a board.
signal open_requested(path: String, vehicle: bool)
signal create_requested(title: String, layout: String, creative: bool, vehicle: bool, ground: String)
signal kit_requested
signal expansion_requested
signal resume_create
signal back_to_workshop
signal settings_requested
const Finish := preload("res://scripts/ui/dcc_style.gd")
const Ground := preload("res://scripts/ui/ground_style.gd")
const Plan := preload("res://scripts/ui/board_plan.gd")
const Collection := preload("res://scripts/ui/home_collection.gd")
const Layout := preload("res://scripts/construction/layout.gd")
const Badge := preload("res://scripts/ui/rs1_badge.gd")
const DESIGN := Vector2(1120,690)
const ICONS := {
	"new":"M12 3v18M3 12h18",
	"open":"M2 19V5h8l2 3h9v3M2 19l3-8h17l-3 8Z",
	"collection":"M3 4h18v16H3ZM3 10h18M3 15h18M10 7h4M10 12.5h4M10 17.5h4",
	"next":"M5 12h14M13 6l6 6-6 6",
	"back":"M19 12H5M11 6l-6 6 6 6",
	"continue":"M6 3l14 9-14 9Z",
}
const WARN := {"newer":"版本较新，无法打开","corrupt":"存档损坏，无法打开",
	"backup":"备份可读 · 只读查看","backup_bad":"备份异常 · 原档只读",
	"v1":"首盒旧档 · 保留原件","v2":"工坊旧档 · 保留原件"}
const SCREENS := {"new":"新游戏","load":"加载游戏","collection":"我的收藏","vehicles":"车辆仓库","kit":"打开首盒"}
var library: RefCounted
var boards: Array = []
var screen := "home"
var previous := "home"
var collection_tab := -1
var using_vehicle := false
var in_workshop := false
var page := 0
var draft := ""
var initial := "oval"
var ground := "maple"
var creative := false
var busy := false
var retry_create := false
var backdrop: Texture2D
var fade := GradientTexture2D.new()
var edges: Array[GradientTexture2D] = []
var icons := {}
var layer := Control.new()
var keys := {}
var input: LineEdit
var message_box: Label
var strong := FontVariation.new()

func setup(service: RefCounted, entries: Array, from_workshop := false) -> void:
	library = service
	boards = entries
	in_workshop = from_workshop
	strong.base_font = Finish.FONT
	strong.variation_embolden = 0.55
	for id in ICONS:
		icons[id] = Finish.icon(ICONS[id])
	icons.cars = Finish.icon(Finish.SYMBOLS.cars)
	icons.build = Finish.icon(Finish.SYMBOLS.build)
	icons.settings = Finish.icon(Finish.SYMBOLS.settings)
	fade.gradient = Gradient.new()
	fade.gradient.offsets = PackedFloat32Array([0,.055,.145,.25,1])
	fade.gradient.colors = PackedColorArray([Color("191d20"),Color("191d20df"),Color("191d2030"),Color("191d2000"),Color("191d2000")])
	fade.fill_to = Vector2.RIGHT
	# Canvas commands use texture RIDs; keep every mask alive between redraws.
	for edge in 3:
		var gradient := GradientTexture2D.new()
		gradient.gradient = Gradient.new()
		gradient.gradient.colors = PackedColorArray([Color("191d20"),Color("191d2000")])
		if edge==2:
			gradient.fill_from = Vector2.RIGHT
			gradient.fill_to = Vector2.ZERO
		else:
			gradient.fill_from = Vector2.DOWN if edge else Vector2.ZERO
			gradient.fill_to = Vector2.ZERO if edge else Vector2.DOWN
		edges.append(gradient)
	if not in_workshop:
		backdrop = load("res://assets/home/rs1.jpg")
	add_child(layer)
	layer.size = DESIGN
	get_viewport().size_changed.connect(_fit)
	_fit()
	show_page("kit" if in_workshop else "home")

func refresh_theme() -> void:
	# The settings sheet can only be opened from the landing page.
	if screen == "home":
		var notice := message_box.text
		show_page(screen)
		warn(notice)

func _fit() -> void:
	size = get_viewport_rect().size
	var factor := minf(size.x/DESIGN.x, size.y/DESIGN.y)
	layer.scale = Vector2.ONE*factor
	layer.position = ((size-DESIGN*factor)/2).round()
	queue_redraw()

func _draw() -> void:
	if screen != "home":
		draw_rect(Rect2(Vector2.ZERO,size), Finish.DOCK if Finish.light else Color("202325"))
		return
	draw_rect(Rect2(Vector2.ZERO,size), Color("191d20"))
	if not backdrop:
		return
	var span := minf(size.x*.73,layer.scale.x*878)
	var height := span*backdrop.get_height()/backdrop.get_width()
	var frame := Rect2(layer.position.x + 307*layer.scale.x,(size.y-height)*.46,span,height)
	draw_texture_rect(backdrop,frame,false)
	draw_texture_rect(fade,frame,false)
	# Fade the edges into the instrument case, including on taller windows.
	for edge in [0,1,2]:
		var zone := frame
		var gradient := edges[edge]
		if edge == 2:
			zone.size.x *= .13
			zone.position.x = frame.end.x-zone.size.x
		else:
			zone.size.y *= .20
			if edge:
				zone.position.y = frame.end.y-zone.size.y
		draw_texture_rect(gradient,zone,false)
	# The photograph and its captions keep the original dark studio background.
	if Finish.light:
		draw_rect(Rect2(0,0,roundf(layer.position.x + 380*layer.scale.x),size.y), Finish.WELL)

func _place(node: Control, x: float, y: float, w: float, h: float) -> void:
	layer.add_child(node)
	node.position = Vector2(x,y)
	node.size = Vector2(w,h)

func _plate(x: float,y: float,w: float,h: float,bg: Color,edge:=Color.TRANSPARENT,r:=6) -> Panel:
	var node := Panel.new()
	node.mouse_filter = MOUSE_FILTER_IGNORE
	node.add_theme_stylebox_override("panel",Finish.surface(bg,r,edge))
	_place(node,x,y,w,h)
	return node

func _label(s: String, x: float, y: float, w: float, px:=16, ink:=Finish.TEXT, font: Font = Finish.FONT, right:=false) -> Label:
	var node := Label.new()
	node.text = s
	node.add_theme_font_override("font",font)
	node.add_theme_font_size_override("font_size",px)
	node.add_theme_color_override("font_color",ink)
	node.clip_text = true
	node.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	node.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	if right:
		node.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_place(node,x,y,w,ceilf(px*1.6))
	return node

func _key(id: String, title: String, action: Callable, x: float,y: float,w: float,h: float, tone:="soft",symbol:="",px:=17) -> Button:
	var b := Button.new()
	keys[id] = b
	b.name = id
	b.text = title
	b.focus_mode = FOCUS_NONE
	b.mouse_default_cursor_shape = CURSOR_POINTING_HAND
	b.add_theme_font_override("font",strong if tone=="gold" else Finish.FONT)
	b.add_theme_font_size_override("font_size",px)
	Finish.button(b,tone)
	if symbol:
		b.icon = icons[symbol]
		b.expand_icon = true
		b.texture_filter = TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		b.add_theme_constant_override("icon_max_width",21)
		b.add_theme_constant_override("h_separation",16)
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		for state in Finish.STATES:
			b.get_theme_stylebox(state).content_margin_left = 20
	b.pressed.connect(func():
		if not busy:
			action.call())
	_place(b,x,y,w,h)
	return b

func _thumbnail(board: RefCounted, ring: bool, x: int, y: int, w: int, h: int) -> Plan:
	var thumb := Plan.new()
	thumb.setup(board,ring,w>250)
	_place(thumb,x,y,w,h)
	return thumb

func _brand() -> void:
	var mark := Control.new()
	_place(mark,54,44,37,32)
	mark.draw.connect(func():
		for i in 3:
			var origin := Vector2(2+i*10,27)
			mark.draw_line(origin,origin+Vector2(10,-24),Finish.AMBER,5.2,true))
	_label("RAILWAY  SIMULATOR",102,39,260,23,Finish.TEXT,Finish.DIGITS)

func show_page(id: String) -> void:
	if is_instance_valid(input):
		draft = input.text
		input = null
	for node in layer.get_children():
		layer.remove_child(node)
		node.queue_free()
	keys.clear()
	screen = id
	queue_redraw()
	if id=="home":
		collection_tab = -1
		_landing()
	else:
		_key("back","返回",go_back,32,32,118,46,"dock","back")
		_label(SCREENS[id],48,94,520,32,Finish.TEXT,strong)
		_label("RAILWAY  SIMULATOR",770,43,300,18,Finish.DIM,Finish.DIGITS,true)
		match id:
			"new": _new_board()
			"kit": _kit()
			"load": _load_game()
			"collection","vehicles":
				var content := Collection.new()
				_place(content,48,162,1024,488)
				content.request_kit.connect(unbox)
				content.request_expansion.connect(expansion_requested.emit)
				content.tab_selected.connect(func(tab: int): collection_tab = tab)
				content.use_vehicle.connect(_select_vehicle)
				content.setup(library.profile, library.has_kit(), id=="vehicles",collection_tab)
				if library.profile_error:
					content.disable_grants()
	if id == "home":
		message_box = _label("",408,650,650,15,Color("ff9380"))
	else:
		message_box = _label("",48,650,1024,15,Finish.ERROR)
	if library.profile_error and not in_workshop:
		warn("玩家资料异常，已暂停写入。请在加载游戏中查看可读的沙盘。")
	if retry_create and id=="new":
		warn("上次写入尚未完成，请重试。")

func warn(notice: String) -> void:
	message_box.text = notice

func go_back() -> void:
	if busy:
		return
	if retry_create:
		warn("请先重试保存，确认新沙盘已写入。")
		return
	if in_workshop:
		back_to_workshop.emit()
	elif screen=="kit":
		show_page(previous)
	elif screen=="new" and using_vehicle and boards:
		show_page("load")
	elif using_vehicle and screen in ["new","load"]:
		using_vehicle = false
		show_page("vehicles")
	else:
		using_vehicle = false
		show_page("home")

func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_ESCAPE:
		get_viewport().set_input_as_handled()
		if screen != "home":
			go_back()

func unbox() -> void:
	previous = screen
	show_page("kit")

func _select_vehicle() -> void:
	using_vehicle = true
	page = 0
	show_page("load" if boards else "new")

func _train(board: RefCounted) -> String:
	if not board.on_rails():
		return "未放车" if board.layout.tracks else ("仅景物" if board.layout.props else "空桌")
	if board.at_end():
		return "已到尽头 · 换向后发车"
	if board.train.running:
		return "继续行驶   %s km/h" % str(snappedf(board.actual_speed_kmh(),.1))
	return "已停车"

func _landing() -> void:
	_brand()
	_label("铁路沙盘",50,146,336,52,Finish.TEXT,strong)
	var latest: Dictionary = boards.front() if boards else {}
	var resume: bool = not latest.is_empty() and latest.status in ["","v1","v2"] and latest.session != null
	var y := 280
	if resume:
		_label(latest.name,54,231,300,19,Finish.AMBER,strong)
		_label("%s   /   %d 节" % [_train(latest.session),latest.session.layout.tracks.size()],54,264,340,15,Finish.DIM)
		y = 314
		_key("continue","继续游戏",_open.bind(latest.path),54,y,278,55,"gold","continue",20)
		y += 66
	else:
		_label("N GAUGE    /    1 : 160",56,226,318,19,Finish.DIM,Finish.DIGITS)
	_key("new","新游戏",show_page.bind("new"),54,y,278,55,"dock" if resume else "gold","new",19).disabled = not library.profile_error.is_empty()
	_key("load","加载游戏",show_page.bind("load"),54,y+59,278,54,"dock","open",19)
	_plate(57,y+123,265,1,Finish.LINE,Color.TRANSPARENT,0)
	_key("vehicles","车辆仓库",show_page.bind("vehicles"),54,y+135,278,50,"dock","cars",18)
	_key("collection","我的收藏",show_page.bind("collection"),54,y+188,278,50,"dock","collection",18)
	_key("settings","设置",settings_requested.emit,54,y+241,278,50,"dock","settings",18)
	_label("ALCO  RS-1",780,582,280,28,Color("fffefa"),Finish.DIGITS,true)
	_label("C&NW    /    1066",790,625,270,17,Color("f4b458"),Finish.DIGITS,true)

func _default_title() -> String:
	var n := boards.size()+1
	var titles := {}
	for entry in boards:
		titles[entry.name] = true
	while titles.has("沙盘 %02d" % n):
		n += 1
	return "沙盘 %02d" % n

func _choose(layout: String, unlimited: bool) -> void:
	initial = layout
	creative = unlimited or initial=="maple"
	show_page("new")

func _pick_ground(id: String, preview: Plan) -> void:
	ground = id
	preview.ground = ground
	for option in Ground.LABELS:
		Ground.style_button(keys["ground_"+option],option,option==ground)

func _new_board() -> void:
	if draft.is_empty():
		draft = _default_title()
	_label("沙盘名称",48,177,260,17,Finish.DIM)
	input = LineEdit.new()
	input.text = draft
	input.name = "BoardName"
	input.placeholder_text = "输入沙盘名称"
	input.select_all_on_focus = true
	input.max_length = 24
	input.clear_button_enabled = true
	input.add_theme_font_override("font",Finish.FONT)
	input.add_theme_font_size_override("font_size",20)
	input.add_theme_color_override("font_color",Finish.TEXT)
	input.add_theme_color_override("caret_color",Finish.AMBER)
	input.add_theme_color_override("font_selected_color",Finish.TEXT)
	input.add_theme_color_override("font_placeholder_color",Finish.DIM)
	input.add_theme_color_override("font_uneditable_color",Finish.DIM)
	input.add_theme_color_override("clear_button_color",Finish.DIM)
	input.add_theme_color_override("clear_button_color_pressed",Finish.AMBER)
	input.add_theme_color_override("selection_color",Finish.GOLD if Finish.light else Color("876131"))
	for state in ["normal","focus","read_only"]:
		var style := Finish.surface(Finish.WELL,5,Finish.AMBER if state=="focus" else Finish.LINE)
		style.content_margin_left = 16
		style.content_margin_right = 12
		input.add_theme_stylebox_override(state,style)
	_place(input,48,216,442,52)
	_label("初始布局",48,301,250,17,Finish.DIM)
	_label("玩法",48,421,200,17,Finish.DIM)
	var sample := initial=="maple"
	var layouts := {"oval":"M1-PC 环线","empty":"空白桌面","maple":"枫林环线"}
	var x := 48
	for id in layouts:
		var button := _key(id,layouts[id],_choose.bind(id,creative),x,340,142,52,"ink" if initial==id else "soft")
		button.disabled = retry_create
		x += 150
	_key("limited","套装模式",_choose.bind(initial,false),48,460,214,52,"soft" if creative else "ink").disabled = retry_create or sample
	_key("creative","创意模式",_choose.bind(initial,true),276,460,214,52,"ink" if creative else "soft").disabled = retry_create
	input.editable = not retry_create
	var help := "轨件和景物不限量，不会加入收藏。" if creative else "使用已收藏的零件，每张沙盘独立计算余量。"
	_label("枫林环线仅限创意模式，可自由改建。" if sample else help,48,532,470,16,Finish.DIM)
	_plate(548,173,524,391,Finish.WELL,Finish.LINE)
	var example: RefCounted = library.maple_loop() if sample else null
	var count := "16 节   /   534.91 m" if initial=="oval" else "0 节"
	var tip := "铺好环线后，将 RS-1 拖到轨道上。" if initial=="oval" else "从第一节轨道开始，随时可以放车。"
	if example:
		count = "%d 节   /   %.2f m" % [example.layout.tracks.size(),example.path.length]
		tip = "5 块桌板拼成 U 形，按空格发车，按 C 跟车。"
	var preview := _thumbnail(example,initial=="oval",575,188,470,272)
	_label(layouts[initial],579,474,210,22,Finish.TEXT,strong)
	_label(count,788,479,248,16,Finish.AMBER,Finish.FONT,true)
	_label(tip,579,519,460,16,Finish.DIM)
	_label("地表",48,603,68,17,Finish.DIM)
	x = 124
	for id in Ground.LABELS:
		var button := _key("ground_"+id,Ground.LABELS[id],_pick_ground.bind(id,preview),x,590,116,52)
		button.disabled = retry_create
		x += 125
	_pick_ground(ground,preview)
	var needed: bool = not creative and not library.has_kit()
	var action := "打开首盒" if needed else ("重试保存" if retry_create else "创建沙盘")
	_key("create",action,_create,824,590,248,55,"gold","next",19).disabled = not library.profile_error.is_empty()
	if using_vehicle:
		_label("已选车辆    RS-1    /    C&NW 1066",548,109,524,17,Finish.AMBER,Finish.FONT,true)

func _create() -> void:
	draft = input.text.strip_edges()
	if retry_create:
		resume_create.emit()
	elif not draft:
		warn("请先填写沙盘名称")
	elif not creative and not library.has_kit():
		unbox()
	else:
		create_requested.emit(draft,initial,creative,using_vehicle,ground)

func _kit() -> void:
	_plate(48,165,487,393,Finish.WELL,Finish.LINE)
	_thumbnail(null,true,73,187,437,247)
	_label("M1-PC",80,455,274,29,Finish.TEXT,Finish.DIGITS)
	_label("16 节",346,463,149,18,Finish.AMBER,Finish.FONT,true)
	_label("环线套装   /   N 规格",80,507,400,16,Finish.DIM)
	_label("套装清单",590,166,420,21,Finish.TEXT,strong)
	var counts := Layout.stock(false)
	var i := 0
	for code in counts:
		var x := 590 + (i%2)*247
		var y := 226 + floori(i/2.0)*45
		_label(code,x,y,156,18)
		_label("× %d" % counts[code],x+148,y,52,17,Finish.AMBER,Finish.FONT,true)
		i += 1
	_plate(590,377,480,1,Finish.LINE,Color.TRANSPARENT,0)
	var badge := Control.new()
	_place(badge,590,407,184,65)
	badge.draw.connect(func(): Badge.draw(badge,Vector2.ZERO,false))
	_label("游戏赠车",812,403,230,16,Finish.DIM)
	_label("RS-1   /   C&NW 1066",812,434,260,22,Finish.TEXT,Finish.DIGITS)
	_label("赠车已在仓库。首盒只需领取一次，所有沙盘都能使用。",590,512,493,16,Finish.DIM)
	_key("claim","确认领取",kit_requested.emit,824,590,248,55,"gold","next",19).disabled = not library.profile_error.is_empty()

func _turn(delta: int) -> void:
	page += delta
	show_page("load")

func _date(stamp: float) -> String:
	if stamp <= 0:
		return ""
	var offset: int = Time.get_time_zone_from_system().bias
	return Time.get_datetime_string_from_unix_time(int(stamp)+60*offset,true).left(16)

func _open(path: String) -> void:
	open_requested.emit(path,using_vehicle)

func _load_game() -> void:
	var count := boards.size()
	if not count:
		_plate(48,172,1024,372,Finish.WELL,Finish.LINE)
		_thumbnail(null,true,102,227,415,244)
		_label("还没有沙盘",598,253,400,28,Finish.TEXT,strong)
		_label("从一圈 M1-PC 或一张空桌开始。",598,316,410,17,Finish.DIM)
		_key("first","新游戏",show_page.bind("new"),598,392,244,52,"gold","new").disabled = not library.profile_error.is_empty()
		return
	var pages := ceili(count/4.0)
	page = clampi(page,0,pages-1)
	_label("已选 RS-1  ·  选择要进入的沙盘" if using_vehicle else "最近保存     /     %d 张沙盘" % count,620,109,450,16,Finish.DIM,Finish.FONT,true)
	for i in range(page*4,mini(count,page*4+4)):
		var item: Dictionary = boards[i]
		var board: RefCounted = item.session
		var y := 170+i%4*102
		_plate(48,y,1024,92,Finish.CASE,Finish.LINE)
		if board:
			_thumbnail(board,false,63,y+4,156,84)
		else:
			_label("无法读取",87,y+32,130,16,Finish.ERROR)
		_label(item.name,248,y+12,316,20,Finish.TEXT,strong)
		_label(_date(item.stamp),248,y+50,270,15,Finish.DIM)
		if board:
			var mode := "创意" if board.creative else "套装"
			_label("%s模式   /   %s   /   %d 节" % [mode,Ground.LABELS[board.ground],board.layout.tracks.size()],580,y+12,312,17)
		var state: String = WARN.get(item.status,"")
		if not state and board:
			state = _train(board)
		_label(state,580,y+48,332,16,Finish.AMBER if board else Finish.ERROR)
		var readonly: bool = item.status in ["backup","backup_bad"]
		var label := "只读查看" if readonly else ("进入" if board else "不可用")
		_key("slot%d" % i,label,_open.bind(item.path),911,y+22,138,48,"soft").disabled = not board
	_key("another","新游戏",show_page.bind("new"),48,602,174,47,"dock","new").disabled = not library.profile_error.is_empty()
	if pages>1:
		_key("prev","上一页",_turn.bind(-1),763,602,103,45).disabled = page==0
		_label("%d / %d" % [page+1,pages],870,609,72,17,Finish.DIM,Finish.FONT,true)
		_key("next","下一页",_turn.bind(1),969,602,103,45).disabled = page+1>=pages
