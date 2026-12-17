extends CanvasLayer
## Static overlay. The runner owns input shortcuts, scene changes and sampling.
signal start_requested
signal folder_requested
signal copy_requested
signal view_requested
signal dof_requested
signal next_view_requested
signal back_requested

const PINE := Color("143c34")
const INK := Color("163b34")
const MUTED := Color("536c65")
const MINT := Color("c1d8cd")
const PAPER := Color("fcfaf2")
const SOFT := Color("e9efe7")
const GOLD := Color("ffc16e")
const LINE := Color("d7e2d8")

var _base := Control.new()
var _notice := Panel.new()
var _timer := Timer.new()
var _regular := SystemFont.new()
var _strong := SystemFont.new()
var _last_progress := ""

func _init() -> void:
	layer = 90
	for font in [_regular, _strong]:
		font.font_names = PackedStringArray([
			"Microsoft YaHei UI", "Microsoft YaHei", "PingFang SC", "Noto Sans CJK SC",
			"Source Han Sans SC", "Arial"
		])
	_strong.font_weight = 700
	add_child(_base)
	_base.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_base.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_notice)
	_notice.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_notice.visible = false
	add_child(_timer)
	_timer.one_shot = true
	_timer.timeout.connect(_notice.hide)

func _clear() -> void:
	_last_progress = ""
	_timer.stop()
	_notice.hide()
	for child in _base.get_children():
		child.hide()
		child.queue_free()

func _box(color: Color, radius: int) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = color
	style.set_corner_radius_all(radius)
	return style

func _place(control: Control, rect: Rect2, anchor := Vector2.ZERO) -> void:
	control.anchor_left = anchor.x
	control.anchor_right = anchor.x
	control.anchor_top = anchor.y
	control.anchor_bottom = anchor.y
	control.offset_left = rect.position.x
	control.offset_top = rect.position.y
	control.offset_right = rect.end.x
	control.offset_bottom = rect.end.y

func _panel(parent: Control, rect: Rect2, color: Color, radius := 0, anchor := Vector2.ZERO) -> Panel:
	var panel := Panel.new()
	parent.add_child(panel)
	_place(panel, rect, anchor)
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var style := _box(color, radius)
	if parent == _base:
		style.shadow_color = Color("0a221d42")
		style.shadow_size = 12
		style.shadow_offset = Vector2(0, 5)
	panel.add_theme_stylebox_override("panel", style)
	return panel

func _text(parent: Control, rect: Rect2, value: String, px: int, color: Color,
		bold := false, align := HORIZONTAL_ALIGNMENT_LEFT, lines := 1) -> void:
	var label := Label.new()
	parent.add_child(label)
	_place(label, rect)
	var font := _strong if bold else _regular
	label.add_theme_font_override("font", font)
	# Fit long GPU names, paths and status messages within the allocated space.
	while px > 14 and font.get_string_size(value, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x > rect.size.x * lines:
		px -= 1
	label.add_theme_font_size_override("font_size", px)
	label.add_theme_color_override("font_color", color)
	label.horizontal_alignment = align
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.clip_text = true
	label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	if lines > 1:
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		label.max_lines_visible = lines
		label.mouse_filter = Control.MOUSE_FILTER_PASS
		label.tooltip_text = value
	label.text = value

func _button(parent: Control, rect: Rect2, value: String, request: Signal,
		primary := false, disabled := false) -> void:
	var button := Button.new()
	parent.add_child(button)
	_place(button, rect)
	button.text = value
	button.disabled = disabled
	button.focus_mode = Control.FOCUS_NONE
	button.mouse_default_cursor_shape = Control.CURSOR_ARROW if disabled else Control.CURSOR_POINTING_HAND
	button.add_theme_font_override("font", _strong)
	button.add_theme_font_size_override("font_size", 17)
	var colors := [GOLD, Color("ffd597"), Color("efac56")] if primary else [SOFT, Color("d4e5d8"), MINT]
	colors.append(Color("e5e6dd"))
	var states := ["normal", "hover", "pressed", "disabled"]
	for i in states.size():
		var prop: String = states[i]
		button.add_theme_stylebox_override(prop, _box(colors[i], 8))
		var key := "font_color" if i == 0 else "font_" + prop + "_color"
		button.add_theme_color_override(key, INK if i != 3 else Color("798980"))
	button.pressed.connect(func() -> void: request.emit())

func _brand(panel: Panel, x: float, y: float) -> void:
	_panel(panel, Rect2(x, y + 4, 5, 17), GOLD, 1)
	_text(panel, Rect2(x + 14, y, 270, 25), "RAILWAY   /   PP02b", 15, GOLD, true)

func home(gpu: String, resolution: String, note: String) -> void:
	_clear()
	var h := 484 if note.is_empty() else 550
	var panel := _panel(_base, Rect2(44, -h * 0.5, 448, h), PINE, 16, Vector2(0, 0.5))
	_brand(panel, 28, 22)
	_text(panel, Rect2(280, 22, 140, 25), "F11  切换全屏", 15, MINT, false, HORIZONTAL_ALIGNMENT_RIGHT)
	_text(panel, Rect2(28, 50, 392, 58), "画面性能测试", 34, PAPER, true)
	_text(panel, Rect2(28, 108, 392, 29), "在这台电脑上对照四套画面设置", 18, MINT)
	var info := _panel(panel, Rect2(26, 155, 396, 130), PAPER, 10)
	_text(info, Rect2(18, 10, 360, 24), "当前显卡", 15, MUTED)
	_text(info, Rect2(18, 34, 360, 50), gpu, 18, INK, true, HORIZONTAL_ALIGNMENT_LEFT, 2)
	_panel(info, Rect2(18, 87, 360, 1), LINE)
	_text(info, Rect2(18, 92, 100, 30), "实际分辨率", 15, MUTED)
	_text(info, Rect2(118, 92, 260, 30), resolution, 17, INK, true, HORIZONTAL_ALIGNMENT_RIGHT)
	var looks := ["现行画面", "Forward+", "灯光材质", "关闭景深"]
	for i in looks.size():
		var x := 30 + 198 * (i % 2)
		var y := 301 if i < 2 else 333
		_text(panel, Rect2(x, y, 26, 28), "ABCD"[i], 17, GOLD, true)
		_text(panel, Rect2(x + 26, y, 160, 28), looks[i], 17, PAPER, true)
	_text(panel, Rect2(28, 372, 392, 30), "测试程序会自动重启一次，请等待成绩单。", 16, GOLD)
	if not note.is_empty():
		_text(panel, Rect2(28, 407, 392, 58), note, 16, PAPER, false, HORIZONTAL_ALIGNMENT_LEFT, 2)
	_button(panel, Rect2(26, h - 76, 212, 50), "开始测试", start_requested, true)
	_button(panel, Rect2(250, h - 76, 172, 50), "历史报告目录", folder_requested)

func progress(step: int, total: int, title: String, desc: String) -> void:
	var tag := "%d/%d %s\n%s" % [step, total, title, desc]
	if tag == _last_progress:
		return
	_clear()
	_last_progress = tag
	var bar := _panel(_base, Rect2(-425, -131, 850, 105), PINE, 14, Vector2(0.5, 1))
	_text(bar, Rect2(22, 11, 98, 38), "%02d / %02d" % [step, total], 19, GOLD, true)
	_text(bar, Rect2(127, 11, 560, 38), title, 21, PAPER, true)
	_text(bar, Rect2(685, 11, 141, 38), "Esc  结束测试", 15, MINT, false, HORIZONTAL_ALIGNMENT_RIGHT)
	_text(bar, Rect2(22, 50, 804, 28), desc, 16, MINT)
	_panel(bar, Rect2(22, 86, 806, 5), Color("41665a"), 2)
	var fraction := clampf(float(step) / maxi(1, total), 0.0, 1.0)
	if fraction > 0:
		_panel(bar, Rect2(22, 86, 806 * fraction, 5), GOLD, 2)

func results(gpu: String, resolution: String, rows: Array, note: String, can_view: bool) -> void:
	_clear()
	var panel := _panel(_base, Rect2(-492, -294, 984, 588), PAPER, 16, Vector2(0.5, 0.5))
	_panel(panel, Rect2(0, 0, 984, 126), PINE, 16)
	_panel(panel, Rect2(0, 90, 984, 36), PINE)
	_brand(panel, 30, 14)
	_text(panel, Rect2(30, 41, 550, 43), "性能测试成绩单", 30, PAPER, true)
	_text(panel, Rect2(30, 86, 706, 29), gpu, 16, MINT)
	_text(panel, Rect2(745, 86, 209, 29), resolution, 16, MINT, true, HORIZONTAL_ALIGNMENT_RIGHT)
	_text(panel, Rect2(42, 134, 250, 40), "画面设置", 15, MUTED, true)
	var headings := ["平均 FPS", "P95  毫秒", "P99  毫秒", "显存  MiB"]
	for j in headings.size():
		_text(panel, Rect2(347 + j * 154, 134, 147, 40), headings[j], 15, MUTED, true, HORIZONTAL_ALIGNMENT_RIGHT)
	for i in mini(rows.size(), 4):
		var row: Dictionary = rows[i]
		var y := 179 + i * 58
		if i % 2 == 0:
			_panel(panel, Rect2(22, y, 940, 56), SOFT, 7)
		var chip := _panel(panel, Rect2(41, y + 12, 32, 32), PINE, 6)
		_text(chip, Rect2(0, 0, 32, 32), str(row.key), 17, GOLD, true, HORIZONTAL_ALIGNMENT_CENTER)
		_text(panel, Rect2(89, y, 254, 56), str(row.title), 18, INK, true)
		var values := ["%.1f" % row.fps, "%.2f" % row.p95_ms, "%.2f" % row.p99_ms,
			"%.0f" % row.mib if row.mib > 0.0 else "不可用"]
		for j in values.size():
			_text(panel, Rect2(347 + j * 154, y, 147, 56), values[j], 21 if j == 0 else 18,
				INK if j < 3 or row.mib > 0.0 else MUTED, j == 0, HORIZONTAL_ALIGNMENT_RIGHT)
	_panel(panel, Rect2(30, 414, 924, 1), LINE)
	_text(panel, Rect2(30, 421, 924, 28), "平均 FPS 越高越好。P95 和 P99 帧耗时越低，慢帧越短。显存为估算值。", 15, MUTED)
	_text(panel, Rect2(30, 453, 924, 48), note, 16, INK, true, HORIZONTAL_ALIGNMENT_LEFT, 2)
	_button(panel, Rect2(30, 511, 195, 50), "打开报告目录", folder_requested)
	_button(panel, Rect2(237, 511, 162, 50), "复制摘要", copy_requested)
	_button(panel, Rect2(740, 511, 214, 50), "看车" if can_view else "无法看车", view_requested, true, not can_view)

func preview(view_name: String, dof: bool) -> void:
	_clear()
	var bar := _panel(_base, Rect2(-391, -104, 782, 78), PINE, 13, Vector2(0.5, 1))
	_text(bar, Rect2(23, 8, 210, 25), "RAILWAY   /   取景", 14, GOLD, true)
	_text(bar, Rect2(23, 33, 223, 34), view_name, 19, PAPER, true)
	_button(bar, Rect2(258, 15, 156, 48), "景深  ·  开" if dof else "景深  ·  关", dof_requested)
	_button(bar, Rect2(426, 15, 146, 48), "下一机位", next_view_requested)
	_button(bar, Rect2(584, 15, 182, 48), "返回成绩单", back_requested, true)

func toast(message: String) -> void:
	_timer.stop()
	_notice.hide()
	if message.is_empty():
		return
	for child in _notice.get_children():
		child.queue_free()
	_place(_notice, Rect2(-330, 12, 660, 50), Vector2(0.5, 0))
	_notice.add_theme_stylebox_override("panel", _box(PINE, 10))
	_text(_notice, Rect2(14, 0, 632, 50), message, 16, PAPER, true, HORIZONTAL_ALIGNMENT_CENTER, 2)
	_notice.show()
	_timer.start(3.0)
