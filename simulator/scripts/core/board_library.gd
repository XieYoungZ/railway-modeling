extends RefCounted
## No mutable index: each board and its backup carry a self-contained heading.
## Scanning never writes, so the legacy files remain usable after a failed import.
const Slot := preload("res://scripts/core/workshop_save.gd")
const Session := preload("res://scripts/construction/session.gd")
const Profile := preload("res://scripts/construction/player_profile.gd")
const MAPLE := preload("res://assets/maple_loop.json")
const Boards := preload("res://scripts/construction/baseboards.gd")
const ORIGINAL := "network.json"
const WRITABLE := ["", "v1", "v2"]

var profile := Profile.new(false)
var profile_error := ""
var _root: String
var _last_stamp := 0.0
var _writable := {}
var _scanned := false
var _legacy_pending := false
var _expect_profile := false

func _init(base_dir := "user://") -> void:
	_root = base_dir

func has_kit() -> bool:
	return profile.has_kit()

func _profile_path() -> String:
	return Slot.profile_path(_root.path_join(ORIGINAL))

func claim_kit() -> bool:
	return _claim(false)

func claim_expansion() -> bool:
	return _claim(true)

func _claim(expansion: bool) -> bool:
	if not _scanned:
		scan()
	if profile_error or (_expect_profile and not FileAccess.file_exists(_profile_path())):
		return false
	if expansion and not has_kit():
		return false
	if profile.claimed() or (has_kit() and not expansion):
		return true
	# Never change displayed inventory until the replacement succeeds.
	var next := Profile.new()
	if expansion:
		next.claim()
	if not Slot.write_profile(_profile_path(),next):
		return false
	_expect_profile = true
	profile.restore(next.snapshot())
	return true

func _entry(path: String, import_old: bool) -> Dictionary:
	var v2 := _root.path_join("workshop.json") if import_old else ""
	var v1 := _root.path_join("starter.cfg") if import_old else ""
	var session := Session.new(profile)
	var header := {}
	var status := profile_error
	if status not in ["corrupt","newer"]:
		status = Slot.load_into(path,v2,v1,session,header)
	if status == "missing":
		return {}
	if status in ["corrupt","newer"]:
		session = null
	var source := path
	if import_old:
		source = v2 if FileAccess.file_exists(v2) or FileAccess.file_exists(v2+".bak") else v1
	if status == "backup" and FileAccess.file_exists(source+".bak"):
		source += ".bak"
	var stamp := float(header.stamp) if header.has("stamp") else float(FileAccess.get_modified_time(source))
	_last_stamp = maxf(_last_stamp,stamp)
	var fallback := "原有沙盘" if path.get_file()==ORIGINAL else "沙盘 "+path.get_basename().right(6)
	var name: String = header.get("name",fallback)
	if status in WRITABLE:
		_writable[path] = name
		if import_old:
			_legacy_pending = true
	return {"path":path, "status":status, "session":session, "name":name, "stamp":stamp}

func scan() -> Array[Dictionary]:
	var boards: Array[Dictionary] = []
	profile = Profile.new(false)
	_writable.clear()
	_scanned = true
	_legacy_pending = false
	var dir := DirAccess.open(_root)
	if not dir:
		profile_error = "corrupt"
		return boards
	var names := {}
	for file in dir.get_files():
		var name := file.trim_suffix(".bak")
		if name == ORIGINAL or (name.begins_with("board_") and name.ends_with(".json") \
				and name.get_basename().is_valid_ascii_identifier()):
			names[name] = true
	profile_error = Slot.read_profile(_profile_path(),profile)
	_expect_profile = profile_error != "missing"
	if profile_error == "missing":
		# A collection may be absent on first launch or while migrating v1/2,
		# never after a v3 table has been successfully saved.
		profile_error = "" if names.is_empty() else "corrupt"
	if not names.has(ORIGINAL) and (dir.file_exists("workshop.json") \
			or dir.file_exists("workshop.json.bak") or dir.file_exists("starter.cfg")):
		var legacy := _entry(_root.path_join(ORIGINAL),true)
		if legacy:
			boards.append(legacy)
	for name in names:
		var board := _entry(_root.path_join(name),false)
		if board:
			boards.append(board)
	boards.sort_custom(func(a: Dictionary,b: Dictionary) -> bool:
		return a.stamp > b.stamp if a.stamp != b.stamp else a.path < b.path)
	return boards

# The example contains only geometry. Use the normal validator and a fresh
# train for both its thumbnail and the editable copy, never a player profile.
func maple_loop() -> Session:
	var session := Session.new(profile)
	session.new_game(true,true)
	var data := session.snapshot()
	data.layout = MAPLE.data
	data.content_revision = Session.BOARD_REVISION
	var centre := Boards.bounds(Boards.cells(data.layout)).get_center()
	data.view.focus = [centre.x,0.0,centre.y]
	data.view["fit_all"] = true
	if session.restore(data) or session.path.routes.size()!=1 or not session.path.routes[0].closed:
		return null
	# The engine starts at the station straddling the east joint.
	if session.place_train(0,379.24,false):
		return null
	return session

func create_board(name: String, kit: bool, creative: bool, maple := false, ground := "maple") -> Dictionary:
	name = name.strip_edges()
	if not Slot.valid_name(name):
		return {"error":"name","path":""}
	var boards := scan()
	if profile_error:
		return {"error":"profile","path":""}
	for board in boards:
		if name.nocasecmp_to(board.name) == 0:
			return {"error":"duplicate","path":""}
	if not creative and not has_kit():
		return {"error":"kit","path":""}
	var session: Session
	if maple:
		if kit or not creative:
			return {"error":"layout","path":""}
		session = maple_loop()
		if not session:
			return {"error":"layout","path":""}
	else:
		session = Session.new(profile)
		session.new_game(not kit,creative)
		if kit:
			session.collect_train()
	if session.set_ground(ground):
		return {"error":"layout","path":""}
	# Paths are random, local IDs. A display name never becomes a filename.
	var id := "%08x%08x%08x" % [randi(),randi(),randi()]
	var path := _root.path_join("board_"+id+".json")
	if FileAccess.file_exists(path) or FileAccess.file_exists(path+".bak") \
			or not _write_board(path,name,session):
		return {"error":"save","path":""}
	_writable[path] = name
	return {"error":"","path":path}

func save_board(path: String, name: String, session: Session) -> bool:
	# A missing or damaged board must not become a new board through autosave.
	if profile_error or _writable.get(path,"") != name or not session or not Slot.valid_name(name):
		return false
	var migrating := _legacy_pending and path == _root.path_join(ORIGINAL)
	# Only the first save of an imported v1/v2 slot may create network.json.
	if migrating:
		if FileAccess.file_exists(path):
			return false
	elif not FileAccess.file_exists(path):
		return false
	if not _write_board(path,name,session):
		return false
	if migrating:
		_legacy_pending = false
	return true

func _write_board(path: String, name: String, session: Session) -> bool:
	if _expect_profile and not FileAccess.file_exists(_profile_path()):
		return false
	var data := session.snapshot()
	var stamp := maxf(Time.get_unix_time_from_system(),_last_stamp+0.001)
	data["board"] = {"name":name, "stamp":stamp}
	if not Slot.write_state(path,data,session.profile):
		return false
	_last_stamp = stamp
	_expect_profile = true
	profile.restore(session.profile.snapshot())
	return true
