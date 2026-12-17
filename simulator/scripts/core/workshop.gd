extends "res://scripts/core/starter.gd"
## Sectional track workshop. Share the starter train, power pack, audio and camera.
const Session := preload("res://scripts/construction/session.gd")
const Boards := preload("res://scripts/construction/baseboards.gd")
const BoardEditor := preload("res://scripts/ui/board_editor.gd")
const Layout := preload("res://scripts/construction/layout.gd")
const Slot := preload("res://scripts/core/workshop_save.gd")
const WorkshopHUD := preload("res://scripts/ui/workshop_hud.gd")
const Scenery := preload("res://scripts/railway/scenery.gd")
const Builder := preload("res://scripts/construction/build_tool.gd")
const Placement := preload("res://scripts/construction/vehicle_placement.gd")
var board_editor := BoardEditor.new()
var _grid := {}
var _area := Boards.rect(Vector2i.ZERO)
var _fit_all := false
var _sun: DirectionalLight3D
var placement := Placement.new()
var builder := Builder.new()
var part_code: String:
	get: return builder.code if builder.placing() else ""
var legacy_workshop := "user://workshop.json"
var session := Session.new()
var ui := WorkshopHUD.new()
var legacy_path := "user://starter.cfg"
var editor := true
var tool := "build"
var intent := {}
var preview := {}
var problem := ""
var prop_nodes := {}
var _pan_start := Vector2.INF
var nodes := {}
# A standalone workshop keeps the pre-PP06 entry point for older scenes.
# The normal application opens a freshly validated named board.
signal settings_requested
signal home_requested
signal kit_requested
var library: RefCounted
var board_name := ""
var board_status := ""
var read_only := false
var web_storage: JavaScriptObject
var _awaiting_disk := false

func _init() -> void:
	hud = ui
	sound.playback_enabled = DisplayServer.get_name() != "headless"
	save_path = "user://network.json"

func restore() -> void:
	if OS.has_feature("web"):
		web_storage = JavaScriptBridge.get_interface("railwayStorage")
	camera.environment.background_color = Color("1b2023")
	_sun = find_children("*","DirectionalLight3D",false,false)[0]
	add_child(board_editor)
	board_editor.setup(self)
	builder.setup(self)
	placement.setup(self)
	for i in route.parts.size():
		var node := track.pieces[i]
		node.set_meta("code",route.parts[i].code)
		nodes["p%02d" % i] = node
	stage = Stage.DRIVE
	var status := board_status if library else Slot.load_into(save_path,legacy_workshop,legacy_path,session)
	var message := ""
	match status:
		"missing":
			session.new_game(true,true)
			dirty = true
		"v1","v2":
			dirty = true
			message = "已复制原有进度，原档保留"
		"","backup","backup_bad":
			saved = true
			message = "已恢复沙盘"
			if status:
				read_only = true
				save_warning = "已读取备份，本次只读" if status == "backup" else "备份异常，本次只读"
		_:
			read_only = true
			save_warning = "存档版本较新，本次只读" if status == "newer" else "存档异常，本次只读"
			session = Session.new()
			session.new_game()
	track.set_ground(session.ground)
	var v := session.view
	var t := session.train
	muted = v.muted
	n_units = v.n_units
	following = v.following
	_fit_all = v.get("fit_all",false)
	tilt = v.tilt
	yaw = v.yaw
	zoom = v.zoom
	focus = Vector3(v.focus[0],v.focus[1],v.focus[2])
	motion.meters = t.meters
	motion.speed = t.speed
	motion.direction = int(t.direction)
	motion.running = t.running
	motion.roll()
	apply_layout()
	if not on_rails() and placed:
		tool = "cars"
	editor = not following and not on_rails()
	refresh()
	if message:
		ui.message(message)

func on_rails() -> bool:
	return session.on_rails()

# Each asset has one prototype in the scene. Discard obsolete copies, but
# keep the cached mesh hidden for subsequent placements and undo.
func apply_layout() -> void:
	if _grid != session.path.boards:
		var initial := _grid.is_empty()
		_grid = session.path.boards
		_area = Boards.bounds(_grid)
		track.set_boards(_grid)
		if not initial and not following:
			overview()
		elif _grid.size()==1:
			zoom = maxf(zoom,0.76)
	var parts: Dictionary = session.path.by_id
	for id in nodes.keys():
		var old: Node3D = nodes[id]
		var code: String = old.get_meta("code")
		if not parts.has(id) or parts[id].code != code:
			old.visible = false
			if track.cache[code] != old:
				old.queue_free()
			nodes.erase(id)
	track.pieces.clear()
	for id in parts:
		var part: Dictionary = parts[id]
		if not nodes.has(id):
			var piece: Node3D
			if track.cache.has(part.code):
				piece = track.cache[part.code].duplicate()
			else:
				piece = track.segment(part)
				track.cache[part.code] = piece
			piece.set_meta("code",part.code)
			track.add_child(piece)
			nodes[id] = piece
		var node: Node3D = nodes[id]
		node.transform = part.pose
		node.visible = true
		track.pieces.append(node)
	placed = track.pieces.size()
	route = session.path.route
	solver.route = route
	motion.model.visible = on_rails()
	fault = check_layout()
	if on_rails():
		solver.place(session.position_m())
	else:
		motion.running = false
		following = false
		sound.update_sound(0,false,muted,0,0,0)
	for id in prop_nodes.keys():
		var node: Node3D = prop_nodes[id]
		if not session.layout.props.has(id) or node.get_meta("code") != session.layout.props[id].code:
			node.hide()
			node.queue_free()
			prop_nodes.erase(id)
	for id in session.layout.props:
		var item: Dictionary = session.layout.props[id]
		if not prop_nodes.has(id):
			var node := Scenery.create(item.code)
			node.set_meta("code",item.code)
			add_child(node)
			prop_nodes[id] = node
		var frame := Layout.pose(item)
		frame.origin.y = Track.TABLE
		prop_nodes[id].transform = frame
		prop_nodes[id].show()

# The network already validated its joints. Verify each displayed instance
# against the canonical pose, independent of route direction and array order.
func check_layout() -> int:
	for id in session.path.by_id:
		if not nodes.has(id) or not nodes[id].visible or not nodes[id].transform.is_equal_approx(session.path.by_id[id].pose):
			return 0
	return -1

func sync_train() -> void:
	if not on_rails():
		return
	var t := session.train
	# The session owns the track anchor and odometer. Only copy controls.
	t.direction = motion.direction
	t.running = motion.running
	t.speed = motion.speed

func save_now() -> bool:
	sync_train()
	if restoring or read_only or fault >= 0:
		dirty = false
		return false
	session.view = {"focus":[focus.x,focus.y,focus.z],"zoom":zoom,"tilt":tilt,
		"yaw":yaw,"muted":muted,"n_units":n_units,"following":following}
	# The board editor's top-down view is temporary. Refit the saved overview
	# to the next window and its active toolbar, even on an immediate exit.
	if _fit_all and not following and _grid.size()>1:
		session.view["fit_all"] = true
	if library:
		saved = library.save_board(save_path, board_name, session)
	else:
		saved = Slot.write_state(save_path,session.snapshot(),session.profile)
	save_age = 0
	edit_delay = 0 if saved else AUTOSAVE_SECONDS
	dirty = not saved
	save_warning = "" if saved else "保存失败，请检查存储空间"
	if saved and not Save.is_persistent():
		save_warning = "浏览器未启用本地存储"
	elif saved and OS.has_feature("web"):
		flush_web()
	ui.queue_redraw()
	if board_editor.visible:
		board_editor.queue_redraw()
	return saved and save_warning.is_empty()

# FileAccess closes a Web file in memory. Wait for the single-file
# player's disk queue before reporting success to the user.
func flush_web() -> void:
	if not web_storage:
		JavaScriptBridge.force_fs_sync()
		return
	web_storage.flush()
	if _awaiting_disk:
		return
	_awaiting_disk = true
	ui.buttons.save.text = "写入中"
	ui.dock.queue_redraw()
	while web_storage.pending:
		await get_tree().process_frame
	_awaiting_disk = false
	ui.buttons.save.text = "保存"
	ui.dock.queue_redraw()
	if web_storage.failed:
		save_warning = "保存失败，请检查存储空间"
		ui.queue_redraw()
	if board_editor.visible:
		board_editor.queue_redraw()

func manual_save() -> void:
	if not OS.has_feature("web"):
		super.manual_save()
		return
	if not save_now():
		ui.message(save_warning)
		return
	if not web_storage:
		ui.message("浏览器正在保存，请稍候再关闭")
		return
	while _awaiting_disk:
		await get_tree().process_frame
	ui.message(save_warning if save_warning else "沙盘已保存")

func choose_kit_mode() -> void:
	if library and not session.profile.has_kit():
		kit_requested.emit()
	else:
		builder.mode(false)

func claim() -> void:
	if read_only:
		ui.message(save_warning)
		return
	if library and not session.profile.has_kit():
		kit_requested.emit()
		return
	if session.claimed():
		return
	if library:
		if not library.claim_expansion():
			ui.message("扩展保存失败，请稍后重试")
			return
		session.revision += 1
	elif not session.claim():
		return
	evaluate()
	refresh()
	if save_now():
		ui.message("已领取两节 S124PC 和一张长椅")

func pick_part(code: String) -> void:
	if intent:
		cancel()
	builder.pick(code)

func clear_selection() -> void:
	cancel()

func toggle_train() -> void:
	if not on_rails():
		placement.begin()
		return
	placement.cancel()
	builder.cancel()
	sync_train()
	var error := session.collect_train()
	if error:
		ui.message(explain(error))
		return
	ui.pack.cancel()
	apply_layout()
	evaluate()
	refresh()
	save_now()
	ui.message("已收车，可重新铺轨")

# Optional shortcut for an empty desk. Never replace placed objects, a
# pending edit or a redo branch. Use the same inventory and placement checks.
func can_try_kit() -> bool:
	return placed == 0 and session.layout.props.is_empty() and not read_only \
		and session.future.is_empty() and not placement.active and not intent and not builder.code

func try_kit() -> void:
	if not can_try_kit():
		return
	cancel()
	var plan := session.preview({"action":"kit"})
	var error: String = plan.error if plan.error else session.commit(plan)
	if error:
		ui.message(explain(error))
		return
	error = session.place_train(0,Session.home_m(session.path.routes[0]),false)
	if error:
		after_edit(explain(error))
		return
	tool = "build"
	motion.reset()
	motion.speed = session.train.speed
	apply_layout()
	ui.open_handset(true)
	if not following:
		toggle_follow()
	ui.message("RS-1 已上轨，按空格发车")

# A surface change never rebuilds track, repositions the camera or commits a held part.
func set_ground(value: String) -> void:
	if read_only or value == session.ground:
		return
	if session.set_ground(value):
		return
	track.set_ground(value)
	save_now()
	ui.dock.sync()
	if board_editor.visible:
		board_editor.frame()

func open_boards() -> void:
	if read_only or board_editor.visible:
		return
	cancel()
	ui.hide()
	ui.dock.restore_key.hide()
	board_editor.open()

func close_boards() -> void:
	board_editor.hide()
	ui.show()
	ui.notice = ""
	refresh()
	changed()

func plan_layout(action: String) -> void:
	cancel()
	if not editor:
		set_editor(true)
	tool = "build"
	intent = {"action":action}
	evaluate()
	ui.sync()

# A split can be undone through either of its two connected halves.
func swap_action() -> String:
	var id := builder.selected
	if not id or builder.is_prop():
		return ""
	if builder.code == Layout.LONG:
		return "split"
	if builder.code != Layout.SHORT or not (id.ends_with(".a") or id.ends_with(".b")):
		return ""
	var base := id.left(-2)
	var parts: Dictionary = session.path.by_id
	var a := base+".a"
	var b := base+".b"
	if base and not parts.has(base) and parts.has(a) and parts.has(b) and parts[a].code == Layout.SHORT \
			and parts[b].code == Layout.SHORT and session.path.mates[a].get("B",[]) == [b,"A"]:
		return "merge"
	return ""

func swap_track() -> void:
	var action := swap_action()
	if action:
		intent = {"action":action,"id":builder.selected}
		evaluate()
		ui.sync()

func selected_site() -> String:
	if intent.get("action") == "merge":
		return intent.id.left(-2)
	return intent.id if intent.get("action") == "split" else ""

func evaluate() -> void:
	sync_train()
	preview = session.preview(intent) if intent else {}
	problem = preview.get("error","")
	ui.queue_redraw()

func cancel() -> void:
	placement.cancel()
	builder.cancel()
	_pan_start = Vector2.INF
	intent = {}
	evaluate()
	ui.sync()

func switch_tool(next: String) -> void:
	cancel()
	tool = next
	refresh()

func set_editor(open: bool) -> void:
	editor = open
	tool = "build"
	cancel()
	if open:
		overview()
	refresh()
	changed()

func can_drive() -> bool:
	if placement.active:
		ui.message("请先放车或按 Esc 取消")
	elif not on_rails():
		ui.message("请先在轨道上放车")
	else:
		return true
	return false

func actual_speed_kmh() -> float:
	return session.actual_speed_kmh()

func at_end() -> bool:
	return session.at_end()

func _end_notice() -> void:
	ui.message("已到尽头，按 F 换向后发车")

func _advance_train(dt: float) -> void:
	session.tick(dt)
	motion.meters = session.train.meters
	motion.running = session.train.running
	motion.roll()
	solver.place(session.position_m())
	if not route.closed:
		ui.pack.queue_redraw()
	if not motion.running:
		edit_delay = 0.0
		ui.pack.cancel()
		evaluate()
		ui.sync()
		_end_notice()

func toggle_run() -> void:
	if not can_drive():
		return
	if not motion.running and at_end():
		_end_notice()
		return
	super.toggle_run()

func set_speed(target: float) -> void:
	if not can_drive() or not is_finite(target):
		return
	if at_end():
		motion.speed = clampf(target,0.0,max_speed)
		ui.sync()
		_end_notice()
		changed()
	else:
		super.set_speed(target)
	sync_train()

func reverse() -> void:
	if can_drive():
		super.reverse()

func blow_horn() -> void:
	if on_rails():
		super.blow_horn()

func update_audio(dt: float) -> void:
	if placement.active:
		# Previewing a new location must not drag the idle sound along with it.
		sound.update_sound(dt,false,muted,0,0,0)
	elif on_rails():
		super.update_audio(dt)

func toggle_follow() -> void:
	if not on_rails():
		return
	editor = false
	cancel()
	super.toggle_follow()

func toggle_mute() -> void:
	super.toggle_mute()
	ui.dock.sync()

func toggle_inventory() -> void:
	set_editor(not editor)

func focus_selection() -> void:
	if not builder.selected:
		return
	focus = builder.centre()
	zoom = 9.0 if builder.is_prop() else 3.5
	following = false
	tilt = 0.64
	yaw = -0.17
	refresh()
	changed()

func show_all() -> void:
	overview()
	refresh()
	changed()

func explain(error: String) -> String:
	match error:
		"shortage": return "套装余量不足，可切换创意模式"
		"prop_overlap": return "景物重叠，请换个位置"
		"pose","bounds": return "轨件超出桌面"
		"overlap": return "轨道重叠，请换个位置"
		"connection","joint": return "两端没有对齐"
		"park": return "请先停车并收车，再改动线路"
		"moving": return "请先停车再收车"
		"occupied": return "列车占用，请等车尾驶离"
		"clearance": return "轨道和景物太近，请留出间距"
		"prop": return "超出桌面，请移回板内"
		"board_occupied": return "这块桌板上有轨道或景物，请先移开，包括跨缝的零件。"
		"board_detached": return "拆下后会形成孤立桌板，请先拆外侧，或从另一边连接。"
		"board_origin": return "初始桌板固定在原点，请从四周接板。"
		"board_limit": return "当前沙盘已达到 %d 块上限" % Boards.MAX_COUNT
		"board_target": return "请选择相邻的空位"
		"empty": return "没有可操作的记录"
		"stale": return "沙盘已变动，请重新选择"
	return "无法完成操作，请重新选择"

func confirm() -> void:
	if builder.moving:
		builder.commit()
		return
	if not intent:
		return
	sync_train()
	var result: String = problem if problem else session.commit(preview)
	if result:
		evaluate()
		ui.message(explain(result))
		return
	var action: String = intent.action
	after_edit({"split":"两节短轨已接入","merge":"已换回长轨","clear":"沙盘已清空",
		"kit":"已重铺 M1-PC，可放车","example":"已铺闭环与独立直线"}[action])

func undo(redo := false) -> void:
	placement.cancel()
	sync_train()
	var result := session.history(redo)
	if result:
		ui.message(explain(result))
		return
	after_edit("已重做" if redo else "已撤销",builder.placing() and not builder.moving)

func after_edit(text: String, repeat := false) -> void:
	builder.finish_edit(repeat)
	intent = {}
	evaluate()
	apply_layout()
	refresh()
	save_now()
	ui.message(text)

func rail_points(id: String) -> PackedVector3Array:
	var p: Dictionary = session.path.by_id[id]
	var points := PackedVector3Array()
	var steps := 16 if p.radius else 1
	for i in steps+1:
		points.append(p.pose*Route.local_pose(p.length*i/steps,p.radius).origin)
	return points

func hit_site(screen: Vector2) -> String:
	var closest := 16.0*ui.factor
	var key := ""
	for id in session.path.by_id:
		var points := rail_points(id)
		var a := camera.unproject_position(points[0])
		for i in range(1,points.size()):
			var b := camera.unproject_position(points[i])
			var d := Geometry2D.get_closest_point_to_segment(screen,a,b).distance_to(screen)
			if d < closest:
				key = id
				closest = d
			a = b
	return key

func _physics_process(dt: float) -> void:
	super._physics_process(dt)
	if motion.running and editor and selected_site() and problem in ["","occupied"]:
		# A moving consist can invalidate an unchanged preview at any step.
		sync_train()
		var id := selected_site()
		var ids := [id] if intent.action == "split" else [id+".a",id+".b"]
		if Layout.occupied(session.path,session.train.anchor,ids) != (problem == "occupied"):
			evaluate()
			ui.sync()

func overview() -> void:
	super.overview()
	_fit_all = _grid.size()>1
	var mid := _area.get_center()
	focus = Vector3(mid.x,0,mid.y)

func is_overview() -> bool:
	return _fit_all if _grid.size()>1 else is_equal_approx(zoom,1.0)

func _min_zoom() -> float:
	return Session.MIN_BOARD_ZOOM if _grid.size()>1 else 0.76

func update_camera() -> void:
	inventory = editor
	if board_editor.visible:
		board_editor.frame()
		return
	super.update_camera()
	# Keep picking, overlays and rendering on the same orthographic transform.
	var screen := get_viewport().get_visible_rect().size
	var logical := screen/ui.factor
	var top := ui.Dock.HEADER if hud.visible else 0.0
	var bottom := ui.bottom_margin() if hud.visible else 0.0
	# Reserve the default handset corner only when framing the whole table.
	var left := 0.0
	if not editor and hud.visible and ui.pack.visible and not ui.pack.folded and not following and zoom <= 1.0:
		left = ui.Handset.WIDTH+22.0
	var width := maxf(1,logical.x-left)
	var height := maxf(1,logical.y-top-bottom)
	# Frame the projected tabletop slightly closer in the default build view.
	var span := maxf(134.0,162.0*sin(tilt)+10.0) if editor else 149.0
	var base := maxf(270.0/width,span/height)
	if following or zoom>1.0:
		_fit_all = false
	if _fit_all:
		# Project the complete footprint, keeping vertical room for buildings.
		var c := absf(cos(yaw))
		var s := absf(sin(yaw))
		var across := c*_area.size.x+s*_area.size.y
		var deep := s*_area.size.x+c*_area.size.y
		var required := maxf((across+18)/width,(deep*sin(tilt)+24)/height)
		zoom = clampf(base/required,Session.MIN_BOARD_ZOOM,1.0)
	camera.size = base*logical.y/zoom
	# The starter camera stands 350 m away. Longer tables also need enough
	# depth behind the projection plane when viewed at a shallow angle.
	var reach := 350.0
	if _grid.size()>1:
		var depth := absf(sin(yaw))*_area.size.x+absf(cos(yaw))*_area.size.y
		reach = maxf(350.0,minf(depth,camera.size*0.6/sin(tilt))*cos(tilt)+32)
		camera.position += camera.basis.z*(reach-350.0)
	camera.far = maxf(850.0,reach*2+100)
	_sun.directional_shadow_max_distance = 570.0 if reach<=350.0 else camera.far
	camera.h_offset = 0
	camera.v_offset = 0
	camera.position += (-camera.basis.x*left + camera.basis.y*(top-bottom))*0.5*camera.size/logical.y
	if editor and tool == "build" and ui.visible:
		builder.camera_changed()
	if placement.active and placement.pointer.is_finite():
		placement.point(placement.pointer)
	ui.queue_redraw()

func reset() -> void:
	if not on_rails():
		show_all()
		return
	placement.cancel()
	# Open lines have no home position. Reset the controller in place.
	session.train.meters = 0.0
	initial_m = Session.home_m(route) if route.closed else session.position_m()
	if route.closed:
		session.train.anchor = Layout.anchor(route,initial_m)
	super.reset()
	evaluate()
	ui.sync()

func _exit_tree() -> void:
	for voice in sound.get_children():
		voice.stop()
	super._exit_tree()

func _notification(what: int) -> void:
	if what in [NOTIFICATION_APPLICATION_FOCUS_OUT,NOTIFICATION_WM_CLOSE_REQUEST]:
		_pan_start = Vector2.INF
		if builder.app:
			builder.leave_board()
		placement.cancel()
	super._notification(what)

# GUI controls consume events over the drawer. Disarm the click even if
# the mouse is released over the controls or leaves the work area.
func _input(event: InputEvent) -> void:
	if board_editor.visible:
		if event is InputEventKey:
			get_viewport().set_input_as_handled()
			board_editor.keyboard(event)
		return
	if event is InputEventMouse and editor and ui.visible and placement.app:
		if not ui.dock.popup and placement.mouse(event):
			get_viewport().set_input_as_handled()
		elif not ui.on_board(event.position):
			_pan_start = Vector2.INF
			builder.leave_board()

func _build_key(event: InputEventKey) -> bool:
	var ctrl := event.ctrl_pressed or event.meta_pressed
	if ctrl and event.keycode in [KEY_Z,KEY_Y]:
		undo(event.keycode == KEY_Y or event.shift_pressed)
		return true
	if ctrl:
		return false
	if intent:
		if event.keycode in [KEY_ENTER,KEY_KP_ENTER]:
			confirm()
		return event.keycode not in [KEY_SPACE,KEY_F,KEY_H,KEY_S]
	match event.keycode:
		KEY_G:
			if builder.selected:
				builder.lift()
			else:
				clear_selection()
				ui.message("点选后移动，或直接拖动")
		KEY_R: builder.rotate(-1 if event.shift_pressed else 1)
		KEY_F:
			if not builder.placing() or builder.is_prop() or on_rails():
				return false
			builder.swap_ends()
		KEY_T:
			if builder.placing() and not builder.is_prop():
				builder.toggle_snap()
		KEY_DELETE: builder.remove()
		KEY_ENTER,KEY_KP_ENTER: builder.commit()
		_: return false
	return true

# Zoom around the point being edited instead of losing a tiny accessory
# off the edge of the screen. The projection and the picking ray agree.
func _zoom_at(at: Vector2, inward: bool) -> void:
	_fit_all = false
	var next := clampf(zoom*1.18 if inward else zoom/1.18,_min_zoom(),12)
	var target: Variant = Plane(Vector3.UP,Track.TABLE).intersects_ray(
		camera.project_ray_origin(at),camera.project_ray_normal(at))
	if target is Vector3:
		focus += (target-focus)*(1.0-zoom/next)
	zoom = next
	builder.camera_pointer(at)
	update_camera()
	ui.dock.sync()
	changed()

func _unhandled_input(event: InputEvent) -> void:
	if board_editor.visible:
		return
	if ui.dock.popup:
		if event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE:
			ui.dock.close()
		elif event is InputEventMouseButton and event.pressed:
			ui.dock.close()
		return
	if event is InputEventKey and event.pressed and not event.echo:
		if library and event.keycode == KEY_F1:
			return
		if (event.ctrl_pressed or event.meta_pressed) and event.keycode == KEY_S:
			manual_save()
			return
		if event.keycode == KEY_TAB:
			ui.visible = true
			set_editor(not editor)
			return
		if event.keycode == KEY_ESCAPE:
			if editor and ui.visible and (builder.code or intent or placement.active):
				cancel()
			else:
				ui.visible = true
				show_all()
			return
		if placement.active:
			match event.keycode:
				KEY_F: placement.flip()
				KEY_ENTER,KEY_KP_ENTER: placement.commit()
				KEY_DELETE:
					if on_rails():
						toggle_train()
				_:
					super._unhandled_input(event)
			return
		if editor and ui.visible and tool == "build" and _build_key(event):
			return
		if event.keycode == KEY_H:
			cancel()
	if event is InputEventMouse:
		if ui.visible and not ui.on_board(event.position):
			return
		if event is InputEventMouseMotion and event.button_mask & (MOUSE_BUTTON_MASK_LEFT|MOUSE_BUTTON_MASK_MIDDLE|MOUSE_BUTTON_MASK_RIGHT):
			_fit_all = false
		if event is InputEventMouseButton and event.pressed and event.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
			if _grid.size()>1 and (not editor or not ui.visible):
				_fit_all = false
				zoom = clampf(zoom*1.18 if event.button_index==MOUSE_BUTTON_WHEEL_UP else zoom/1.18,_min_zoom(),12)
				refresh()
				changed()
				return
		if editor and ui.visible:
			if event is InputEventMouseButton:
				if event.pressed and event.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
					_zoom_at(event.position,event.button_index == MOUSE_BUTTON_WHEEL_UP)
					return
				if event.button_index == MOUSE_BUTTON_RIGHT:
					if event.pressed:
						_pan_start = event.position
					else:
						if _pan_start.distance_to(event.position) <= 4*ui.factor:
							cancel()
						_pan_start = Vector2.INF
					return
				if event.button_index == MOUSE_BUTTON_LEFT:
					if tool == "build" and not intent:
						builder.click(event.position,event.pressed)
					return
			if event is InputEventMouseMotion:
				if event.button_mask & MOUSE_BUTTON_MASK_RIGHT:
					if _pan_start.distance_to(event.position) <= 4*ui.factor:
						return
					_pan_start = Vector2.INF
				elif event.button_mask & MOUSE_BUTTON_MASK_MIDDLE:
					yaw -= event.relative.x*0.007
					tilt = clampf(tilt+event.relative.y*0.006,0.13,1.56)
					builder.camera_pointer(event.position)
					update_camera()
					changed()
					return
				else:
					if tool == "build" and not intent:
						builder.point(event.position)
					return
			builder.camera_pointer(event.position)
	super._unhandled_input(event)
