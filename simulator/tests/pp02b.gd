extends Node
## PP02b runs in a separate export. Only the engine restarts, once, to switch backend.
const VERSION := "0.2.1-pp02b.1"
const Starter := preload("res://scenes/starter.tscn")
const Shots := preload("res://tests/photo_camera.gd")
const LightStudy := preload("res://tests/photo_look.gd")
const Stats := preload("res://tests/pp02b_metrics.gd")
const Report := preload("res://tests/pp02b_report.gd")
const TestPanel := preload("res://tests/pp02b_panel.gd")
const REPORTS := "user://reports"
const VIEWS := ["ride", "curve", "low"]
const LABELS := {"ride":"跟车", "curve":"弯道", "low":"贴轨", "detail":"驾驶室"}
const PREVIEW := ["curve","low","detail"]
const TITLES := {"A":"现行画面", "B":"仅切换 Forward+", "C":"摄影 · 景深开", "D":"摄影 · 景深关"}
const COUNT := 240
const WARM := 36
var state := "boot"
var panel := TestPanel.new()
var app
var studio
var smoke := false
var interrupted := false
var data := {}
var backend := {}
var view_index := 0
var dof := true
var summary := ""
var size_at_start := Vector2i.ZERO
var target_m := 0.0
var full := false

func _ready() -> void:
	get_window().content_scale_size = Vector2i(1280,720)
	get_window().content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	get_window().content_scale_aspect = Window.CONTENT_SCALE_ASPECT_EXPAND
	get_window().unresizable = true
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	var args := OS.get_cmdline_user_args()
	smoke = "--smoke" in args
	var resume := ""
	for arg in args:
		if arg.begins_with("--session="):
			resume = arg.trim_prefix("--session=")
	if DisplayServer.get_name() == "headless":
		panel.free()
		if "--verify" in args:
			build_scene()
			LightStudy.new().setup(app)
			var ok: bool = app.motion.model.visible and app.placed == 16 and app.fault < 0
			print("PP02b package verified: ", ok)
			get_tree().quit(0 if ok else 1)
		else:
			get_tree().quit(2)
		return
	add_child(panel)
	panel.start_requested.connect(start)
	panel.folder_requested.connect(open_folder)
	panel.copy_requested.connect(copy)
	panel.view_requested.connect(preview)
	panel.back_requested.connect(show_results)
	panel.next_view_requested.connect(next)
	panel.dof_requested.connect(toggle)
	get_window().size_changed.connect(resized)
	build_scene()
	var writable := DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(REPORTS)) == OK
	await RenderingServer.frame_post_draw
	backend = {"method":RenderingServer.get_current_rendering_method(),
		"driver":RenderingServer.get_current_rendering_driver_name(),
		"gpu":RenderingServer.get_video_adapter_name(), "vendor":RenderingServer.get_video_adapter_vendor(),
		"first_frame_ms":Time.get_ticks_msec(), "restore_ms":-1.0,
		"vsync":DisplayServer.window_get_vsync_mode()}
	if not writable:
		return failure("无法创建本地报告目录，请检查用户目录写入权限。")
	if not resume.is_empty():
		await resume_forward(resume)
		return
	if backend.method != "gl_compatibility":
		return failure("首轮需要 Compatibility。请直接启动测试包。")
	state = "home"
	resized()
	if smoke:
		await snapshot("home")
		start()

func build_scene() -> void:
	app = Starter.instantiate()
	app.save_path = "user://pp02b-slot-%d-%d.cfg" % [OS.get_process_id(), Time.get_ticks_usec()]
	add_child(app)
	app.set_physics_process(false)
	app.set_process_unhandled_input(false)
	app.restoring = true
	app.open_box()
	app.assemble(app.route.parts.size())
	app.hud.visible = false
	target_m = app.route.straight + app.route.radius * .52
	position_train("curve", .5)
	app.camera.fov = 34.0
	app.camera.h_offset = -5.6

func pixels() -> String:
	return "%d × %d" % [get_window().size.x,get_window().size.y]

func refresh_home() -> void:
	if state == "home":
		position_train("curve",.5)
		app.camera.fov = 34.0
		app.camera.h_offset = -5.6

func resized() -> void:
	if state == "home":
		refresh_home.call_deferred()
		panel.home(backend.gpu, pixels(), "仅验证流程，不计成绩" if smoke else "")
	elif state == "run" and size_at_start != get_window().size:
		interrupted = true

func _notification(what: int) -> void:
	if state == "run" and not smoke and what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		interrupted = true

func start() -> void:
	if state != "home":
		return
	full = get_window().mode in [Window.MODE_FULLSCREEN, Window.MODE_EXCLUSIVE_FULLSCREEN]
	var token := str(int(Time.get_unix_time_from_system()*1000))
	data = {"version":VERSION, "session":token, "os":OS.get_name(), "size":pixels(),
		"engine":Engine.get_version_info().string, "smoke":smoke, "status":"partial",
		"renderers":[], "runs":[], "note":"已保存 A。若 Vulkan 启动失败，仍可查看这份部分报告。"}
	if not prepare():
		return
	if not await measure("A"):
		return
	if not save_report():
		return failure("无法写入成绩，请检查磁盘可用空间。")
	state = "restart"
	panel.progress(3,12,"切换渲染器","已完成 A，窗口会自动重开一次。")
	await get_tree().create_timer(.8).timeout
	var args := PackedStringArray(["--rendering-method","forward_plus","--rendering-driver","vulkan","--disable-vsync"])
	if OS.has_feature("editor"):
		args.append_array(["--path", ProjectSettings.globalize_path("res://"),"res://tests/pp02b.tscn"])
	if full:
		args.append("--fullscreen")
	else:
		args.append_array(["--resolution","%dx%d" % [size_at_start.x,size_at_start.y]])
	if smoke:
		args.append_array(["--audio-driver","Dummy"])
	args.append_array(["--","--session="+token])
	if smoke:
		args.append("--smoke")
	OS.set_restart_on_exit(true,args)
	get_tree().quit()

func resume_forward(token: String) -> void:
	if not token.is_valid_int() or token.length() != 13:
		return failure("测试编号无效。请重新打开程序。")
	var parsed = JSON.parse_string(FileAccess.get_file_as_string(REPORTS+"/"+token+".json"))
	if not parsed is Dictionary or parsed.get("session") != token or parsed.get("version") != VERSION \
			or parsed.get("status") != "partial" or parsed.get("smoke") != smoke \
			or not parsed.get("runs") is Array or parsed.runs.size() != 1 or parsed.runs[0].key != "A":
		return failure("无法接续上一轮。请重新打开程序。")
	data = parsed
	if backend.method != "forward_plus" or backend.driver != "vulkan":
		return failure("未启用 Vulkan Forward+。已保留 A 的结果。")
	if pixels() != data.size:
		return failure("两轮分辨率不同，无法比较。请重新开始。")
	if not smoke and not get_window().has_focus():
		panel.progress(3,12,"Forward+ 已就绪","点击窗口，继续测试。")
		await get_window().focus_entered
	if not prepare():
		return
	for key in ["B","C","D"]:
		if key == "C":
			studio = LightStudy.new()
			studio.setup(app)
		if not await measure(key):
			return
		if key != "D":
			data.note = "已记录至 %s，未完成全部摄影测试。" % key
			if not save_report():
				return failure("无法保存中间结果。")
	state = "results"
	data.status = "complete"
	data.note = "仅验证流程，不代表 GPU 性能。" if smoke else ""
	if backend.vsync != DisplayServer.VSYNC_DISABLED or data.renderers[0].vsync != DisplayServer.VSYNC_DISABLED:
		data.note += " 检测到垂直同步，帧率可能受限。"
	if data.renderers[0].gpu != backend.gpu:
		data.note += " 两轮设备名称不同，请确认是否为同一显卡。"
	if not save_report():
		return failure("报告写入失败。可复制本次摘要。")
	show_results()
	if smoke:
		await snapshot("results")
		preview()
		await snapshot("on")
		toggle()
		await snapshot("off")
		next()
		await snapshot("low")
		print("PP02b smoke complete ", data.session)
		get_tree().quit()

func prepare() -> bool:
	state = "run"
	size_at_start = get_window().size
	if app.placed != 16 or not app.motion.model.visible or app.fault >= 0:
		failure("M1-PC 组装失败。")
		return false
	# Round-trip a test-only save through the real starter loader.
	app.restoring = false
	if not app.save_now():
		failure("测试存档写入失败。")
		return false
	var expected: float = app.motion.meters
	app.motion.meters = -1.0
	app.restoring = true
	var t := Time.get_ticks_usec()
	app.restore()
	backend.restore_ms = (Time.get_ticks_usec()-t)/1000.0
	if not is_equal_approx(expected,app.motion.meters) or not app.saved or app.placed != 16:
		failure("测试存档复原不一致。")
		return false
	DirAccess.remove_absolute(ProjectSettings.globalize_path(app.save_path))
	data.renderers.append(backend)
	return true

func position_train(view: String, progress: float) -> void:
	app.motion.meters = target_m - app.initial_m + (progress - .5) * 24.0
	app.motion.roll()
	app.solver.place(app.initial_m + app.motion.meters)
	if view == "ride" and app.following:
		app.update_camera()
	else:
		Shots.frame(app,view)

func measure(key: String) -> bool:
	var count := 3 if smoke else COUNT
	var warm := 2 if smoke else WARM
	var all := PackedInt64Array()
	var details := []
	var max_mib := 0.0
	for i in VIEWS.size():
		var view: String = VIEWS[i]
		panel.progress(data.runs.size()*3+i+1,12,key+"   "+TITLES[key],
			"%s   /   %s   /   %s" % [LABELS[view],pixels(),"流程检查" if smoke else "测量中，请保持前台"])
		position_train(view,0)
		if studio:
			studio.light_view(view,key=="C")
		for f in warm:
			position_train(view,float(f)/warm)
			await RenderingServer.frame_post_draw
		var intervals := PackedInt64Array()
		intervals.resize(count)
		var last := Time.get_ticks_usec()
		for f in count:
			if interrupted or (not smoke and not get_window().has_focus()):
				failure("窗口失去焦点或尺寸改变，本轮中止。请重开后保持前台。")
				return false
			position_train(view,float(f)/(count-1))
			await RenderingServer.frame_post_draw
			var now := Time.get_ticks_usec()
			intervals[f] = now-last
			last = now
		var mib := RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_VIDEO_MEM_USED) / 1048576.0
		max_mib = maxf(max_mib,mib)
		details.append({"name":view,"metrics":Stats.summarize(intervals),"mib":mib})
		all.append_array(intervals)
	data.runs.append({"key":key,"metrics":Stats.summarize(all),"views":details,"mib":max_mib})
	print("PP02b ",key," frames=",all.size())
	return true

func save_report() -> bool:
	summary = Report.summary(data)
	for ext in ["json","txt"]:
		var path: String = REPORTS+"/"+data.session+"."+ext
		var f := FileAccess.open(path,FileAccess.WRITE)
		if not f:
			return false
		var content := JSON.stringify(data,"\t") if ext=="json" else summary
		if not f.store_string(content):
			return false
		f.close()
		if FileAccess.get_file_as_string(path) != content:
			return false
	return true

func failure(reason: String) -> void:
	state = "error"
	if not data.is_empty():
		data.status = "interrupted"
		data.note = reason
		save_report()
	panel.results(backend.gpu, pixels(), Report.rows(data) if data.has("runs") else [], reason, false)
	if smoke:
		push_error(reason)
		get_tree().quit(1)

func show_results() -> void:
	state = "results"
	panel.results(backend.gpu,pixels(),Report.rows(data),data.note,true)

func open_folder() -> void:
	if OS.shell_open(ProjectSettings.globalize_path(REPORTS)) != OK:
		panel.toast("打开失败。请查看用户数据目录下的 reports 文件夹。")

func copy() -> void:
	if not summary.is_empty():
		DisplayServer.clipboard_set(summary)
		panel.toast("已复制本机测试摘要。")
	else:
		panel.toast("暂无成绩。")

func preview() -> void:
	if not studio or state not in ["results","preview"]:
		return
	state = "preview"
	var view: String = PREVIEW[view_index]
	position_train(view,.5)
	studio.light_view(view,dof)
	panel.preview(LABELS[view],dof)

func next() -> void:
	view_index = (view_index+1)%PREVIEW.size()
	preview()

func toggle() -> void:
	dof = not dof
	preview()

func _unhandled_key_input(event: InputEvent) -> void:
	if not event.is_pressed() or event.is_echo():
		return
	match event.keycode:
		KEY_F11:
			if state=="home":
				get_window().mode = Window.MODE_WINDOWED if get_window().mode==Window.MODE_FULLSCREEN else Window.MODE_FULLSCREEN
		KEY_ENTER:
			if state=="home":
				start()
		KEY_ESCAPE:
			if state=="preview":
				show_results()
			else:
				OS.set_restart_on_exit(false)
				get_tree().quit()
		KEY_D:
			if state=="preview":
				toggle()
		KEY_RIGHT:
			if state=="preview":
				next()

func snapshot(label: String) -> void:
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("user://smoke-"+label+".png")
