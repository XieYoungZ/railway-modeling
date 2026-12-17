extends Node3D
## M1-PC, one powered consist and one versioned local save slot.
const Route := preload("res://scripts/railway/starter_route.gd")
const Track := preload("res://scripts/railway/pc_track.gd")
const Motion := preload("res://scripts/vehicles/motion.gd")
const RS1 := preload("res://scripts/vehicles/rs1_path.gd")
const PanelUI := preload("res://scripts/ui/starter_hud.gd")
const STOCK := preload("res://assets/stock.json")
const Save := preload("res://scripts/core/starter_save.gd")
const TrainAudio := preload("res://scripts/audio/train_audio.gd")
const AUTOSAVE_SECONDS := 3.0
enum Stage { BOX, TRAY, BUILD, DRIVE }
var stage := Stage.BOX
var save_path := "user://starter.cfg"
var saved := false
var inventory := false
var n_units := false
var following := false
var placed := 0
var fault := -1
var route := Route.new()
var track := Track.new()
var motion := Motion.new()
var solver: RS1
var camera := Camera3D.new()
var hud: PanelUI
var zoom := 1.0
var yaw := -0.13
var tilt := 0.82
var focus := Vector3.ZERO
var max_speed: float = STOCK.data[0].max_speed_kmh
var sound := TrainAudio.new()
var muted := false
var restoring := true
var save_warning := ""
var newer_save := false
var dirty := false
var save_age := 0.0
var edit_delay := 0.0
var initial_m := 0.0

func _ready() -> void:
	if not hud:
		hud = PanelUI.new()
	route.build()
	add_child(track)
	track.build(route)
	var stock: Dictionary = STOCK.data[0]
	assert(stock.id == "cnw_1066")
	var train := (load(stock.model) as PackedScene).instantiate() as Node3D
	add_child(train)
	motion.bind(train,0)
	solver = RS1.new(route,train)
	initial_m = route.straight * 0.31
	lighting()
	add_child(hud)
	hud.setup(self)
	get_viewport().size_changed.connect(refresh)
	add_child(sound)
	sound.setup()
	restore()
	restoring = false
	update_audio(0.0)

func restore() -> void:
	var state := Save.read_state(save_path,route,max_speed)
	if state.is_empty() or state.has("newer"):
		newer_save = state.get("newer",false)
		if newer_save:
			save_warning = "存档版本较新，本次不会覆盖"
		elif FileAccess.file_exists(save_path):
			save_warning = "无法读取存档，开箱将重新开始"
		reset()
		return
	saved = true
	if not Save.is_persistent():
		save_warning = "本浏览器未启用本地存储"
	if state.has("legacy"):
		assemble(route.parts.size())
		restoring = false
		save_now()
		hud.message("已接续原有收藏")
		return
	if state.stage == Stage.TRAY:
		show_tray()
	else:
		assemble(state.placed)
	muted = state.muted
	n_units = state.n_units
	motion.speed = state.speed
	motion.meters = state.meters
	motion.direction = state.direction
	motion.running = stage == Stage.DRIVE and state.running
	motion.roll()
	solver.place(initial_m + motion.meters)
	following = state.following
	zoom = state.zoom
	yaw = state.yaw
	tilt = state.tilt
	focus = state.focus
	refresh()
	hud.message("已恢复沙盘")

func snapshot() -> Dictionary:
	return {"stage":stage, "placed":placed, "meters":motion.meters,
		"speed":motion.speed, "direction":motion.direction, "running":motion.running,
		"n_units":n_units, "muted":muted, "following":following,
		"zoom":zoom, "tilt":tilt, "yaw":yaw, "focus":focus}

func save_now() -> bool:
	if restoring or stage == Stage.BOX or newer_save or fault >= 0:
		return false
	saved = Save.write_state(save_path,route,snapshot())
	save_age = 0.0
	edit_delay = 0.0
	dirty = false
	save_warning = ""
	if not saved:
		save_warning = "保存失败，请检查存储空间"
	elif not Save.is_persistent():
		save_warning = "未启用本地存储，本次进度仅在此页有效"
	hud.queue_redraw()
	return saved and save_warning.is_empty()

func manual_save() -> void:
	if save_now():
		hud.message("沙盘已保存")
	elif save_warning:
		hud.message(save_warning)

func changed() -> void:
	if not restoring and stage != Stage.BOX:
		dirty = true
		edit_delay = 0.35

func _notification(what: int) -> void:
	if what in [NOTIFICATION_APPLICATION_FOCUS_OUT,NOTIFICATION_WM_CLOSE_REQUEST] and not restoring:
		hud.pack.cancel()
		if dirty:
			save_now()

func _exit_tree() -> void:
	if dirty:
		save_now()

func lighting() -> void:
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.near = 0.5
	camera.far = 850
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("153830")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("fffbf2")
	env.ambient_light_energy = 0.39
	camera.environment = env
	add_child(camera)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-50,-35,0)
	sun.light_energy = 0.56
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 570
	sun.shadow_bias = 0.012
	sun.shadow_normal_bias = 0.42
	add_child(sun)

func open_box() -> void:
	if stage != Stage.BOX:
		return
	show_tray()

func show_tray() -> void:
	motion.running = false
	stage = Stage.TRAY
	placed = 0
	fault = -1
	inventory = true
	motion.model.visible = false
	var curved := 0
	var straight := 0
	var rows: Array = []
	for i in route.parts.size():
		var p := route.parts[i]
		var piece := track.pieces[i]
		piece.visible = true
		if p.radius:
			var rot := Basis(Vector3.UP,-deg_to_rad(p.info.angle_deg)/2)
			var mid := Route.local_pose(p.length/2, p.radius).origin
			var center := Vector3(-78+(curved%4)*52,0,-42+floori(curved/4.0)*22)
			piece.transform = Transform3D(rot,center-rot*mid)
			curved += 1
		else:
			if not rows.has(p.code):
				rows.append(p.code)
			var x := -101.0 + straight*52 if p.code == rows[0] else -101.0+(rows.find(p.code)-1)*52
			piece.transform = Transform3D(Basis.IDENTITY, Vector3(x+(40-p.length)*0.5,0,12 if p.code == rows[0] else 38))
			straight += int(p.code == rows[0])
	overview()
	refresh()
	save_now()

func assemble(amount: int) -> void:
	if stage == Stage.BOX and not saved:
		return
	inventory = false
	stage = Stage.BUILD
	motion.running = false
	motion.model.visible = false
	placed = clampi(amount, 0, route.parts.size())
	for i in track.pieces.size():
		var piece := track.pieces[i]
		piece.visible = i < placed
		piece.transform = route.parts[i].pose
	fault = -1
	if placed == route.parts.size():
		fault = check_layout()
		if fault < 0:
			stage = Stage.DRIVE
			motion.model.visible = true
			reset()
			return
	refresh()
	save_now()

func check_layout() -> int:
	var poses := []
	for piece in track.pieces:
		if not piece.visible:
			break
		poses.append(piece.transform)
	return route.broken_joint(poses)

func reset() -> void:
	motion.reset()
	motion.speed = 36.0
	solver.place(initial_m)
	overview()
	refresh()
	save_now()

func overview() -> void:
	following = false
	zoom = 1.0
	yaw = -0.13
	tilt = 0.82
	focus = Vector3.ZERO

func refresh() -> void:
	hud.sync()
	update_camera()

func update_camera() -> void:
	var screen := get_viewport().get_visible_rect().size
	var right := hud.sidebar_width if inventory and hud.visible else 0.0
	var width := maxf(1,screen.x-right)
	var tray := stage == Stage.TRAY
	var driving := stage == Stage.DRIVE and hud.visible
	var size_y := maxf(193 if driving else 154, 281*screen.y/width)
	camera.size = size_y/zoom
	camera.h_offset = right*0.5*camera.size/screen.y
	# The dock is 72 UI units taller than the header. Keep the engine
	# centred in the unobscured view, even in the close following view.
	camera.v_offset = -36*camera.size/hud.size.y if driving else 0.0
	var pitch := 1.36 if tray else tilt
	var spin := 0.0 if tray else yaw
	var center := motion.model.position if following else focus
	var dir := Vector3(0,sin(pitch),cos(pitch)).rotated(Vector3.UP,spin)
	camera.position = center + dir*350
	camera.look_at(center)

func toggle_follow() -> void:
	if following:
		overview()
	else:
		following = true
		zoom = 6.2
		tilt = 0.42
		yaw = 0.35
	refresh()
	save_now()

func toggle_run() -> void:
	if stage != Stage.DRIVE:
		return
	fault = check_layout()
	motion.running = fault < 0 and not motion.running
	if motion.running and motion.speed == 0.0:
		motion.speed = 8.0
	hud.sync()
	save_now()

func set_speed(target: float) -> void:
	if stage != Stage.DRIVE or not is_finite(target):
		return
	if not motion.running:
		fault = check_layout()
	motion.speed = clampf(target,0.0,max_speed)
	motion.running = fault < 0 and motion.speed > 0.0
	hud.sync()
	changed()

func nudge(step: int) -> void:
	set_speed(motion.speed+float(step))

func reverse() -> void:
	if motion.running:
		hud.message("请先停车再换向")
	elif stage == Stage.DRIVE:
		motion.direction *= -1
		hud.sync()
		save_now()

func toggle_mute() -> void:
	muted = not muted
	update_audio(0.0)
	hud.pack.queue_redraw()
	save_now()

func blow_horn() -> void:
	if muted:
		hud.message("已静音，按 M 恢复声音")
		return
	update_audio(0.0)
	sound.horn()
	hud.pack.horn_light()

func update_audio(dt: float) -> void:
	# Orthographic camera distance is fixed. Place the listener near the
	# viewer-facing table edge and bring it closer as the player zooms in.
	var center := motion.model.position if following else focus
	var offset := motion.model.position-center
	var ear := Vector3(0,15,route.radius+9).rotated(Vector3.UP,yaw)/zoom
	var distance := offset.distance_to(ear)
	var pan := clampf(offset.dot(camera.basis.x)*zoom/120.0,-1,1)
	sound.update_sound(dt,stage==Stage.DRIVE,muted,
		actual_speed_kmh(),distance,pan)

func toggle_units() -> void:
	n_units = not n_units
	hud.sync()
	save_now()

func toggle_inventory() -> void:
	inventory = not inventory
	refresh()

func actual_speed_kmh() -> float:
	return motion.speed if motion.running else 0.0

func at_end() -> bool:
	return false

func _advance_train(dt: float) -> void:
	motion.tick(dt)
	solver.place(initial_m + motion.meters)

func _physics_process(dt: float) -> void:
	if motion.running:
		_advance_train(dt)
		if following:
			update_camera()
		hud.queue_redraw()
		dirty = true
	update_audio(dt)
	if dirty:
		save_age += dt
		edit_delay -= dt
		if save_age >= AUTOSAVE_SECONDS or (not motion.running and edit_delay <= 0):
			save_now()

func _unhandled_input(event: InputEvent) -> void:
	if stage == Stage.BUILD and event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_LEFT and hud.hit_next(event.position):
			assemble(placed+1)
		return
	if event is InputEventKey and event.pressed:
		if stage == Stage.DRIVE and event.keycode in [KEY_UP,KEY_DOWN]:
			nudge(1 if event.keycode == KEY_UP else -1)
			return
		if event.echo:
			return
		if event.keycode == KEY_S and stage != Stage.BOX:
			manual_save()
			return
		if event.keycode == KEY_N:
			toggle_units()
		if stage != Stage.DRIVE:
			if event.keycode == KEY_ENTER:
				if stage == Stage.BOX:
					open_box()
				else:
					assemble(route.parts.size())
			return
		match event.keycode:
			KEY_SPACE: toggle_run()
			KEY_B: blow_horn()
			KEY_M: toggle_mute()
			KEY_0: reset()
			KEY_F: reverse()
			KEY_C: toggle_follow()
			KEY_H: hud.visible = not hud.visible
			KEY_ESCAPE:
				hud.visible = true
				inventory = false
				overview()
				save_now()
			KEY_F1:
				get_tree().change_scene_to_file("res://scenes/main.tscn")
				return
		refresh()
	if stage != Stage.DRIVE:
		return
	if event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_WHEEL_UP:
			zoom = minf(12,zoom*1.18)
		if event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			zoom = maxf(0.76,zoom/1.18)
		if event.double_click:
			overview()
			hud.sync()
		update_camera()
		changed()
	if event is InputEventMouseMotion:
		if event.button_mask & MOUSE_BUTTON_MASK_LEFT:
			yaw -= event.relative.x*0.007
			tilt = clampf(tilt+event.relative.y*0.006,0.13,1.56)
		elif event.button_mask & MOUSE_BUTTON_MASK_RIGHT:
			if following:
				focus = motion.model.position
				following = false
				hud.sync()
			var scale_px := camera.size/get_viewport().get_visible_rect().size.y
			focus += Vector3(-event.relative.x,0,-event.relative.y/sin(tilt)).rotated(Vector3.UP,yaw)*scale_px
		else:
			return
		update_camera()
		changed()
