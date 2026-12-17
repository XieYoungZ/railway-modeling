extends RefCounted
## One player profile beside independent table slots. Reads are side-effect
## free on disk, including recovery from a damaged primary or backup.
const Session := preload("res://scripts/construction/session.gd")
const Profile := preload("res://scripts/construction/player_profile.gd")
const Starter := preload("res://scripts/core/starter_save.gd")
const Route := preload("res://scripts/railway/starter_route.gd")
const MAX_BYTES := 1_048_576
enum Kind { PLAYER, V2, TABLE }

static func profile_path(path: String) -> String:
	return path.get_base_dir().path_join("player_profile.json")

static func _valid_path(path: String) -> bool:
	var name := path.get_file().to_lower()
	return not name.is_empty() and not name.ends_with(".bak") and name != "player_profile.json"

# Reject values JSON would silently coerce, including cyclic containers.
static func _plain(value: Variant, depth := 0) -> bool:
	if depth > 16:
		return false
	match typeof(value):
		TYPE_DICTIONARY:
			for key in value:
				if not key is String or not _plain(value[key], depth + 1):
					return false
		TYPE_ARRAY:
			for item in value:
				if not _plain(item, depth + 1):
					return false
		TYPE_FLOAT:
			return is_finite(value)
		TYPE_INT:
			return value >= -9_007_199_254_740_991 and value <= 9_007_199_254_740_991
		TYPE_STRING, TYPE_BOOL, TYPE_NIL:
			return true
		_:
			return false
	return true

# Validate through the appropriate codec on disposable state. In particular,
# a v2 backup must never grant the player a second set of parts during a probe.
static func _decode(raw: PackedByteArray, kind: Kind, profile: Profile) -> Dictionary:
	var parser := JSON.new()
	var text := raw.get_string_from_utf8()
	if text.to_utf8_buffer() != raw or parser.parse(text) != OK or not parser.data is Dictionary:
		return {"error":"corrupt"}
	var data: Dictionary = parser.data
	if not _plain(data):
		return {"error":"corrupt"}
	var error: String
	if kind == Kind.PLAYER:
		error = Profile.new().restore(data)
	else:
		var schema: Variant = data.get("schema")
		var track: Variant = data.get("track_schema")
		var expected := 2 if kind == Kind.V2 else 3
		if typeof(schema) not in [TYPE_INT, TYPE_FLOAT]:
			return {"error":"corrupt"}
		if schema > expected:
			return {"error":"newer"}
		if schema != expected or typeof(track) not in [TYPE_INT, TYPE_FLOAT]:
			return {"error":"corrupt"}
		if track > Route.DATA.data.schema_version:
			return {"error":"newer"}
		if track != Route.DATA.data.schema_version or not data.get("content_revision") is String:
			return {"error":"corrupt"}
		if kind == Kind.V2:
			error = Session.new(Profile.new()).import_v2(data)
		elif data.has("owned") or data.has("grants"):
			return {"error":"corrupt"}
		else:
			error = Session.new(profile).restore(data)
	if error in ["newer", "version"]:
		return {"error":"newer"}
	if error:
		return {"error":"corrupt"}
	return {"error":"", "data":data, "raw":raw}

static func _slot(path: String, kind: Kind, profile: Profile) -> Dictionary:
	if path.is_empty() or DirAccess.dir_exists_absolute(ProjectSettings.globalize_path(path)):
		return {"error":"corrupt"}
	if not FileAccess.file_exists(path):
		return {"error":"missing"}
	var file := FileAccess.open(path, FileAccess.READ)
	if not file:
		return {"error":"corrupt"}
	var length := file.get_length()
	var bytes := file.get_buffer(length) if length > 0 and length <= MAX_BYTES else PackedByteArray()
	file.close()
	if bytes.is_empty() or bytes.size() != length:
		return {"error":"corrupt"}
	return _decode(bytes, kind, profile)

static func _pair(path: String, kind: Kind, profile: Profile = null) -> Dictionary:
	var main := _slot(path,kind,profile)
	var backup := _slot(path+".bak",kind,profile)
	if main.error == "":
		if backup.error not in ["","missing"]:
			return {"error":"backup_bad", "data":main.data}
		return {"error":"", "data":main.data, "raw":main.raw, "previous":backup.get("raw",PackedByteArray())}
	if main.error == "newer" or backup.error == "newer":
		return {"error":"newer", "data":{}}
	if backup.error == "":
		return {"error":"backup", "data":backup.data}
	if main.error == "missing" and backup.error == "missing":
		return {"error":"missing", "data":{}}
	return {"error":"corrupt", "data":{}}

static func read_state(path: String, profile: Profile) -> Dictionary:
	if not _valid_path(path) or not profile:
		return {"error":"corrupt", "data":{}}
	var slot := _pair(path,Kind.TABLE,profile)
	return {"error":slot.error, "data":slot.data}

# Only the upgrade entry point supplies legacy paths. A new empty table passes
# two empty strings. A failed first table write remains eligible for retry.
static func load_into(path: String, legacy_v2_path: String, legacy_v1_path: String, session: Session) -> String:
	if not session or not _valid_path(path) or path in [legacy_v2_path,legacy_v1_path]:
		return "corrupt"
	var player := _pair(profile_path(path),Kind.PLAYER)
	if player.error in ["newer","corrupt"]:
		return player.error
	if player.error != "missing":
		session.profile.restore(player.data)
	var warning: String = player.error if player.error in ["backup","backup_bad"] else ""
	var table := read_state(path,session.profile)
	if table.error in ["","backup","backup_bad"]:
		if player.error == "missing" or session.restore(table.data):
			return "corrupt"
		return warning if warning else table.error
	if table.error != "missing":
		return table.error
	if legacy_v2_path:
		var old := _pair(legacy_v2_path,Kind.V2)
		if old.error in ["","backup","backup_bad"]:
			if session.import_v2(old.data):
				return "corrupt"
			return warning if warning else (old.error if old.error else "v2")
		if old.error != "missing":
			return old.error
	if legacy_v1_path and FileAccess.file_exists(legacy_v1_path):
		if not session.import_drive_v1(legacy_v1_path):
			return warning if warning else "v1"
		# A valid, incomplete starter game stays in its own slot.
		var route := Route.new()
		route.build()
		var old := Starter.read_state(legacy_v1_path,route,Starter.STOCK.data[0].max_speed_kmh)
		if old.has("newer"):
			return "newer"
		if old.is_empty() or old.get("stage") == Starter.DRIVE:
			return "corrupt"
	return "corrupt" if warning else "missing"

# Use the destination directory for both stages (including user:// on Web).
# Close all handles before re-reading or renaming, especially on Windows.
static func _stage(path: String, bytes: PackedByteArray) -> String:
	var temp := path + ".tmp." + str(Time.get_ticks_usec())
	if FileAccess.file_exists(temp):
		return ""
	var file := FileAccess.open(temp, FileAccess.WRITE)
	if not file:
		return ""
	var ok := file.store_buffer(bytes)
	file.close()
	if ok and FileAccess.get_file_as_bytes(temp) == bytes:
		return temp
	DirAccess.remove_absolute(temp)
	return ""

static func _replace(temp: String, target: String) -> bool:
	if temp.is_empty():
		return false
	if DirAccess.rename_absolute(temp, target) == OK:
		return true
	DirAccess.remove_absolute(temp)
	return false

static func _write(path: String, bytes: PackedByteArray, existing: Dictionary) -> bool:
	var target := ProjectSettings.globalize_path(path)
	var bak := target+".bak"
	if existing.error == "missing":
		return _replace(_stage(target,bytes),target)
	if existing.raw == bytes:
		return true # Repeated saves do not age out the last distinct backup.
	var temp := _stage(target,bytes)
	if temp.is_empty():
		return false
	if not _replace(_stage(bak,existing.raw),bak):
		DirAccess.remove_absolute(temp)
		return false
	if _replace(temp,target):
		return true
	if not existing.previous.is_empty() and FileAccess.get_file_as_bytes(target) == existing.raw:
		_replace(_stage(bak,existing.previous),bak)
	return false

static func write_state(path: String, data: Dictionary, profile: Profile) -> bool:
	if not _valid_path(path) or not profile or not _plain(data):
		return false
	var player_path := profile_path(path)
	var player := _pair(player_path,Kind.PLAYER)
	if player.error not in ["","missing"]:
		return false
	# A long-lived second session may predate a successful grant in the first.
	var merged := Profile.new()
	if merged.restore(profile.snapshot()):
		return false
	if player.error == "":
		merged.restore(player.data)
	var table := _pair(path,Kind.TABLE,merged)
	if table.error not in ["","missing"] or (player.error == "missing" and table.error != "missing"):
		return false
	var bytes := JSON.stringify(data,"",true,true).to_utf8_buffer()
	if bytes.size() > MAX_BYTES or _decode(bytes,Kind.TABLE,merged).error:
		return false
	# Validate both destinations first. A committed table can only depend on
	# grants already on disk. A later table write failure never revokes them.
	var grants := JSON.stringify(merged.snapshot(),"",true,true).to_utf8_buffer()
	if not _write(player_path,grants,player):
		return false
	if merged.claimed():
		profile.claim()
	return _write(path,bytes,table)
