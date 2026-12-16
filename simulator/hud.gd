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
var stock := HBoxContainer.new()
var views := HBoxContainer.new()
var compact := false
var low := false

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
	for group in [stock, views]:
		add_child(group)
		group.add_theme_constant_override("separation", 4)
		group.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for i in 2:
		var btn := Button.new()
		stock.add_child(btn)
		init_button(btn, ["RS-1", "GG1"][i], app.select_train.bind(i))
	for i in 5:
		var btn := Button.new()
		views.add_child(btn)
		init_button(btn, ["全景", "侧面", "端面", "俯视", "车钩"][i], app.view.bind(i))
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
	var show_info: bool = app.preset != 4 and app.preset != -1
	title.visible = show_info
	plate.visible = show_info and not low
	brand.visible = show_info and not compact and not low

func sync() -> void:
	header()
	var rs: bool = app.current == 0
	title.text = "ALCO RS-1" if rs else "PRR GG1"
	plate.text = "C&NW   #1066    /    B-B" if rs else "PRR   #4935    /    2-C+C-2"
	for btn in stock.get_children():
		highlight(btn, btn.get_index() == app.current)
	for btn in views.get_children():
		highlight(btn, btn.get_index() == app.preset)
	light.text = "柔光" if app.warm else "暖阳"
	highlight(light, false)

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
		btn.custom_minimum_size = Vector2(60 if compact else 82,44)
	light.size = Vector2(64,44)
	light.position = Vector2(s.x-margin-64,margin)
	stock.reset_size()
	stock.position = Vector2(light.position.x-stock.size.x-12, margin)
	views.reset_size()
	views.position = Vector2((s.x-views.size.x)*0.5,s.y-(56 if low else 87))
	hint.visible = not low
	hint.text = "单指旋转   ·   双指缩放平移" if compact or DisplayServer.is_touchscreen_available() else "左键旋转    /    右键平移    /    滚轮缩放    /    双击复位    /    H 隐藏界面"
	hint.reset_size()
	hint.position = Vector2((s.x-hint.size.x)*0.5,s.y-36)
