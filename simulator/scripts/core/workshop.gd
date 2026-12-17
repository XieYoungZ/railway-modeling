extends "res://scripts/core/starter.gd"
## Sectional track workshop. Share the starter train, power pack, audio and camera.
const Session := preload("res://scripts/construction/session.gd")
const Layout := preload("res://scripts/construction/layout.gd")
const Slot := preload("res://scripts/core/workshop_save.gd")
const WorkshopHUD := preload("res://scripts/ui/workshop_hud.gd")
const Bench := preload("res://scripts/railway/bench.gd")
const Builder := preload("res://scripts/construction/rail_builder.gd")
const Placement := preload("res://scripts/construction/vehicle_placement.gd")
var placement := Placement.new()
var builder := Builder.new()
var part_code: String:
	get: return builder.code
var legacy_workshop := "user://workshop.json"
var session := Session.new()
var ui := WorkshopHUD.new()
var legacy_path := "user://starter.cfg"
var editor := true
var tool := "network"
var intent := {}
var preview := {}
var problem := ""
var hover := ""
var bench := Bench.new()
var ghost := Bench.new()
var dragging := false
var nodes := {}
# A standalone workshop keeps the pre-PP06 entry point for older scenes.
# The normal application opens a freshly validated named board.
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
	builder.setup(self)
	placement.setup(self)
	add_child(bench)
	add_child(ghost)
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
	var v := session.view
	var t := session.train
	muted = v.muted
	n_units = v.n_units
	following = v.following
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
	if not on_rails() and not placed:
		tool = "parts"
	editor = not following and not on_rails()
	refresh()
	if message:
		ui.message(message)

func on_rails() -> bool:
	return session.on_rails()

# Each asset has one prototype in the scene. Discard obsolete copies, but
# keep the cached mesh hidden for subsequent placements and undo.
func apply_layout() -> void:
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
	if placed == 0:
		builder.move_tool = false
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
	bench.visible = session.layout.props.has("bench1")
	if bench.visible:
		place_mesh(bench,session.layout.props.bench1)
	ghost.visible = false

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
	while web_storage.pending:
		await get_tree().process_frame
	_awaiting_disk = false
	ui.buttons.save.text = "保存"
	if web_storage.failed:
		save_warning = "保存失败，请检查存储空间"
		ui.queue_redraw()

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
	if session.claim():
		evaluate()
		save_now()
		refresh()
		ui.message("已领取两节 S124PC 和一张长椅")

func pick_part(code: String) -> void:
	builder.pick(code)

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
		and session.future.is_empty() and not placement.active and not intent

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
	tool = "network"
	motion.reset()
	motion.speed = session.train.speed
	apply_layout()
	ui.open_handset(true)
	if not following:
		toggle_follow()
	ui.message("RS-1 已上轨，按空格发车")

func plan_layout(action: String, id := "") -> void:
	intent = {"action":action}
	if id:
		intent.id = id
	evaluate()
	ui.sync()

# Derive eligible spans from the actual pieces and their connected ends.
func sites() -> Array:
	var options := []
	var parts: Dictionary = session.path.by_id
	for id in parts:
		if parts[id].code == Layout.LONG:
			options.append(id)
		elif parts[id].code == Layout.SHORT and id.ends_with(".a"):
			var name_base: String = id.trim_suffix(".a")
			var b := name_base+".b"
			if name_base and not parts.has(name_base) and parts.has(b) and parts[b].code == Layout.SHORT \
					and session.path.mates[id].get("B",[]) == [b,"A"]:
				options.append(name_base)
	return options

func select_track(id: String) -> void:
	var split: bool = session.layout.tracks.has(id)
	intent = {"action":"split" if split else "merge", "id":id if split else id+".a"}
	evaluate()
	ui.sync()

func selected_site() -> String:
	if intent.get("action") == "merge":
		return intent.id.trim_suffix(".a")
	return intent.id if intent.get("action") == "split" else ""

func place_mesh(node: Node3D, p: Dictionary) -> void:
	node.position = Vector3(p.x,Track.TABLE,p.z)
	node.rotation.y = p.yaw

func evaluate() -> void:
	sync_train()
	preview = session.preview(intent) if intent else {}
	problem = preview.get("error","")
	ghost.visible = intent.get("action") == "bench"
	bench.visible = not ghost.visible and session.layout.props.has("bench1")
	if ghost.visible:
		place_mesh(ghost,intent.pose)
		ghost.set_preview("invalid" if problem else "valid")
	ui.queue_redraw()

func cancel() -> void:
	placement.cancel()
	builder.cancel()
	dragging = false
	intent = {}
	evaluate()
	ui.sync()

func switch_tool(next: String) -> void:
	tool = next
	hover = ""
	cancel()
	if next == "track" and not session.claimed():
		var options := sites()
		if not options.is_empty():
			select_track(options[options.size() >> 1])

func set_editor(open: bool) -> void:
	editor = open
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
	if editor and tool == "parts" and ui.visible:
		ui.message("已到尽头，请到「线路」换向发车")
	else:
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
	var point := Vector3.ZERO
	if tool == "track" and selected_site():
		point = site_segment(selected_site())[0].lerp(site_segment(selected_site())[1],0.5)
		zoom = 3.5
	elif tool == "bench" and (intent or session.layout.props.has("bench1")):
		var p: Dictionary = intent.pose if intent else session.layout.props.bench1
		point = Vector3(p.x,Track.TABLE,p.z)
		zoom = 12
	else:
		return
	focus = point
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
		"shortage":
			if tool == "parts":
				return "套装余量不足，可切换创意模式"
			return "请先领取免费扩展" if not session.claimed() else "需要更多可用零件"
		"pose","bounds": return "轨件超出桌面"
		"overlap": return "轨道重叠，请换个位置"
		"connection","joint": return "两端没有对齐"
		"park": return "请先停车并收车，再改动线路"
		"moving": return "请先停车再收车"
		"occupied": return "列车占用，请等车尾驶离"
		"clearance": return "离长椅太近，请向外移动" if tool == "parts" else "离轨道太近，请向外移动"
		"prop": return "超出桌面，请移回板内"
		"empty": return "没有可操作的记录"
		"stale": return "沙盘已变动，请重新选择"
	return "无法完成操作，请重新选择"

func confirm() -> void:
	if not intent:
		return
	sync_train()
	var result: String = problem if problem else session.commit(preview)
	if result:
		evaluate()
		ui.message(explain(result))
		return
	var action: String = intent.action
	after_edit({"split":"两节短轨已接入","merge":"已换回长轨","bench":"长椅已放好",
		"remove":"轨件已收回","clear":"沙盘已清空","kit":"已重铺 M1-PC，可放车","example":"已铺闭环与独立直线"}[action])

func remove_bench() -> void:
	sync_train()
	var plan := session.preview({"action":"remove_bench"})
	if not plan.error and not session.commit(plan):
		after_edit("长椅已收回")

func undo(redo := false) -> void:
	placement.cancel()
	sync_train()
	var result := session.history(redo)
	if result:
		ui.message(explain(result))
		return
	after_edit("已重做" if redo else "已撤销")

func after_edit(text: String) -> void:
	hover = ""
	builder.cancel()
	apply_layout()
	cancel()
	refresh()
	save_now()
	ui.message(text)

func site_segment(id: String) -> PackedVector3Array:
	var key := id if session.layout.tracks.has(id) else id+".a"
	var frame: Transform3D = session.path.by_id[key].pose
	return PackedVector3Array([frame.origin,frame*Vector3(Route.DATA.data.pieces.S248PC.length_m,0,0)])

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
	var network := tool in ["network","parts"]
	for id in (session.path.by_id.keys() if network else sites()):
		var points := rail_points(id) if network else site_segment(id)
		var a := camera.unproject_position(points[0])
		for i in range(1,points.size()):
			var b := camera.unproject_position(points[i])
			var d := Geometry2D.get_closest_point_to_segment(screen,a,b).distance_to(screen)
			if d < closest:
				key = id
				closest = d
			a = b
	return key

func drag_bench(screen: Vector2) -> void:
	var ray := Plane(Vector3.UP,Track.TABLE)
	var at: Variant = ray.intersects_ray(camera.project_ray_origin(screen),camera.project_ray_normal(screen))
	if not at is Vector3:
		return
	var p: Dictionary = intent.get("pose",session.layout.props.get("bench1",{}))
	intent = {"action":"bench","pose":{"x":at.x,"z":at.z,"yaw":p.get("yaw",0.0)}}
	evaluate()
	ui.sync()

func rotate_bench() -> void:
	if not intent and session.layout.props.has("bench1"):
		intent = {"action":"bench","pose":session.layout.props.bench1.duplicate()}
	if intent.get("action") == "bench":
		intent.pose.yaw = wrapf(intent.pose.yaw+PI/12,-PI,PI)
		evaluate()
		ui.sync()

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

func update_camera() -> void:
	inventory = editor
	super.update_camera()
	# Keep picking, overlays and rendering on the same orthographic transform.
	var screen := get_viewport().get_visible_rect().size
	var logical := screen/ui.factor
	var right := ui.sidebar_width/ui.factor if hud.visible else 0.0
	var top := ui.Dock.HEADER if hud.visible else 0.0
	var bottom := ui.bottom_margin() if hud.visible else 0.0
	# Reserve the default handset corner only when framing the whole table.
	var left := 0.0
	if not editor and hud.visible and ui.pack.visible and not ui.pack.folded and not following and zoom <= 1.0:
		left = ui.Handset.WIDTH+22.0
	var width := maxf(1,logical.x-right-left)
	var height := maxf(1,logical.y-top-bottom)
	camera.size = maxf(270.0/width,149.0/height)*logical.y/zoom
	camera.h_offset = 0
	camera.v_offset = 0
	camera.position += (camera.basis.x*(right-left) + camera.basis.y*(top-bottom))*0.5*camera.size/logical.y
	if editor and tool == "parts" and ui.visible:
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
		dragging = false
		if builder.app:
			builder.leave_board()
		placement.cancel()

# Control nodes consume events over the tray. Clear the cursor there as
# well, including a drag released outside the viewport's work area.
func _input(event: InputEvent) -> void:
	if event is InputEventMouse and editor and ui.visible and placement.app:
		if not ui.dock.popup and placement.mouse(event):
			get_viewport().set_input_as_handled()
		elif tool == "parts" and not ui.on_board(event.position):
			builder.leave_board()

func _unhandled_input(event: InputEvent) -> void:
	if ui.dock.popup:
		if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_ESCAPE:
			ui.dock.close()
			return
		if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
			ui.dock.close()
			return
	if event is InputEventKey and event.pressed and not event.echo:
		var ctrl: bool = event.ctrl_pressed or event.meta_pressed
		if library and event.keycode == KEY_F1:
			return
		if ctrl and event.keycode == KEY_S:
			manual_save()
			return
		if event.keycode == KEY_TAB:
			ui.visible = true
			set_editor(not editor)
			return
		if placement.active:
			match event.keycode:
				KEY_ESCAPE:
					placement.cancel()
					return
				KEY_F:
					placement.flip()
					return
				KEY_ENTER,KEY_KP_ENTER:
					placement.commit()
					return
				KEY_DELETE:
					if on_rails():
						toggle_train()
					return
		if event.keycode == KEY_ESCAPE:
			if editor and ui.visible and tool == "parts" and (builder.move_tool or builder.proposal):
				builder.set_move(false)
			elif intent and ui.visible:
				cancel()
			else:
				ui.visible = true
				show_all()
			return
		if editor and ui.visible:
			if ctrl and event.keycode in [KEY_Z,KEY_Y]:
				undo(event.keycode == KEY_Y or event.shift_pressed)
				return
			if tool == "parts" and not ctrl:
				# Keep shortcuts in sync with the disabled buttons. In particular,
				# F must not reverse a parked train behind the Parts tray.
				if on_rails() and event.keycode in [KEY_G,KEY_R,KEY_F,KEY_T]:
					return
				match event.keycode:
					KEY_G:
						if placed:
							builder.set_move(not builder.move_tool)
						return
					KEY_R:
						builder.rotate(-1 if event.shift_pressed else 1)
						return
					KEY_F:
						if not builder.move_tool or builder.moving:
							builder.swap_ends()
						return
					KEY_T:
						builder.toggle_snap()
						return
					KEY_DELETE:
						builder.remove()
						return
					KEY_ENTER,KEY_KP_ENTER:
						builder.commit()
						return
			if event.keycode in [KEY_ENTER,KEY_KP_ENTER]:
				confirm()
				return
			if tool == "bench" and event.keycode == KEY_R:
				rotate_bench()
				return
			if tool == "bench" and event.keycode == KEY_DELETE:
				remove_bench()
				return
		if event.keycode == KEY_H:
			cancel()
	if event is InputEventMouseButton or event is InputEventMouseMotion:
		if event is InputEventMouseButton and not event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
			dragging = false
		if ui.visible and not ui.on_board(event.position):
			return
		if editor and ui.visible:
			if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
				if placement.active:
					return
				if tool == "parts":
					builder.click(event.position,event.pressed)
					return
				if event.pressed:
					if tool == "bench":
						if not session.claimed() and not session.creative:
							ui.message("请先领取免费扩展")
							return
						dragging = true
						drag_bench(event.position)
					else:
						var id := hit_site(event.position)
						if not id:
							cancel()
						elif tool == "network":
							plan_layout("remove",id)
						else:
							select_track(id)
				return
			if event is InputEventMouseMotion:
				if dragging and not event.button_mask & MOUSE_BUTTON_MASK_LEFT:
					dragging = false
				if dragging:
					drag_bench(event.position)
					return
				if tool == "parts" and not event.button_mask & (MOUSE_BUTTON_MASK_MIDDLE | MOUSE_BUTTON_MASK_RIGHT):
					builder.point(event.position)
				if tool in ["track","network"]:
					var id := hit_site(event.position)
					if hover != id:
						hover = id
						ui.queue_redraw()
				if event.button_mask & MOUSE_BUTTON_MASK_LEFT:
					return
				if event.button_mask & MOUSE_BUTTON_MASK_MIDDLE:
					yaw -= event.relative.x*0.007
					tilt = clampf(tilt+event.relative.y*0.006,0.13,1.56)
					if tool == "parts":
						builder.camera_pointer(event.position)
					update_camera()
					changed()
					return
			if tool == "parts":
				builder.camera_pointer(event.position)
	super._unhandled_input(event)
