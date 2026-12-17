extends RefCounted
## One versioned M1-PC slot, at the original collection path. Only a prefix
## of the prescribed order can be laid in this edition of the simulator.
const STOCK := preload("res://assets/stock.json")
const KIT := "M1-PC"
const VERSION := 1
const TRAY := 1
const BUILD := 2
const DRIVE := 3

static func is_persistent() -> bool:
	return not OS.has_feature("web") or OS.is_userfs_persistent()

static func _layout(route: RefCounted, placed: int) -> Dictionary:
	var order := []
	var next := []
	for part in route.parts:
		order.append(part.code)
	for i in placed:
		# -1 leaves the last outlet open until the final piece closes the loop.
		next.append((i+1) % order.size() if i+1 < placed or placed == order.size() else -1)
	return {"kit":KIT, "scale":route.units.denominator, "order":order, "next":next}

static func _valid(state: Dictionary, count: int, max_speed: float) -> bool:
	for key in ["stage","placed","direction"]:
		if typeof(state.get(key)) != TYPE_INT:
			return false
	for key in ["running","muted","n_units","following"]:
		if typeof(state.get(key)) != TYPE_BOOL:
			return false
	for key in ["speed","meters","zoom","yaw","tilt"]:
		if typeof(state.get(key)) not in [TYPE_INT,TYPE_FLOAT] or not is_finite(state[key]):
			return false
	if typeof(state.get("focus")) != TYPE_VECTOR3 or not state.focus.is_finite():
		return false
	if state.direction not in [-1,1] or state.speed < 0 or state.speed > max_speed:
		return false
	if state.zoom < 0.76 or state.zoom > 12 or state.tilt < 0.13 or state.tilt > 1.56:
		return false
	if state.running and state.speed == 0:
		return false
	if state.stage != DRIVE and (state.running or state.following):
		return false
	match state.stage:
		TRAY: return state.placed == 0
		BUILD: return state.placed >= 0 and state.placed < count
		DRIVE: return state.placed == count
		_: return false

static func _newer(config: ConfigFile) -> bool:
	var version = config.get_value("save","version",0)
	return typeof(version) in [TYPE_INT, TYPE_FLOAT] and version > VERSION

static func read_state(path: String, route: RefCounted, max_speed: float) -> Dictionary:
	var config := ConfigFile.new()
	if config.load(path) != OK:
		return {}
	if _newer(config):
		return {"newer":true}
	if not is_same(config.get_value("kits",KIT,false),true):
		return {}
	if not config.has_section("save"):
		return {"legacy":true}
	if not is_same(config.get_value("save","version",0),VERSION):
		return {}
	if not is_same(config.get_value("save","vehicle",""),STOCK.data[0].id):
		return {}
	var state = config.get_value("save","state",{})
	if not state is Dictionary or not _valid(state, route.parts.size(), max_speed):
		return {}
	var layout = config.get_value("save","layout",{})
	if not layout is Dictionary or layout != _layout(route, state.placed):
		return {}
	return state

static func write_state(path: String, route: RefCounted, state: Dictionary) -> bool:
	if not _valid(state, route.parts.size(), STOCK.data[0].max_speed_kmh):
		return false
	var config := ConfigFile.new()
	if FileAccess.file_exists(path):
		var result := config.load(path)
		if result != OK and result != ERR_PARSE_ERROR:
			return false
		if _newer(config):
			return false
		config.clear()
	config.set_value("kits",KIT,true)
	config.set_value("save","version",VERSION)
	config.set_value("save","vehicle",STOCK.data[0].id)
	config.set_value("save","layout",_layout(route, state.placed))
	config.set_value("save","state",state)

	# Write beside the destination. Do not truncate the live slot if the
	# filesystem is full, and never treat a leftover temp file as committed.
	var tmp := ProjectSettings.globalize_path(path+".tmp")
	var text := config.encode_to_text()
	var file := FileAccess.open(tmp,FileAccess.WRITE)
	if file == null:
		return false
	var ok := file.store_string(text)
	file.close()
	if ok and FileAccess.get_file_as_string(tmp) == text:
		if DirAccess.rename_absolute(tmp,ProjectSettings.globalize_path(path)) == OK:
			return true
	DirAccess.remove_absolute(tmp)
	return false
