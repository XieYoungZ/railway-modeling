extends Control
## The handset only requests actions. Displayed speed and braking come from the train.
signal changed()

const Finish := preload("res://scripts/ui/dcc_style.gd")
const FONT := preload("res://assets/Label.otf")
const NUMBER := preload("res://assets/BarlowCondensed-SemiBold.ttf")
const WIDTH := 212.0
const HEIGHT := 332.0
const COMPACT_HEIGHT := 62.0
const TITLE := Rect2(0,0,117,59)
const PIN := Rect2(117,21,27,34)
const FOLD := Rect2(144,21,27,34)
const CLOSE := Rect2(171,21,27,34)
const MINI_RUN := Rect2(84,21,32,33)
const RUN := Rect2(140,158,57,43)
const REVERSE := Rect2(140,210,57,43)
const HORN := Rect2(14,277,87,36)
const FOLLOW := Rect2(111,277,87,36)
const CENTER := Vector2(72,205)
const ARC_START := PI * .75
const ARC_SPAN := PI * 1.5
const INK := Color("1e291b")
const WHITE := Color("f5f6f5")
const SILVER := Color("d6dbdd")
const AMBER := Color("ffb44d")
const BLACK := Color("101214")
enum Hit { NONE, HEADER, PIN, FOLD, CLOSE, DIAL, RUN, REVERSE, HORN, FOLLOW }

var app: Node
var pinned := false
var folded := false
var dismissed := false
var offset_from_home := Vector2.ZERO
var _down := Hit.NONE
var _hover := Hit.NONE
var _turn := 0.0
var _on_scale := false
var _flash := 0.0
var _grain: ImageTexture

func setup(controller: Node) -> void:
	app = controller
	size = Vector2(WIDTH, HEIGHT)
	mouse_filter = MOUSE_FILTER_STOP
	mouse_force_pass_scroll_events = false
	texture_repeat = TEXTURE_REPEAT_ENABLED
	mouse_exited.connect(func(): _hover_at(Hit.NONE))
	visibility_changed.connect(cancel)
	set_process(false)
	# A small, deterministic texture keeps the finish steady as the LCD refreshes.
	var pixels := PackedByteArray()
	pixels.resize(64 * 64)
	var rng := RandomNumberGenerator.new()
	rng.seed = 1066
	for i in pixels.size():
		pixels[i] = rng.randi() & 255
	_grain = ImageTexture.create_from_image(Image.create_from_data(64,64,false,Image.FORMAT_L8,pixels))

func set_compact(on: bool) -> void:
	if folded != on:
		cancel()
	folded = on
	size = Vector2(WIDTH, COMPACT_HEIGHT if folded else HEIGHT)
	queue_redraw()

func cancel() -> void:
	_down = Hit.NONE
	_hover_at(Hit.NONE)
	queue_redraw()

func horn_light() -> void:
	_flash = .32
	set_process(true)
	queue_redraw()

func _process(dt: float) -> void:
	_flash -= dt
	if _flash <= 0:
		set_process(false)
		queue_redraw()

func _hit(at: Vector2) -> Hit:
	if not Rect2(Vector2.ZERO,size).has_point(at):
		return Hit.NONE
	if PIN.has_point(at): return Hit.PIN
	if FOLD.has_point(at): return Hit.FOLD
	if CLOSE.has_point(at): return Hit.CLOSE
	if folded and MINI_RUN.has_point(at): return Hit.RUN
	if folded or at.y < TITLE.end.y: return Hit.HEADER
	if at.distance_to(CENTER) <= 60: return Hit.DIAL
	if RUN.has_point(at): return Hit.RUN
	if REVERSE.has_point(at): return Hit.REVERSE
	if HORN.has_point(at): return Hit.HORN
	if FOLLOW.has_point(at): return Hit.FOLLOW
	return Hit.NONE

func _hover_at(item: Hit) -> void:
	if item == _hover:
		return
	_hover = item
	match item:
		Hit.NONE: mouse_default_cursor_shape = CURSOR_ARROW
		Hit.HEADER: mouse_default_cursor_shape = CURSOR_MOVE
		Hit.DIAL: mouse_default_cursor_shape = CURSOR_DRAG
		_: mouse_default_cursor_shape = CURSOR_POINTING_HAND
	queue_redraw()

func _get_tooltip(at: Vector2) -> String:
	match _hit(at):
		Hit.HEADER: return "拖动移动遥控器"
		Hit.PIN: return "取消固定" if pinned else "固定遥控器"
		Hit.FOLD: return "展开遥控器" if folded else "折叠遥控器"
		Hit.CLOSE: return "关闭遥控器"
		Hit.DIAL: return "上拖或右拖加速，滚轮微调"
		Hit.RUN: return "空格 · 启停并保留设定速度"
		Hit.REVERSE: return "F · 停稳后换向"
		Hit.HORN: return "B · 鸣笛　M · 开关声音"
		Hit.FOLLOW: return "C · 退出跟车" if app.following else "C · 跟车"
	return ""

func _activate(item: Hit) -> void:
	match item:
		Hit.PIN:
			pinned = not pinned
			changed.emit()
		Hit.FOLD:
			set_compact(not folded)
			changed.emit()
		Hit.CLOSE:
			pinned = false
			dismissed = true
			changed.emit()
		Hit.RUN: app.toggle_run()
		Hit.REVERSE: app.reverse() # The controller blocks a reversal in motion.
		Hit.HORN: app.blow_horn()
		Hit.FOLLOW: app.toggle_follow()

# Drag the knob in either axis. The scale also accepts direct clicks, with
# hard stops across the dead sector so moving past zero never gives full power.
func _dial(at: Vector2, delta: Vector2, fresh: bool) -> void:
	if _on_scale:
		if at.distance_to(CENTER) < 12:
			return
		var angle := fposmod((at-CENTER).angle()-ARC_START,TAU)
		if fresh:
			if angle > ARC_SPAN:
				_on_scale = false
				return
			_turn = angle/ARC_SPAN
		else:
			_turn += angle_difference(_turn*ARC_SPAN,angle)/ARC_SPAN
	else:
		_turn += (delta.x-delta.y)/175.0
	_turn = clampf(_turn,0,1)
	var speed := snappedf(_turn*app.max_speed,.5)
	if not is_equal_approx(speed,app.motion.speed):
		app.set_speed(speed)

func _gui_input(event: InputEvent) -> void:
	if not event is InputEventMouse:
		return
	accept_event()
	var item := _hit(event.position)
	if event is InputEventMouseMotion:
		if _down == Hit.HEADER:
			offset_from_home += event.relative
			changed.emit()
		elif _down == Hit.DIAL:
			_dial(event.position,event.relative,false)
		else:
			_hover_at(item)
		return
	if not event is InputEventMouseButton:
		return
	if event.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
		if event.pressed and item == Hit.DIAL:
			app.nudge(1 if event.button_index == MOUSE_BUTTON_WHEEL_UP else -1)
		return
	if event.button_index != MOUSE_BUTTON_LEFT:
		return
	if event.pressed:
		_down = item
		if item == Hit.DIAL:
			_turn = app.motion.speed/app.max_speed
			_on_scale = event.position.distance_to(CENTER) >= 46
			if _on_scale:
				_dial(event.position,Vector2.ZERO,true)
	else:
		var previous := _down
		_down = Hit.NONE
		if previous == Hit.DIAL:
			app.save_now()
		elif previous == item:
			_activate(item)
	queue_redraw()

func _plate(rect: Rect2, radius: int, color: Color, depth := 0) -> void:
	var style := StyleBoxFlat.new()
	style.bg_color = color
	style.set_corner_radius_all(radius)
	if depth:
		style.shadow_color = Color("07060970")
		style.shadow_offset = Vector2(0, depth*.48)
		style.shadow_size = depth
	draw_style_box(style,rect)

# Rounded color ramp for the injection-moulded housing, LCD and key caps.
func _finish(rect: Rect2, r: float, top: Color, bottom: Color, diagonal := 0.0) -> void:
	var outline := PackedVector2Array()
	var colors := PackedColorArray()
	for corner in 4:
		var x := rect.end.x-r if corner in [0,1] else rect.position.x+r
		var y := rect.end.y-r if corner in [1,2] else rect.position.y+r
		for j in 9:
			var p := Vector2(x,y) + Vector2.from_angle((corner-1+j/8.0)*PI*.5)*r
			outline.append(p)
			var t := (p-rect.position)/rect.size
			colors.append(top.lerp(bottom,lerpf(t.y,t.x,diagonal)))
	draw_polygon(outline,colors)

func _label(x: float, y: float, txt: String, px: int, color: Color, font: Font = FONT) -> float:
	draw_string(font,Vector2(x,y),txt,HORIZONTAL_ALIGNMENT_LEFT,-1,px,color)
	return x+font.get_string_size(txt,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x

func _line(a: Vector2, b: Vector2, ink: Color, width := 1.25) -> void:
	draw_line(a,b,ink,width,true)

func _disc(at: Vector2, radius: float, color: Color) -> void:
	draw_circle(at,radius,color,true,-1,true)

func _header() -> void:
	# Only the moulded case and its printing change. Keep the LCD, dial and lamps.
	var ivory := Finish.light
	var lettering := Finish.TEXT if ivory else WHITE
	var secondary := Finish.DIM if ivory else SILVER
	var accent := Finish.AMBER if ivory else AMBER
	var top := Color("fffef9") if ivory else Color("46494d")
	var bottom := Color("d6d6cf") if ivory else Color("222529")
	_plate(Rect2(Vector2.ZERO,size),17,Color("848681") if ivory else Color("0d1011"),19)
	_plate(Rect2(0,0,WIDTH,size.y-4),16,Color("b6b8b2") if ivory else Color("15181a"))
	_plate(Rect2(1,1,WIDTH-2,size.y-7),15,Color("fffffd") if ivory else Color("83888b"))
	_finish(Rect2(2,2,WIDTH-4,size.y-8),14,top,bottom,.35)
	draw_texture_rect(_grain,Rect2(6,6,WIDTH-12,size.y-16),true,Color(1,1,1,.035))
	for i in 13:
		draw_rect(Rect2(65+i*6.5,12,4.5,4.5),Color("ffffff") if ivory else Color("595e62"))
		draw_rect(Rect2(65+i*6.5,12,3.4,4),Color("555753") if ivory else BLACK)
	if folded:
		var x := _label(12,38,_speed(app.actual_speed_kmh()),23,lettering,NUMBER)
		_label(x+3,38,"km/h",12,secondary,NUMBER)
		_label(13,51,"设定",10,secondary)
		_label(38,51,_speed(app.motion.speed),13,accent,NUMBER)
		_button(Hit.RUN,MINI_RUN,"",app.motion.running)
	else:
		_plate(Rect2(14,27,23,23),5,AMBER)
		_label(21,44,"A",16,BLACK,NUMBER)
		_label(44,44,"RS-1",17,lettering,NUMBER)
		_label(79,43,"1066",14,secondary,NUMBER)
	for item in [Hit.PIN,Hit.FOLD,Hit.CLOSE]:
		var c: Vector2 = [PIN,FOLD,CLOSE][item-Hit.PIN].get_center()
		var ink := accent if item == Hit.PIN and pinned else secondary
		if _hover == item:
			_plate(Rect2(c-Vector2(12,12),Vector2(24,24)),5,Color("00000014") if ivory else Color("ffffff1a"))
		match item:
			Hit.PIN:
				var d := Vector2(.82,.57)
				var v := Vector2(-d.y,d.x)
				var head := c-v*5
				var tip := c+v*2
				_line(head-d*3.5,head+d*3.5,ink)
				_line(tip,tip+v*5,ink)
				for s in [-1,1]:
					_line(head+d*2*s,c+d*2*s,ink)
					_line(c+d*2*s,tip+d*4*s,ink)
				_line(tip-d*4,tip+d*4,ink)
			Hit.FOLD:
				_line(c-Vector2(5,0),c+Vector2(5,0),ink)
				if folded: _line(c-Vector2(0,5),c+Vector2(0,5),ink)
			Hit.CLOSE:
				for s in [-1,1]:
					_line(c-Vector2(5,5*s),c+Vector2(5,5*s),ink)

func _speed(value: float) -> String:
	return "%.1f" % value if not is_equal_approx(value,roundf(value)) else str(roundi(value))

func _lcd(running: bool) -> void:
	_plate(Rect2(14,63,184,70),7,Color("797d7e"))
	_plate(Rect2(14,62,184,70),7,BLACK)
	_plate(Rect2(17,65,178,64),4,Color("899278"))
	_finish(Rect2(18,67,177,62),4,Color("e4ead0"),Color("bdc9ac"),.56)
	var speed: float = app.actual_speed_kmh()
	var number := _speed(speed)
	var right := _label(26,115,number,39 if number.length()>3 else 49,INK,NUMBER)
	_label(right+3,115,"km/h",13,INK,NUMBER)
	var forward: bool = app.motion.direction > 0
	var status := "前进" if forward else "倒车"
	if app.at_end(): status = "尽头"
	elif running and speed < app.motion.speed: status = "减速"
	if running:
		var d := 1 if forward else -1
		draw_colored_polygon(PackedVector2Array([Vector2(146-4*d,79),Vector2(146+4*d,84),Vector2(146-4*d,89)]),INK)
	else:
		_plate(Rect2(142,80,8,8),1,INK)
	_label(157,89,status,12,INK)
	var target := _speed(app.motion.speed)
	var start := 186-NUMBER.get_string_size(target,HORIZONTAL_ALIGNMENT_LEFT,-1,17).x
	_label(start-29,112,"设定",12,INK)
	_label(start,113,target,17,INK,NUMBER)

func _knob() -> void:
	var theta: float = ARC_START+ARC_SPAN*app.motion.speed/app.max_speed
	var ticks := Color("414540") if Finish.light else SILVER
	for i in 41:
		var ray := Vector2.from_angle(ARC_START+ARC_SPAN*i/40)
		_line(CENTER+ray*53,CENTER+ray*(58 if i%5==0 else 56),ticks,1.4 if i%5==0 else .85)
	_label(22,262,"0",14,ticks,NUMBER)
	_label(103,262,_speed(app.max_speed),14,ticks,NUMBER)
	_disc(CENTER+Vector2(0,3),51,Color("121415a0"))
	_disc(CENTER,51,BLACK)
	# Light stays fixed on the metal rim while the flutes rotate with the dial.
	for i in 72:
		var a := TAU*i/72
		var shine := .5+.36*sin(2*a+.7)-.13*sin(5*a)
		draw_arc(CENTER,48,a,a+.096,4,Color("43484c").lerp(Color("dedfdf"),shine),2.8,true)
	_disc(CENTER,46.5,BLACK)
	for i in 72:
		var ray := Vector2.from_angle(theta+TAU*i/72)
		_line(CENTER+ray*42,CENTER+ray*45,Color("83888a"),1.0)
	_disc(CENTER,42,Color("101316"))
	_disc(CENTER-Vector2(0,1),40,Color("87898a"))
	var bright := Color("63676a") if _down == Hit.DIAL or _hover == Hit.DIAL else Color("515457")
	for i in 32:
		var t := i/32.0
		_disc(CENTER-Vector2(10,16)*t,40-28*t,Color("232629").lerp(bright,t))
	var ray := Vector2.from_angle(theta)
	var well := CENTER-ray*23
	_disc(well+Vector2(0,1),13.5,Color("707476"))
	_disc(well,13.5,BLACK)
	for i in 16:
		var t := i/16.0
		_disc(well+Vector2(2,4)*t,13-5*t,BLACK.lerp(Color("494d50"),t))
	_line(CENTER+ray*16,CENTER+ray*39,Color("312a1b"),7)
	_line(CENTER+ray*17,CENTER+ray*39,AMBER,5)

func _button(item: Hit, rect: Rect2, title: String, active := false) -> void:
	var ivory := Finish.light
	var light := Color("fffefa") if ivory else Color("4b4e53")
	var dark := Color("dcddd7") if ivory else Color("373a3e")
	var ink := Finish.TEXT if ivory else WHITE
	if item == Hit.RUN:
		ink = WHITE
		light = Color("dd5535") if active else Color("32826b")
		dark = Color("b73321") if active else Color("1f6454")
	elif item == Hit.REVERSE and active:
		ink = Color("797c76") if ivory else Color("a5a7a7")
	elif active:
		ink = Finish.AMBER if ivory else AMBER
		light = Color("fff2d6") if ivory else Color("5a5146")
		if ivory:
			dark = Color("f9cf91")
	if _hover == item:
		light = light.lightened(.15)
		dark = dark.lightened(.1)
	_plate(rect,5,Color("848681") if ivory else BLACK,2)
	rect.size.y -= 3
	if _down == item and _hover == item:
		rect.position.y += 2
	_finish(rect.grow(-1),4,light,dark)
	_line(rect.position+Vector2(4,1.6),rect.position+Vector2(rect.size.x-4,1.6),Color("ffffff40"),1)
	var c := rect.get_center()
	if title:
		c.x -= 16
		_label(c.x+11,c.y+5,title,13,ink)
	match item:
		Hit.RUN:
			if active:
				_plate(Rect2(c-Vector2(5,5),Vector2(10,10)),1,ink)
			else:
				draw_colored_polygon(PackedVector2Array([c+Vector2(-4,-6),c+Vector2(5,0),c+Vector2(-4,6)]),ink)
		Hit.REVERSE:
			for s in [-1,1]:
				_line(c+Vector2(-6,-2)*s,c+Vector2(6,-2)*s,ink)
				_line(c+Vector2(6,-2)*s,c+Vector2(3,-5)*s,ink)
		Hit.HORN:
			var shape := PackedVector2Array()
			for xy in [Vector2(-7,-2),Vector2(-4,-2),Vector2(0,-5),Vector2(0,5),Vector2(-4,2),Vector2(-7,2),Vector2(-7,-2)]:
				shape.append(c+xy)
			draw_polyline(shape,ink,1.2,true)
			for r in [4,7]:
				draw_arc(c,r,-.8,.8,10,ink,1.2,true)
		Hit.FOLLOW:
			for x in [-1,1]:
				for y in [-1,1]:
					var corner := c+Vector2(6*x,6*y)
					_line(corner,corner-Vector2(4*x,0),ink)
					_line(corner,corner-Vector2(0,4*y),ink)
			draw_circle(c,3,ink,false,1.2,true)

func _draw() -> void:
	if not app:
		return
	_header()
	if folded:
		return
	var running: bool = app.motion.running
	_lcd(running)
	_knob()
	_button(Hit.RUN,RUN,"停车" if running else "发车",running)
	_button(Hit.REVERSE,REVERSE,"换向",running)
	_button(Hit.HORN,HORN,"鸣笛",_flash>0)
	_button(Hit.FOLLOW,FOLLOW,"跟车",app.following)
