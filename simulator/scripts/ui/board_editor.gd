extends Control
## A temporary orthographic view of the actual table. Only the empty sockets
## are drawn here. Every add, lift and history step uses the normal session.
const Boards := preload("res://scripts/construction/baseboards.gd")
const Style := preload("res://scripts/ui/dcc_style.gd")
const Ground := preload("res://scripts/ui/ground_style.gd")
const HEADER := 76.0
const FOOTER := 90.0
const NO_CELL := Vector2i(100,100)
var app: Node
var buttons := {}
var grid := {}
var sockets := {}
var selected := NO_CELL
var hover := NO_CELL
var _pressed := NO_CELL
var _origin := Vector2.ZERO
var _unit := 1.0
var _problem := ""
var _error := ""

func setup(controller: Node) -> void:
	app = controller
	hide()
	mouse_force_pass_scroll_events = false
	for id in Ground.LABELS:
		_key("ground_"+id,Ground.LABELS[id],app.set_ground.bind(id))
	_key("undo","撤销",_undo.bind(false))
	_key("redo","重做",_undo.bind(true))
	_key("remove","拆下桌板",_remove)
	_key("done","完成",app.close_boards)
	mouse_exited.connect(_outside)

func _key(id: String, text: String, action: Callable) -> void:
	var b := Button.new()
	b.name = id
	b.focus_mode = FOCUS_NONE
	b.text = text
	b.mouse_force_pass_scroll_events = false
	b.add_theme_font_override("font",Style.FONT)
	b.add_theme_font_size_override("font_size",16)
	b.pressed.connect(action)
	buttons[id] = b
	add_child(b)

func _button(id: String, x: float, y: float, width: float, enabled: bool, tone := "soft") -> void:
	var b: Button = buttons[id]
	b.position = Vector2(x,y)
	b.size = Vector2(width,42)
	b.disabled = not enabled
	b.mouse_default_cursor_shape = CURSOR_POINTING_HAND if enabled else CURSOR_ARROW
	Style.button(b,tone)

func open() -> void:
	selected = NO_CELL
	_error = ""
	show()
	rebuild()

func rebuild() -> void:
	_outside()
	grid = app.session.path.boards
	sockets.clear()
	if grid.size()<Boards.MAX_COUNT:
		for cell: Vector2i in grid:
			for offset: Vector2i in Boards.NEIGHBORS:
				var adjacent := cell+offset
				if not grid.has(adjacent):
					sockets[adjacent] = true
	frame()
	_select(selected)

# Keep the real table and the UI on exactly the same world-to-screen mapping.
func frame() -> void:
	scale = app.ui.scale
	size = app.ui.size
	var area := Boards.bounds(grid)
	var middle := Vector2(size.x,size.y+HEADER-FOOTER)*0.5
	var margin := Vector2(58,HEADER+FOOTER+48)
	var span := area.size+Boards.SIZE*2
	_unit = minf((size.x-margin.x)/span.x,(size.y-margin.y)/span.y)
	_origin = middle-area.get_center()*_unit
	var centre := (size*0.5-_origin)/_unit
	var camera: Camera3D = app.camera
	camera.size = size.y/_unit
	camera.rotation = Vector3(-PI/2,0,0)
	camera.position = Vector3(centre.x,350,centre.y)
	camera.h_offset = 0
	camera.v_offset = 0
	camera.far = 850
	var x := size.x-498
	for id in Ground.LABELS:
		var b: Button = buttons["ground_"+id]
		b.position = Vector2(x,17)
		b.size = Vector2(90,42)
		b.mouse_default_cursor_shape = CURSOR_POINTING_HAND
		Ground.style_button(b,id,app.session.ground==id)
		x += 96
	_button("undo",size.x-190,17,76,_can_undo(false))
	_button("redo",size.x-104,17,76,_can_undo(true))
	_button("done",size.x-152,size.y-66,124,true,"gold")
	_button("remove",size.x-296,size.y-66,132,not _problem)
	queue_redraw()

func _rect(cell: Vector2i) -> Rect2:
	var r := Boards.rect(cell)
	return Rect2(_origin+r.position*_unit,r.size*_unit)

func _hit(at: Vector2) -> Vector2i:
	var cell := Vector2i(((at-_origin)/_unit/Boards.SIZE+Vector2(0.5,0.5)).floor())
	return cell if grid.has(cell) or sockets.has(cell) else NO_CELL

func _outside() -> void:
	_pressed = NO_CELL
	_highlight(NO_CELL)

func _highlight(cell: Vector2i) -> void:
	mouse_default_cursor_shape = CURSOR_POINTING_HAND if cell!=NO_CELL else CURSOR_ARROW
	if hover!=cell:
		hover = cell
		queue_redraw()

func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		_highlight(_hit(event.position))
	elif event is InputEventMouseButton:
		if event.button_index==MOUSE_BUTTON_RIGHT and event.pressed:
			_select(NO_CELL)
		elif event.button_index==MOUSE_BUTTON_LEFT:
			var cell := _hit(event.position)
			if event.pressed:
				_pressed = cell
			elif cell==_pressed:
				_pressed = NO_CELL
				if sockets.has(cell):
					_change(cell,true)
				else:
					_select(cell if cell!=selected else NO_CELL)
	accept_event()

func keyboard(event: InputEventKey) -> void:
	if not event.pressed or event.echo:
		return
	if event.ctrl_pressed or event.meta_pressed:
		if event.keycode in [KEY_Z,KEY_Y]:
			_undo(event.shift_pressed or event.keycode==KEY_Y)
		return
	match event.keycode:
		KEY_ESCAPE: app.close_boards()
		KEY_DELETE: _remove()
		KEY_SPACE:
			if app.on_rails():
				app.toggle_run()

func _select(cell: Vector2i) -> void:
	selected = cell if grid.has(cell) else NO_CELL
	_error = ""
	_problem = ""
	if selected!=NO_CELL:
		_problem = app.session.preview({"action":"remove_board","cell":selected}).error
	buttons.remove.visible = selected!=NO_CELL
	_button("remove",size.x-296,size.y-66,132,not _problem)
	queue_redraw()

func _remove() -> void:
	if selected!=NO_CELL and not _problem:
		_change(selected,false)

func _change(cell: Vector2i, adding: bool) -> void:
	app.sync_train()
	var plan: Dictionary = app.session.preview({"action":"add_board" if adding else "remove_board","cell":cell})
	_error = plan.error if plan.error else app.session.commit(plan)
	_finish()

# Do not undo the last piece of track just because the player reached the
# beginning of a sequence of board edits. Full history stays in Build.
func _can_undo(redo: bool) -> bool:
	var history: Array = app.session.future if redo else app.session.past
	return not history.is_empty() and history.back().get("boards",[])!=app.session.layout.get("boards",[])

func _undo(redo: bool) -> void:
	if not _can_undo(redo):
		return
	app.sync_train()
	_error = app.session.history(redo)
	_finish()

func _finish() -> void:
	if _error:
		queue_redraw()
		return
	selected = NO_CELL
	app.after_edit("桌板已更新")
	rebuild()

func _text(x: float, y: float, message: String, px: int, color: Color) -> void:
	draw_string(Style.FONT,Vector2(x,y),message,HORIZONTAL_ALIGNMENT_LEFT,-1,px,color)

func _outline(rect: Rect2, color: Color) -> void:
	var points := [rect.position,Vector2(rect.end.x,rect.position.y),rect.end,Vector2(rect.position.x,rect.end.y)]
	for i in 4:
		draw_dashed_line(points[i],points[(i+1)%4],color,1.2,6,true,true)

func _socket(cell: Vector2i) -> void:
	var rect := _rect(cell).grow(-3)
	var at := rect.get_center()
	var active := cell==hover
	var fill := Color("fcc16b36") if active else Color("ffffff08")
	draw_rect(rect,fill)
	_outline(rect,Style.GOLD if active else Color("a8b3b98c"))
	var radius := minf(18,rect.size.y*0.4)
	draw_circle(at,radius,Style.GOLD if active else Color("394044"),true,-1,true)
	if not active:
		draw_circle(at,radius,Color("858d8c"),false,1.0,true)
	for axis in [Vector2.RIGHT,Vector2.DOWN]:
		draw_line(at-axis*radius*0.48,at+axis*radius*0.48,Style.ON_GOLD if active else Style.GOLD,2.2,true)

func _dimensions(span: Vector2) -> String:
	if app.n_units:
		var units: RefCounted = app.route.units
		return "%.1f × %.1f mm" % [units.prototype_m_to_mm(span.x),units.prototype_m_to_mm(span.y)]
	return "%.0f × %.0f m" % [span.x,span.y]

func _draw() -> void:
	if grid.is_empty():
		return
	for cell: Vector2i in sockets:
		_socket(cell)
	for cell: Vector2i in grid:
		var rect := _rect(cell).grow(-1.5)
		if cell==selected:
			draw_rect(rect,Color("212528"),false,4)
			draw_rect(rect,Style.GOLD,false,2)
		elif cell==hover:
			draw_rect(rect,Color("fffefa"),false,2)
	draw_rect(Rect2(0,0,size.x,HEADER),Style.DOCK)
	draw_line(Vector2(0,HEADER),Vector2(size.x,HEADER),Style.LINE)
	_text(27,47,"桌板",23,Style.TEXT)
	_text(112,46,"%d / %d 块" % [grid.size(),Boards.MAX_COUNT],18,Style.AMBER)
	var span := Boards.bounds(grid).size
	var value := _dimensions(span)
	if app._awaiting_disk:
		_text(234,45,"写入中，请勿关闭网页",16,Style.AMBER)
	else:
		_text(234,45,"外廓    "+value,16,Style.DIM)
	_text(size.x-549,45,"地表",16,Style.DIM)
	var y := size.y-FOOTER
	draw_rect(Rect2(0,y,size.x,FOOTER),Style.DOCK)
	draw_line(Vector2(0,y),Vector2(size.x,y),Style.LINE)
	var title := "点击 ＋ 接上桌板" if not sockets.is_empty() else "已达到桌板上限"
	var spec := _dimensions(Boards.SIZE)
	var detail := "每块 "+spec+"    ·    点选已有桌板可拆下。相邻桌板可以跨缝铺轨。"
	if selected!=NO_CELL:
		title = "初始桌板" if selected==Vector2i.ZERO else "已选桌板"
		detail = app.explain(_problem) if _problem else "这块桌板空闲，拆下后可以撤销。"
	if _error:
		detail = app.explain(_error)
	if app.save_warning:
		detail = app.save_warning
	_text(28,y+37,title,18,Style.TEXT)
	var danger: bool = _error!="" or app.save_warning!="" or _problem not in ["","board_origin"]
	_text(28,y+65,detail,15,Style.ERROR if danger else Style.DIM)
