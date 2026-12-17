extends Control
## Single-consist controller. It reads the active motion state; drawing or
## attaching a controller never issues an instruction to the locomotive.
const FONT := preload("res://assets/Label.otf")
const WIDTH := 606.0
const HEIGHT := 136.0
const CENTER := Vector2(374,68)
const ARC_START := PI * 0.75
const ARC_SPAN := PI * 1.5
const RUN := Rect2(188,20,106,43)
const REVERSE := Rect2(188,73,106,43)
const HORN := Rect2(465,20,116,43)
const MUTE := Rect2(465,73,116,43)
const PAPER := Color("fff8e9")
const SOFT := Color("b8cdc9")
const ORANGE := Color("ffbd66")
const GREEN := Color("8aebac")
const DARK := Color("102925")

var app: Node
var dragging := false
var relative := false
var last := 0.0
var down := -1
var hovered := -1
var horn_timer := 0.0

func setup(owner_app: Node) -> void:
	app = owner_app
	size = Vector2(WIDTH,HEIGHT)
	mouse_filter = MOUSE_FILTER_STOP
	mouse_force_pass_scroll_events = false
	mouse_exited.connect(func():
		hovered = -1
		queue_redraw())
	visibility_changed.connect(cancel)
	set_process(false)

func cancel() -> void:
	dragging = false
	down = -1
	queue_redraw()

func _process(dt: float) -> void:
	horn_timer -= dt
	if horn_timer <= 0:
		set_process(false)
		queue_redraw()

func horn_light() -> void:
	horn_timer = 0.32
	set_process(true)
	queue_redraw()

func hit(at: Vector2) -> int:
	if at.distance_to(CENTER) <= 65:
		return 4
	for i in 4:
		if [RUN, REVERSE, HORN, MUTE][i].has_point(at):
			return i
	return -1

# Unwrap 270 degrees of travel. The dead sector below the knob is a hard
# stop: dragging across it must never send a stopped train to full power.
func read_dial(at: Vector2, fresh: bool) -> void:
	var offset := at-CENTER
	if offset.length() < 10:
		return
	var a := fposmod(offset.angle()-ARC_START,TAU)
	if fresh:
		last = clampf(a/ARC_SPAN,0,1) if a <= ARC_SPAN else (0.0 if a > 1.75*PI else 1.0)
	else:
		var change := angle_difference(last*ARC_SPAN, a)
		last = clampf(last + change/ARC_SPAN,0,1)
	app.set_speed(snappedf(last*app.max_speed,0.5))

func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		hovered = hit(event.position)
		mouse_default_cursor_shape = CURSOR_POINTING_HAND if hovered >= 0 else CURSOR_ARROW
		if dragging:
			if relative:
				last = clampf(last+(event.relative.x-event.relative.y)/175.0,0,1)
				app.set_speed(snappedf(last*app.max_speed,0.5))
			else:
				read_dial(event.position,false)
		queue_redraw()
		accept_event()
	if not event is InputEventMouseButton:
		return
	accept_event()
	var item := hit(event.position)
	if event.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
		if event.pressed and item == 4:
			app.nudge(1 if event.button_index == MOUSE_BUTTON_WHEEL_UP else -1)
		return
	if event.button_index != MOUSE_BUTTON_LEFT:
		return
	if event.pressed:
		down = item
		if down == 4:
			dragging = true
			relative = event.position.distance_to(CENTER) < 19
			last = app.motion.speed/app.max_speed
			if not relative:
				read_dial(event.position,true)
	else:
		if dragging:
			app.save_now()
		elif down == item:
			match item:
				0: app.toggle_run()
				1: app.reverse()
				2: app.blow_horn()
				3: app.toggle_mute()
		cancel()
	queue_redraw()

func _get_tooltip(at: Vector2) -> String:
	match hit(at):
		0: return "空格 · 启停并保留设定速度"
		1: return "F · 停车后换向"
		2: return "B · 短笛"
		3: return "M · 开关声音"
		4: return "拖动旋钮调速，滚轮或上下键微调"
	return ""

func plate(rect: Rect2, color: Color, radius: int) -> void:
	var style := StyleBoxFlat.new()
	style.bg_color = color
	style.set_corner_radius_all(radius)
	draw_style_box(style,rect)

func text_at(at: Vector2, label: String, px: int, color: Color, width := -1.0, align := HORIZONTAL_ALIGNMENT_LEFT) -> void:
	draw_string(FONT,at,label,align,width,px,color)

func keycap(idx: int, bounds: Rect2, label: String, face: Color, ink: Color) -> void:
	var button := bounds
	plate(bounds,Color("0c2323"),9)
	if down == idx:
		button.position.y += 3
	elif hovered == idx:
		face = face.lightened(.14)
	button.size.y -= 4
	plate(button,face,8)
	draw_line(button.position+Vector2(9,1),button.position+Vector2(button.size.x-9,1),Color("ffffff44"),1,true)
	text_at(button.position+Vector2(0,26),label,17,ink,button.size.x,HORIZONTAL_ALIGNMENT_CENTER)

func dial() -> void:
	var ratio: float = app.motion.speed/app.max_speed
	var position_angle := ARC_START+ARC_SPAN*ratio
	draw_circle(CENTER,53,Color("102e30"),true,-1,true)
	draw_arc(CENTER,50,ARC_START,ARC_START+ARC_SPAN,92,Color("567775"),4,true)
	if ratio > 0:
		draw_arc(CENTER,50,ARC_START,position_angle,92,ORANGE,4,true)
	for i in 21:
		var angle := ARC_START+ARC_SPAN*i/20
		var dir := Vector2.from_angle(angle)
		draw_line(CENTER+dir*55,CENTER+dir*(63 if i%5==0 else 59),PAPER if i%5==0 else SOFT,2 if i%5==0 else 1,true)
	draw_circle(CENTER+Vector2(0,4),44,Color("061d20"),true,-1,true)
	draw_circle(CENTER,43,Color("9eaaa8"),true,-1,true)
	draw_circle(CENTER,40,Color("f2eee2") if hovered==4 or dragging else Color("d5d7ce"),true,-1,true)
	draw_arc(CENTER,39,PI,TAU,64,Color("fffff5"),2,true)
	var ray := Vector2.from_angle(position_angle)
	draw_line(CENTER-ray*20+Vector2(0,3),CENTER+ray*32+Vector2(0,3),Color("7d8888"),17,true)
	draw_line(CENTER-ray*20,CENTER+ray*32,PAPER,16,true)
	draw_circle(CENTER-ray*20,8,PAPER,true,-1,true)
	draw_circle(CENTER+ray*31,12,Color("132d31"),true,-1,true)
	draw_circle(CENTER+ray*31+Vector2(-2,-3),6,Color("3f575b"),true,-1,true)
	draw_line(CENTER-ray*17,CENTER+ray*13,Color("d65e2d"),4,true)
	text_at(Vector2(318,124),"0",13,PAPER)
	text_at(Vector2(402,124),str(app.max_speed),13,PAPER)

func _draw() -> void:
	if not app:
		return
	var run: bool = app.motion.running
	var actual: float = app.actual_speed_kmh()
	var blocked: bool = app.at_end()
	var braking: bool = run and actual < app.motion.speed
	var status := "RS-1   /   1066"
	if blocked:
		status = "已到尽头"
	elif braking:
		status = "自动减速"
	var all := Rect2(Vector2.ZERO,size)
	plate(all,Color("0d2527"),19)
	plate(Rect2(0,0,WIDTH,HEIGHT-5),Color("436569"),18)
	plate(Rect2(1,2,WIDTH-2,HEIGHT-8),Color("25484b"),17)
	for at in [Vector2(10,11),Vector2(WIDTH-10,11),Vector2(10,HEIGHT-17),Vector2(WIDTH-10,HEIGHT-17)]:
		draw_circle(at,3,Color("819d9b"),true,-1,true)
		draw_line(at-Vector2(2,0),at+Vector2(2,0),DARK,1)
	plate(Rect2(21,19,151,95),Color("102729"),10)
	text_at(Vector2(32,42),status,14,ORANGE if blocked or braking else SOFT)
	draw_circle(Vector2(154,36),4.5,GREEN if run else ORANGE,true,-1,true)
	text_at(Vector2(31,80),"%.1f" % actual,32,GREEN if run else PAPER)
	text_at(Vector2(118,78),"km/h",14,SOFT)
	text_at(Vector2(32,102),"设定   %.1f" % app.motion.speed,14,ORANGE)
	if blocked:
		keycap(0,RUN,"发车",Color("456365"),SOFT)
		keycap(1,REVERSE,"换向 F",ORANGE,DARK)
	else:
		keycap(0,RUN,"停车" if run else "发车",Color("ca5237") if run else ORANGE,PAPER if run else DARK)
		keycap(1,REVERSE,"前进" if app.motion.direction>0 else "倒车",Color("456365") if run else PAPER,SOFT if run else DARK)
	dial()
	keycap(2,HORN,"鸣笛",ORANGE if horn_timer>0 else Color("45686b"),DARK if horn_timer>0 else PAPER)
	keycap(3,MUTE,"恢复声音" if app.muted else "静音",PAPER if app.muted else Color("45686b"),DARK if app.muted else PAPER)
