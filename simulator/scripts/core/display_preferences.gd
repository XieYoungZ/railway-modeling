extends RefCounted
## Device preferences are independent of the player's collection and table saves.
## A display preview changes only the running window. Only confirmed values go to disk.
const PATH := "user://display_settings.json"
const START_SIZE := Vector2i(1200,720)
const WINDOW_SIZES := [
	Vector2i(960,540), Vector2i(1024,576), Vector2i(1024,768), START_SIZE,
	Vector2i(1280,720), Vector2i(1280,800), Vector2i(1366,768), Vector2i(1440,900),
	Vector2i(1600,900), Vector2i(1920,1080), Vector2i(1920,1200),
	Vector2i(2560,1440), Vector2i(2560,1600), Vector2i(3840,2160)
]
var _saved := false
var _previous := {}

func is_web() -> bool:
	return OS.has_feature("web")

func defaults() -> Dictionary:
	return {"light":false, "fullscreen":false, "resolution":START_SIZE,
		"quality":1, "vsync":true, "scale":100}

func _valid(data: Dictionary) -> bool:
	var size: Variant = data.get("resolution")
	return data.get("light") is bool and data.get("fullscreen") is bool and data.get("vsync") is bool \
		and data.get("quality") is int and data.quality in [0,1,2] \
		and data.get("scale") is int and data.scale in [70,85,100] \
		and size is Vector2i and size.x >= 320 and size.x <= 16384 and size.y >= 180 and size.y <= 16384

func load_saved() -> Dictionary:
	_saved = false
	var file := FileAccess.open(PATH,FileAccess.READ)
	if not file or file.get_length() > 4096:
		return defaults()
	var parser := JSON.new()
	if parser.parse(file.get_as_text()) != OK or not parser.data is Dictionary:
		return defaults()
	var data: Dictionary = parser.data
	if data.get("schema") != 1:
		return defaults()
	for key in ["width","height","quality","scale"]:
		var value: Variant = data.get(key)
		if not (value is int or value is float) or not (value >= 0 and value <= 16384 and value == floor(value)):
			return defaults()
		data[key] = int(value)
	data.resolution = Vector2i(data.width,data.height)
	if not _valid(data):
		return defaults()
	_saved = true
	var settings := defaults()
	for key in settings:
		settings[key] = data[key]
	return settings

func save(data: Dictionary) -> bool:
	if not _valid(data):
		return false
	var payload := {"schema":1, "light":data.light, "fullscreen":data.fullscreen,
		"width":data.resolution.x, "height":data.resolution.y, "vsync":data.vsync,
		"quality":data.quality, "scale":data.scale}
	var bytes := JSON.stringify(payload).to_utf8_buffer()
	var dest := ProjectSettings.globalize_path(PATH)
	var temp := dest + ".tmp." + str(Time.get_ticks_usec())
	if FileAccess.file_exists(temp):
		return false
	var file := FileAccess.open(temp,FileAccess.WRITE)
	if not file:
		return false
	var ok := file.store_buffer(bytes)
	file.close()
	if ok and FileAccess.get_file_as_bytes(temp) == bytes and DirAccess.rename_absolute(temp,dest) == OK:
		_saved = true
		return true
	DirAccess.remove_absolute(temp)
	return false

func _fullscreen(window: Window) -> bool:
	return window.mode in [Window.MODE_FULLSCREEN,Window.MODE_EXCLUSIVE_FULLSCREEN]

func capture(window: Window, data: Dictionary) -> Dictionary:
	var state := data.duplicate()
	if not is_web():
		state.fullscreen = _fullscreen(window)
		# Fullscreen uses the native desktop. Keep the last windowed size for returning.
		if not state.fullscreen and window.size.x >= 320 and window.size.y >= 180:
			state.resolution = window.size
	return state

func needs_confirmation(before: Dictionary, after: Dictionary) -> bool:
	return not is_web() and (before.fullscreen != after.fullscreen \
		or (not after.fullscreen and before.resolution != after.resolution))

func _work_area(window: Window) -> Rect2i:
	var area := DisplayServer.screen_get_usable_rect(window.current_screen)
	if area.has_area() and window.mode == Window.MODE_WINDOWED:
		# Decoration extents can lag the mode change by one window-manager event.
		var trim := (window.get_size_with_decorations() - window.size).max(Vector2i.ZERO)
		var offset := window.position - window.get_position_with_decorations()
		area.position += offset.clamp(Vector2i.ZERO,trim)
		area.size -= trim
	return area

func resolutions(window: Window) -> Array[Vector2i]:
	var result: Array[Vector2i] = []
	var bounds := _work_area(window).size
	for size: Vector2i in WINDOW_SIZES:
		if bounds == Vector2i.ZERO or (size.x <= bounds.x and size.y <= bounds.y):
			result.append(size)
	if not _fullscreen(window) and window.size.x >= 320 and window.size.y >= 180 and not result.has(window.size):
		result.append(window.size)
		result.sort()
	if result.is_empty():
		result.append(bounds)
	return result

func apply(window: Window, data: Dictionary) -> void:
	# Honour explicit launch overrides, e.g. a test resolution or a host-sized window.
	var windowed := window.mode == Window.MODE_WINDOWED or DisplayServer.get_name() == "headless"
	if _saved and not is_web() and windowed and window.size == START_SIZE \
			and (data.fullscreen or data.resolution != window.size):
		apply_display(window,data)
		_previous.clear()
	apply_rendering(window,data)

func apply_display(window: Window, data: Dictionary) -> void:
	if is_web() or not _valid(data):
		return
	_previous = {"mode":window.mode, "size":window.size, "position":window.position}
	if data.fullscreen:
		window.mode = Window.MODE_FULLSCREEN
		return
	window.mode = Window.MODE_WINDOWED
	var area := _work_area(window)
	var size: Vector2i = data.resolution
	if area.has_area():
		size = size.min(area.size)
	window.size = size
	if area.has_area():
		window.position = area.get_center() - size / 2

func restore_display(window: Window) -> void:
	if _previous.is_empty():
		return
	window.mode = _previous.mode
	if _previous.mode in [Window.MODE_WINDOWED,Window.MODE_MINIMIZED]:
		window.size = _previous.size
		window.position = _previous.position
	_previous.clear()

func _supersample(window: Window) -> void:
	# Limit extra samples to a 4096 px side and 9 MP area, never below native.
	var size := window.size.max(Vector2i.ONE)
	var limit := minf(4096.0 / maxi(size.x,size.y), sqrt(9437184.0 / size.x / size.y))
	window.scaling_3d_scale = clampf(limit,1.0,1.25)

func apply_rendering(window: Window, data: Dictionary) -> void:
	if not _valid(data):
		return
	var web := is_web()
	var samples := Viewport.MSAA_DISABLED if data.quality == 0 else Viewport.MSAA_4X
	window.msaa_3d = samples
	var atlas: int = [1024,2048,4096][data.quality] if web else [2048,4096,4096][data.quality]
	RenderingServer.directional_shadow_atlas_set_size(atlas,true)
	if web:
		window.scaling_3d_scale = data.scale / 100.0
		return
	var resize := _supersample.bind(window)
	if data.quality == 2:
		if not window.size_changed.is_connected(resize):
			window.size_changed.connect(resize)
		_supersample(window)
	else:
		if window.size_changed.is_connected(resize):
			window.size_changed.disconnect(resize)
		window.scaling_3d_scale = 1.0
	if DisplayServer.get_name() != "headless":
		var target := DisplayServer.VSYNC_ENABLED if data.vsync else DisplayServer.VSYNC_DISABLED
		if DisplayServer.window_get_vsync_mode() != target:
			DisplayServer.window_set_vsync_mode(target)
