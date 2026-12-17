extends CanvasLayer

const FONT := preload("res://assets/Label.otf")
const LOGO := preload("res://assets/rail.svg")
const INK := Color("193b36")
const PAPER := Color("faf9f5")
const MUTED := Color("3f5653")
var app: Node
var title := Label.new()
var plate := Label.new()
var hint := Label.new()
var brand := Label.new()
var mark := TextureRect.new()
var light := Button.new()
var calibration := Button.new()
var stock := HBoxContainer.new()
var views := HBoxContainer.new()
var compact := false
var low := false
var panel := HBoxContainer.new()
var pantos := HBoxContainer.new()
var readout := Button.new()
var play := Button.new()
var direction := Button.new()
var route := Button.new()
var reset := Button.new()
var speeds := [2.0, 5.0, 8.0, 15.0, 30.0, 60.0]

func setup(controller: Node) -> void:
	app = controller
	mark.texture = LOGO
	mark.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	mark.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(mark)
	make_label(brand, 13, INK)
	brand.text = "RAILWAY   /   SIMULATOR"
	make_label(title, 40, INK, true)
	make_label(plate, 15, MUTED)
	make_label(hint, 13, MUTED)
	var strip := style(Color("faf9f5e8"))
	strip.content_margin_left = 11
	strip.content_margin_right = 11
	strip.content_margin_top = 2
	strip.content_margin_bottom = 2
	strip.shadow_size = 0
	hint.add_theme_stylebox_override("normal", strip)
	for group in [stock, views, panel, pantos]:
		add_child(group)
		group.add_theme_constant_override("separation", 4)
		group.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for i in 2:
		var btn := Button.new()
		stock.add_child(btn)
		init_button(btn, app.stock[i].label, app.select_train.bind(i))
	for i in 6:
		var btn := Button.new()
		views.add_child(btn)
		init_button(btn, ["全景", "侧面", "端面", "俯视", "车钩", "轮对"][i], app.view.bind(i))
	for button in [play,direction,readout,route,reset]:
		panel.add_child(button)
	init_button(play,"开始",toggle_running)
	init_button(direction,"前进",reverse_direction)
	init_button(readout,"8 km/h",cycle_speed)
	init_button(route,"直线",func(): app.set_curve(1 if app.motion.curve==0 else (-1 if app.motion.curve==1 else 0)))
	init_button(reset,"复位",app.reset_motion)
	play.tooltip_text = "空格 / 开始 · 暂停"
	readout.tooltip_text = "点击切换速度"
	route.tooltip_text = "直线 / 左弯 / 右弯"
	for i in 2:
		var button := Button.new()
		pantos.add_child(button)
		init_button(button,"",toggle_arm.bind(i))
	add_child(calibration)
	init_button(calibration, "比例测试", app.scale_check)
	highlight(calibration, false)
	add_child(light)
	init_button(light, "暖阳", func(): app.set_light(not app.warm))

func make_label(label: Label, size_px: int, color: Color, bold := false) -> void:
	if not bold:
		label.add_theme_font_override("font", FONT)
	label.add_theme_color_override("font_color", color)
	label.add_theme_font_size_override("font_size", size_px)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(label)

func style(color: Color) -> StyleBoxFlat:
	var bg := StyleBoxFlat.new()
	bg.bg_color = color
	bg.set_corner_radius_all(8)
	bg.shadow_size = 3
	bg.shadow_offset = Vector2(0, 1)
	bg.shadow_color = Color("1328241f")
	return bg

func init_button(btn: Button, caption: String, callback: Callable) -> void:
	btn.focus_mode = Control.FOCUS_NONE
	btn.text = caption
	btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	btn.add_theme_font_override("font", FONT)
	btn.add_theme_font_size_override("font_size", 15)
	btn.add_theme_stylebox_override("pressed", style(Color("c8d7d1")))
	btn.add_theme_color_override("font_pressed_color", INK)
	btn.pressed.connect(callback)

func highlight(btn: Button, active: bool) -> void:
	btn.add_theme_stylebox_override("normal", style(INK if active else PAPER))
	btn.add_theme_stylebox_override("hover", style(Color("2a534b") if active else Color("e3ede6")))
	for state in ["font_color","font_hover_color","font_focus_color"]:
		btn.add_theme_color_override(state, PAPER if active else INK)

func header() -> void:
	var show_info: bool = app.preset >= 0 and app.preset < 4
	title.visible = show_info
	plate.visible = show_info and not low
	brand.visible = show_info and not compact and not low

func sync() -> void:
	header()
	var rs: bool = app.current == 0
	title.text = app.stock[app.current].name
	plate.text = "C&NW   #1066    /    B-B" if rs else "PRR   #4935    /    2-C+C-2"
	for btn in stock.get_children():
		highlight(btn, btn.get_index() == app.current)
	for btn in views.get_children():
		highlight(btn, btn.get_index() == app.preset)
	light.text = "柔光" if app.warm else "暖阳"
	highlight(light, false)
	play.text = "暂停" if app.motion.running else "开始"
	direction.text = "前进" if app.motion.direction > 0 else "倒车"
	readout.text = str(app.motion.speed).trim_suffix(".0") + " km/h"
	route.text = ["直线","左弯","右弯"][app.motion.curve]
	for btn in panel.get_children():
		highlight(btn,btn==play or (btn==direction and app.motion.direction<0) or (btn==route and app.motion.curve!=0))
	pantos.visible = not rs
	calibration.visible = rs
	for btn in pantos.get_children():
		var i := btn.get_index()
		var raised: bool = app.motion.targets[i] > 0
		btn.text = ["A ","B "][i] + ("降弓" if raised else "升弓")
		highlight(btn,raised)

func toggle_running() -> void:
	app.motion.running = not app.motion.running
	sync()

func reverse_direction() -> void:
	app.motion.direction *= -1
	sync()

func cycle_speed() -> void:
	var choices := speeds.duplicate()
	choices.append(app.stock[app.current].max_speed_kmh)
	app.motion.speed = choices[(choices.find(app.motion.speed)+1)%choices.size()]
	sync()

func toggle_arm(index: int) -> void:
	app.motion.targets[index] = 1.0 if app.motion.targets[index] == 0.0 else 0.0
	sync()

func layout(screen: Vector2) -> void:
	var factor := clampf(minf(screen.x / 1024, screen.y / 650), 0.85, 2.0)
	if screen.x < 600:
		factor = minf(1.0,screen.x/360)
	scale = Vector2.ONE * factor
	var s := screen/factor
	compact = s.x < 730
	var margin := 16.0 if compact else 24.0
	low = s.y < 500 and s.x > 570
	mark.size = Vector2(26,26)
	mark.position = Vector2(margin,margin)
	brand.position = mark.position + Vector2(35,2)
	title.add_theme_font_size_override("font_size",28 if compact or low else 43)
	title.position = Vector2(margin, margin+33) if not low else Vector2(margin+34,margin-4)
	plate.position = title.position + Vector2(1,39 if compact else 55)
	header()
	for btn in stock.get_children():
		btn.custom_minimum_size = Vector2(68 if compact else 86, 44)
	for btn in views.get_children():
		btn.custom_minimum_size = Vector2(52 if compact else 74,40)
	light.size = Vector2(64,44)
	light.position = Vector2(s.x-margin-64,margin)
	stock.reset_size()
	stock.position = Vector2(light.position.x-stock.size.x-12, margin)
	for btn in panel.get_children():
		btn.custom_minimum_size = Vector2((104 if btn == readout else 55) if compact else (125 if btn==readout else 80),42)
	for btn in pantos.get_children():
		btn.custom_minimum_size = Vector2(76,40)
	pantos.reset_size()
	pantos.position = Vector2(s.x-margin-pantos.size.x,margin+52)
	calibration.size = Vector2(84, 40)
	calibration.position = Vector2(s.x-margin-84, margin+52)
	calibration.visible = app.current == 0
	panel.reset_size()
	views.reset_size()
	if low and s.x>930:
		panel.position = Vector2(s.x/2+5,s.y-52)
		views.position = Vector2(s.x/2-views.size.x-5,s.y-52)
	else:
		panel.position = Vector2((s.x-panel.size.x)*0.5,s.y-54)
		views.position = Vector2((s.x-views.size.x)*0.5,s.y-100)
	hint.visible = not compact and not low and s.x > 950
	hint.text = "空格 开始/暂停   ·   F 方向   ·   H 隐藏"
	hint.reset_size()
	hint.position = Vector2(margin,s.y-43)
