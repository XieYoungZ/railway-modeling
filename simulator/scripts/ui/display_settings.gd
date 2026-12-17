extends CanvasLayer
## H6. One modal for the home screen and the workshop. Only colours preview
## immediately. Never save a display change until the player has seen it.
signal theme_changed
signal save_requested(data: Dictionary)
signal cancelled

const Style := preload("res://scripts/ui/dcc_style.gd")
const KEEP_MS := 15000
const WIDTH := 592.0
const X := 202.0
const ROW := 360.0
var prefs: RefCounted
var before: Dictionary
var draft: Dictionary
var choices: Array[Vector2i]
var web := false
var saving := false
var confirming := false
var rendering_applied := false
var deadline := 0
var shade := ColorRect.new()
var form := Panel.new()
var prompt := Panel.new()
var buttons := {}
var labels := {}
var rules: Array[ColorRect] = []
var glyph := TextureRect.new()
var issue := ""

func setup(service: RefCounted, data: Dictionary) -> void:
	layer = 30
	prefs = service
	web = prefs.is_web()
	before = prefs.capture(get_window(),data)
	draft = before.duplicate()
	choices = prefs.resolutions(get_window())
	if not choices.has(before.resolution):
		choices.append(before.resolution)
		choices.sort()
	shade.color = Color("0b101568")
	shade.mouse_force_pass_scroll_events = false
	add_child(shade)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.add_child(form)
	shade.add_child(prompt)
	_form()
	_prompt()
	get_viewport().size_changed.connect(_fit)
	_fit()
	_sync()
	set_process(false)

func _fit() -> void:
	var bounds := get_viewport().get_visible_rect().size
	for box in [form,prompt]:
		var factor := minf(bounds.x/(box.size.x+24),bounds.y/(box.size.y+24))
		box.scale = Vector2.ONE*minf(factor,maxf(1.0,minf(bounds.x/1280,bounds.y/768)))
		box.position = ((bounds-box.size*box.scale)*0.5).round()

func _label(parent: Control, id: String, title: String, x: float, y: float,
		w: float, px := 16, right := false) -> void:
	var l := Label.new()
	l.name = id
	l.add_theme_font_override("font",Style.FONT)
	l.add_theme_font_size_override("font_size",px)
	l.text = title
	l.clip_text = true
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	if right:
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	l.position = Vector2(x,y)
	l.size = Vector2(w,36)
	parent.add_child(l)
	labels[id] = l

func _key(parent: Control, id: String, title: String, x: float, y: float, w: float, action: Callable) -> void:
	var b := Button.new()
	b.name = id
	b.text = title
	b.add_theme_font_override("font",Style.FONT)
	b.add_theme_font_size_override("font_size",16)
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	b.mouse_force_pass_scroll_events = false
	b.focus_mode = Control.FOCUS_ALL
	b.position = Vector2(x,y)
	b.size = Vector2(w,40)
	b.pressed.connect(action)
	parent.add_child(b)
	buttons[id] = b

func _row(id: String, title: String, y: float, names: Array, values: Array) -> void:
	_label(form,id,title,30,y+2,170)
	var w := (ROW+6)/names.size()-6
	for i in names.size():
		var key := id+"_"+str(i)
		_key(form,key,names[i],X+i*(w+6),y,w,_choose.bind(id,values[i]))
		buttons[key].set_meta("field",id)
		buttons[key].set_meta("value",values[i])

func _rule(y: float) -> void:
	var line := ColorRect.new()
	line.position = Vector2(30,y)
	line.size = Vector2(WIDTH-60,1)
	form.add_child(line)
	rules.append(line)

func _form() -> void:
	form.size = Vector2(WIDTH,388 if web else 496)
	glyph.texture = Style.icon(Style.SYMBOLS.settings)
	glyph.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	glyph.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	glyph.position = Vector2(30,27)
	glyph.size = Vector2(25,25)
	form.add_child(glyph)
	_label(form,"title","设置",68,21,150,24)
	_label(form,"scope","当前浏览器  ·  所有沙盘" if web else "本机  ·  所有沙盘",224,22,338,14,true)
	_rule(76)
	_row("light","界面配色",96,["深色","浅色"],[false,true])
	_row("quality","画质",150,["省电","均衡","精细"],[0,1,2])
	if web:
		_row("scale","3D 渲染比例",204,["70%","85%","100%"],[70,85,100])
	else:
		_row("vsync","垂直同步",204,["关闭","开启"],[false,true])
		_row("fullscreen","显示模式",258,["窗口","全屏"],[false,true])
		_label(form,"resolution","窗口分辨率",30,314,170)
		_key(form,"prev","−",X,312,48,_step.bind(-1))
		_key(form,"next","+",X+ROW-48,312,48,_step.bind(1))
		_label(form,"size","",X+52,314,ROW-104,17)
		labels["size"].horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_label(form,"note","",30,form.size.y-136,WIDTH-60,14)
	_rule(form.size.y-90)
	_key(form,"reset","恢复默认",30,form.size.y-65,118,_reset)
	_key(form,"cancel","取消",312,form.size.y-65,116,cancel)
	_key(form,"apply","应用",440,form.size.y-65,122,_apply)

func _prompt() -> void:
	prompt.size = Vector2(448,196)
	_label(prompt,"question","保留新的显示设置？",28,24,396,22)
	_label(prompt,"countdown","",28,64,396,16)
	_key(prompt,"restore","还原",158,128,122,cancel)
	_key(prompt,"keep","保留更改",292,128,128,_keep)
	prompt.hide()

func _choose(field: String, value: Variant) -> void:
	draft[field] = value
	issue = ""
	_sync()

func _step(direction: int) -> void:
	var i := choices.find(draft.resolution)+direction
	if i>=0 and i<choices.size():
		_choose("resolution",choices[i])

func _reset() -> void:
	draft = prefs.defaults()
	if not web and not choices.has(draft.resolution):
		draft.resolution = choices[0]
	issue = ""
	_sync()

func _theme(value: bool) -> void:
	if Style.light != value:
		Style.light = value
		theme_changed.emit()

func _sync() -> void:
	_theme(draft.light)
	for box in [form,prompt]:
		box.add_theme_stylebox_override("panel",Style.surface(Style.CASE,10,Style.LINE,12))
	glyph.modulate = Style.AMBER
	for line in rules:
		line.color = Style.LINE
	for id in labels:
		var color := Style.DIM if id in ["scope","note","countdown"] else Style.TEXT
		if id=="note" and issue:
			color = Style.ERROR
		labels[id].add_theme_color_override("font_color",color)
	if not web:
		var i := choices.find(draft.resolution)
		buttons.prev.disabled = draft.fullscreen or i<=0
		buttons.next.disabled = draft.fullscreen or i>=choices.size()-1
		labels["size"].text = "跟随桌面" if draft.fullscreen else "%d × %d" % [draft.resolution.x,draft.resolution.y]
		if draft.fullscreen:
			for id in ["size","resolution"]:
				labels[id].add_theme_color_override("font_color",Style.DIM)
	for id in buttons:
		var b: Button = buttons[id]
		var tone := "gold" if id in ["keep","apply"] else "soft"
		if b.has_meta("field") and draft[b.get_meta("field")] == b.get_meta("value"):
			tone = "ink"
		Style.button(b,tone)
		var focus := Style.surface(Color.TRANSPARENT,4,Style.AMBER)
		focus.set_border_width_all(2)
		focus.set_expand_margin_all(2)
		b.add_theme_stylebox_override("focus",focus)
		buttons[id].mouse_default_cursor_shape = Control.CURSOR_ARROW if b.disabled else Control.CURSOR_POINTING_HAND
	if issue:
		labels.note.text = issue
	elif prefs.needs_confirmation(before,draft):
		labels.note.text = "应用后有 15 秒确认显示设置，超时将自动还原。"
	elif web:
		labels.note.text = "渲染比例只影响沙盘画面，界面文字保持原有清晰度。"
	else:
		labels.note.text = ["省电会降低阴影精度，关闭抗锯齿。","均衡沿用原有的阴影和抗锯齿设置。","精细会提高渲染分辨率，适合近看模型。"][draft.quality]

func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE:
		get_viewport().set_input_as_handled()
		if not event.echo:
			cancel()

func _apply() -> void:
	if saving or confirming:
		return
	# A colour-only change should never touch the 3D renderer or window.
	rendering_applied = draft.quality!=before.quality or draft.scale!=before.scale or draft.vsync!=before.vsync
	if rendering_applied:
		prefs.apply_rendering(get_window(),draft)
	if not prefs.needs_confirmation(before,draft):
		_keep()
		return
	confirming = true
	form.hide()
	prompt.show()
	prefs.apply_display(get_window(),draft)
	deadline = Time.get_ticks_msec()+KEEP_MS
	_process(0)
	set_process(true)

func _process(_dt: float) -> void:
	var left := deadline-Time.get_ticks_msec()
	if left<=0:
		cancel()
	else:
		labels.countdown.text = "%d 秒后自动还原到原来的显示设置。" % ceili(left/1000.0)

func _keep() -> void:
	if saving:
		return
	if confirming and Time.get_ticks_msec()>=deadline:
		cancel()
		return
	set_process(false)
	saving = true
	var action: Button = buttons.keep if confirming else buttons.apply
	action.text = "保存中…"
	shade.process_mode = Node.PROCESS_MODE_DISABLED
	# The window manager can constrain an oversized request to the current screen.
	save_requested.emit(prefs.capture(get_window(),draft))

func _restore() -> void:
	set_process(false)
	if confirming:
		prefs.restore_display(get_window())
		confirming = false
	if rendering_applied:
		prefs.apply_rendering(get_window(),before)
		rendering_applied = false
	_theme(before.light)

func save_failed() -> void:
	saving = false
	_restore()
	draft = before.duplicate()
	shade.process_mode = Node.PROCESS_MODE_INHERIT
	buttons.keep.text = "保留更改"
	buttons.apply.text = "应用"
	prompt.hide()
	form.show()
	issue = "未能保存，已还原。请检查设备空间或浏览器存储权限。"
	_sync()

func cancel() -> void:
	if saving:
		return
	_restore()
	cancelled.emit()
