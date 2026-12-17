extends Control
## Readouts use the centreline reference, not the chassis midpoint on its chord.
const FONT := preload("res://assets/Label.otf")
const MARK := preload("res://assets/rail.svg")
const INK := Color("173e36")
const MUTED := Color("526860")
const OCHRE := Color("b45020")
const WHITE := Color("fffef7")
var app: Node
var toolbar := HBoxContainer.new()
var play: Button
var speed: Button
var direction: Button
var back: Button
var radius_px: float
var projection: float
var factor: float
var compact: bool
var portrait: bool

func setup(controller: Node) -> void:
	app = controller
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(toolbar)
	toolbar.add_theme_constant_override("separation", 7)
	play = button(toolbar, "开始", app.toggle_running, true)
	speed = button(toolbar, "", app.cycle_speed)
	speed.tooltip_text = "点击切换速度"
	direction = button(toolbar, "", app.reverse_direction)
	button(toolbar, "复位", app.reset_motion)
	back = button(self, "机械展示", app.exhibit)

func button(parent: Node, caption: String, action: Callable, primary := false) -> Button:
	var btn := Button.new()
	btn.text = caption
	btn.focus_mode = Control.FOCUS_NONE
	btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	btn.add_theme_font_override("font", FONT)
	btn.add_theme_font_size_override("font_size", 16)
	for state in ["normal", "hover", "pressed"]:
		var bg := StyleBoxFlat.new()
		bg.bg_color = INK if primary else WHITE
		if state != "normal":
			bg.bg_color = Color("306454") if primary else Color("d6e4d9")
		bg.set_corner_radius_all(9)
		bg.shadow_color = Color("14332322")
		bg.shadow_offset = Vector2(0, 2)
		bg.shadow_size = 3
		btn.add_theme_stylebox_override(state, bg)
		var key: String = "font_color" if state == "normal" else "font_" + state + "_color"
		btn.add_theme_color_override(key, WHITE if primary else INK)
	btn.pressed.connect(action)
	parent.add_child(btn)
	return btn

func sync() -> void:
	play.text = "暂停" if app.motion.running else "开始"
	speed.text = str(app.motion.speed).trim_suffix(".0") + " km/h"
	direction.text = "前进" if app.motion.direction > 0 else "倒车"
	queue_redraw()

func layout(viewport: Vector2, diameter: float, z_projection: float) -> void:
	projection = z_projection
	size = viewport
	radius_px = diameter * 0.5
	factor = minf(1.25, minf(viewport.x / 420.0, viewport.y / 615.0))
	portrait = viewport.y > 1.28 * viewport.x
	compact = viewport.x < 1.3 * viewport.y or viewport.x < 820
	toolbar.scale = Vector2.ONE * factor
	for btn in toolbar.get_children():
		btn.custom_minimum_size = Vector2(108.0 if btn == speed else 77.0, 42.0)
	toolbar.reset_size()
	toolbar.position = Vector2((size.x - toolbar.size.x * factor) * 0.5, size.y - 58 * factor)
	back.scale = Vector2.ONE * factor
	back.size = Vector2(98, 38)
	back.position = Vector2(size.x - 120 * factor, 19 * factor)
	queue_redraw()

func caption(pos: Vector2, value: String, px: float, color: Color, center := false, bold := false) -> void:
	var face := ThemeDB.fallback_font if bold else FONT
	var font_px := maxi(9, roundi(px))
	if center:
		pos.x -= face.get_string_size(value, HORIZONTAL_ALIGNMENT_LEFT, -1, font_px).x / 2
	draw_string(face, pos.round(), value, HORIZONTAL_ALIGNMENT_LEFT, -1, font_px, color)

func _draw() -> void:
	if not app or radius_px <= 0:
		return
	var c := size * 0.5
	var r := radius_px
	var f := factor
	var unit := minf(f, r / 265.0)
	var model_speed: float = app.units.speed_mm_s(app.motion.speed)
	var seconds: float = app.units.travel_seconds(app.circle.length_mm, app.motion.speed)
	var point: Vector3 = app.anchor.position * app.units.MM_PER_M
	draw_texture_rect(MARK, Rect2(Vector2(22, 20)*f, Vector2.ONE*36*f), false)
	caption(Vector2(69, 35)*f, "RAILWAY   /   FL01", 14*f, INK, false, true)
	caption(Vector2(69, 54)*f, "比例测试   ·   1:%d" % app.units.denominator, 13*f, MUTED)
	# Fixed graduation marks outside the track. Camera elevation gives a 4:5 ellipse.
	for i in 100:
		var angle := i * TAU / 100
		var ray := Vector2(sin(angle), projection * cos(angle))
		var a := c + ray * r * 1.064
		var b := c + ray * r * (1.10 if i % 5 == 0 else 1.08)
		draw_line(a, b, MUTED if i % 5 == 0 else Color("93a59c"), 1.1 * unit, true)
	var datum := c + Vector2.DOWN * r * projection * 1.066
	draw_circle(datum, 4 * unit, OCHRE, true, -1, true)
	caption(c + Vector2(0, -83)*unit, "%s    /    R%d    /    %.0f mm" % [app.spec.name, app.circle.radius_mm, app.units.N_GAUGE_MM], 15*unit, MUTED, true, true)
	caption(c + Vector2(0, -22)*unit, "%.2f mm/s" % (model_speed if app.motion.running else 0.0), 42*unit, INK, true, true)
	caption(c + Vector2(0, 10)*unit, "预计圈时   %.2f s" % seconds, 16*unit, OCHRE, true)
	draw_line(c + Vector2(-118,34)*unit, c + Vector2(118,34)*unit, Color("bcc9bd"))
	caption(c + Vector2(0, 63)*unit, "X  %+.1f     Z  %+.1f   mm" % [point.x, point.z], 16*unit, INK, true)
	caption(c + Vector2(0, 91)*unit, "里程  %+.1f mm" % app.distance_mm, 14*unit, MUTED, true)
	if portrait:
		caption(Vector2(c.x, size.y-98*f), "车钩间距  %.2f mm    /    轨道周长  %.2f mm" % [
				app.units.prototype_m_to_mm(app.spec.coupler_span_m), app.circle.length_mm], 13*f, MUTED, true)
	elif not compact:
		caption(Vector2(25*f, size.y-42*f), "车钩间距   %.2f mm" % app.units.prototype_m_to_mm(app.spec.coupler_span_m), 14*f, MUTED)
		caption(Vector2(25*f, size.y-20*f), "轨道周长   %.2f mm" % app.circle.length_mm, 14*f, MUTED)
