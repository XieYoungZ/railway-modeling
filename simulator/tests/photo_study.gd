extends SceneTree
## PP02 / PP04. Run the real starter scene in a separate process per renderer.
## --look=a (current), b (Forward+ only), c (study), d (study without DoF).
const VIEWS := ["curve", "low", "detail", "yard", "ride", "joint"]
var look := ""
var out := ""
var views := PackedStringArray(VIEWS)
var app
var studio
var report := {}
var samples := 0

func _initialize() -> void:
	call_deferred("run")

func fail(reason: String) -> void:
	push_error(reason)
	quit(1)

func run() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--look="):
			look = arg.trim_prefix("--look=")
		elif arg.begins_with("--out="):
			out = ProjectSettings.globalize_path(arg.trim_prefix("--out="))
		elif arg.begins_with("--views="):
			views = arg.trim_prefix("--views=").split(",")
		elif arg.begins_with("--samples="):
			samples = arg.trim_prefix("--samples=").to_int()
			if samples <= 0:
				return fail("--samples expects a positive frame count")
		else:
			return fail("Unknown argument " + arg)
	var method := RenderingServer.get_current_rendering_method()
	if look not in ["a", "b", "c", "d"] or out.is_empty() or not out.is_absolute_path():
		return fail("Use -- --look=a|b|c|d --out=<absolute directory>")
	if views.is_empty():
		return fail("At least one view is required")
	if method != ("gl_compatibility" if look == "a" else "forward_plus") or DisplayServer.get_name() == "headless":
		return fail("Unexpected renderer or no display: " + method)
	if DirAccess.make_dir_recursive_absolute(out) != OK:
		return fail("Cannot create " + out)
	report = {"method": method, "adapter": RenderingServer.get_video_adapter_name(),
		"version": Engine.get_version_info().string, "look": look, "frames": {}}
	print("PP02 ", method, " ", report.adapter, " ", root.size, " look=", look)
	app = load("res://scenes/starter.tscn").instantiate()
	app.save_path = "user://pp02-%d-%d.cfg" % [OS.get_process_id(), Time.get_ticks_usec()]
	root.add_child(app)
	app.set_physics_process(false)
	app.set_process_unhandled_input(false)
	app.restoring = true # Suppress saves, including focus changes during capture.
	app.open_box()
	app.assemble(app.route.parts.size())
	if app.fault >= 0 or not app.motion.model.visible:
		return fail("M1-PC did not assemble")
	app.hud.visible = false
	app.motion.meters = app.route.straight + 0.52 * app.route.radius - app.initial_m
	app.motion.roll()
	app.solver.place(app.initial_m + app.motion.meters)
	await process_frame
	if look in ["c", "d"]:
		studio = load("res://tests/photo_look.gd").new()
		studio.setup(app)
	for view in views:
		if view not in VIEWS:
			return fail("Unknown view " + view)
		preload("res://tests/photo_camera.gd").frame(app, view)
		if studio:
			studio.light_view(view, look == "c")
		await RenderingServer.frame_post_draw
		await RenderingServer.frame_post_draw
		if samples:
			var timing := await measure()
			report.get_or_add("timings", {})[view] = timing
		var capture := root.get_texture().get_image()
		var name := view + "_" + look + ".png"
		if not capture or capture.save_png(out.path_join(name)) != OK:
			return fail("Failed to capture " + name)
		var cam: Camera3D = app.camera
		report.frames[view] = {"size": str(capture.get_size()), "camera": str(cam.get_camera_transform()),
			"projection": str(cam.get_camera_projection()), "train": str(app.motion.model.transform),
			"distance_m": app.initial_m + app.motion.meters, "pieces": app.placed}
		print("PP04 ", name, " ", capture.get_size(), " @ ", Time.get_ticks_msec())
	var log_file := FileAccess.open(out.path_join("study_%s.json" % look), FileAccess.WRITE)
	if not log_file:
		return fail("Cannot write report")
	log_file.store_string(JSON.stringify(report, "\t"))
	log_file.close()
	quit()

# End-of-frame intervals, not GPU timer queries. No image readback or disk I/O
# in the timed section. A zero memory estimate may mean driver data is missing.
func measure() -> Dictionary:
	for i in 12:
		await RenderingServer.frame_post_draw
	var dt := PackedFloat64Array()
	dt.resize(samples)
	var begin := Time.get_ticks_usec()
	for i in samples:
		await RenderingServer.frame_post_draw
		var now := Time.get_ticks_usec()
		dt[i] = (now - begin) / 1000.0
		begin = now
	dt.sort()
	return {"samples": samples, "p50_ms": dt[ceili(.5 * samples) - 1],
		"p95_ms": dt[ceili(.95 * samples) - 1], "p99_ms": dt[ceili(.99 * samples) - 1],
		"estimated_video_bytes": RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_VIDEO_MEM_USED)}
