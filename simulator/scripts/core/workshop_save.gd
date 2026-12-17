extends RefCounted
## One player profile beside independent table slots. Reads are side-effect
## free on disk, including recovery from a damaged primary or backup.
const Session := preload("res://scripts/construction/session.gd")
const Profile := preload("res://scripts/construction/player_profile.gd")
const Starter := preload("res://scripts/core/starter_save.gd")
const Route := preload("res://scripts/railway/starter_route.gd")
const NAME_LIMIT := 24
const MAX_BYTES := 1_048_576
enum Kind { PLAYER, V2, TABLE }

static func profile_path(path: String) -> String:
	return path.get_base_dir().path_join("player_profile.json")

static func _valid_path(path: String) -> bool:
	var name := path.get_file().to_lower()
	return not name.is_empty() and not name.ends_with(".bak") and name != "player_profile.json"

static func valid_name(value: Variant) -> bool:
	if not value is String or value.is_empty() or value.length() > NAME_LIMIT or value != value.strip_edges():
		return false
	for i in value.length():
		if value.unicode_at(i) < 32 or value.unicode_at(i) == 127:
			return false
	return true

static func _valid_board(board: Variant) -> bool:
	return board is Dictionary and board.size() == 2 and valid_name(board.get("name")) \
		and typeof(board.get("stamp")) in [TYPE_INT, TYPE_FLOAT] \
		and board.stamp > 0 and board.stamp < 253402300799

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
			# The catalogue header belongs to the slot, never to Session's v3 codec.
			var state := data.duplicate()
			if state.has("board"):
				if not _valid_board(state.board):
					return {"error":"corrupt"}
				state.erase("board")
			error = Session.new(profile).restore(state)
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

static func read_state(path: String, profile: Profile, header := {}) -> Dictionary:
	if not _valid_path(path) or not profile:
		return {"error":"corrupt", "data":{}}
	var slot := _pair(path,Kind.TABLE,profile)
	if slot.data.has("board"):
		header.assign(slot.data.board)
		slot.data.erase("board")
	return {"error":slot.error, "data":slot.data}

# Only the upgrade entry point supplies legacy paths. A new empty table passes
# two empty strings. A failed first table write remains eligible for retry.
static func load_into(path: String, legacy_v2_path: String, legacy_v1_path: String, session: Session, header := {}) -> String:
	if not session or not _valid_path(path) or path in [legacy_v2_path,legacy_v1_path]:
		return "corrupt"
	var player := _pair(profile_path(path),Kind.PLAYER)
	if player.error in ["newer","corrupt"]:
		return player.error
	if player.error != "missing":
		if player.data.grants.is_empty() and session.profile.has_kit():
			session.profile = Profile.new(false)
		session.profile.restore(player.data)
	var warning: String = player.error if player.error in ["backup","backup_bad"] else ""
	var table := read_state(path,session.profile,header)
	if table.error in ["","backup","backup_bad"]:
		if player.error == "missing" or session.restore(table.data):
			return "corrupt"
		return warning if warning else table.error
	if table.error != "missing":
		return table.error
	if legacy_v2_path:
		var old := _pair(legacy_v2_path,Kind.V2)
		if old.error in ["","backup","backup_bad"]:
			session.profile.claim_kit()
			if session.import_v2(old.data):
				return "corrupt"
			return warning if warning else (old.error if old.error else "v2")
		if old.error != "missing":
			return old.error
	if legacy_v1_path and FileAccess.file_exists(legacy_v1_path):
		# The verified grant survives even when there is only an ownership
		# marker or a tray that the player has not finished assembling.
		var route := Route.new()
		route.build()
		var old := Starter.read_state(legacy_v1_path,route,Starter.STOCK.data[0].max_speed_kmh)
		if old.has("newer"):
			return "newer"
		if old.is_empty():
			return "corrupt"
		session.profile.claim_kit()
		if old.get("stage") == Starter.DRIVE:
			if session.import_drive_v1(legacy_v1_path):
				return "corrupt"
			return warning if warning else "v1"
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

static func read_profile(path: String, profile: Profile) -> String:
	var player := _pair(path,Kind.PLAYER)
	if player.error in ["","backup","backup_bad"]:
		profile.restore(player.data)
	return player.error

static func _store_grants(path: String, existing: Dictionary, merged: Profile, profile: Profile) -> bool:
	var grants := JSON.stringify(merged.snapshot(),"",true,true).to_utf8_buffer()
	if not _write(path,grants,existing):
		return false
	profile.restore(merged.snapshot())
	return true

# Confirming a free box is durable even when the player cancels board creation.
static func write_profile(path: String, profile: Profile) -> bool:
	var player := _pair(path,Kind.PLAYER)
	var merged := Profile.new(false)
	if player.error not in ["","missing"] or merged.restore(profile.snapshot()):
		return false
	if player.error == "":
		merged.restore(player.data)
	return _store_grants(path,player,merged,profile)

static func write_state(path: String, data: Dictionary, profile: Profile) -> bool:
	if not _valid_path(path) or not profile or not _plain(data):
		return false
	var player_path := profile_path(path)
	var player := _pair(player_path,Kind.PLAYER)
	if player.error not in ["","missing"]:
		return false
	# A long-lived second session may predate a successful grant in the first.
	var merged := Profile.new(false)
	if merged.restore(profile.snapshot()):
		return false
	if player.error == "":
		merged.restore(player.data)
	var table := _pair(path,Kind.TABLE,merged)
	if table.error not in ["","missing"] or (player.error == "missing" and table.error != "missing"):
		return false
	var bytes := JSON.stringify(data,"",true,true).to_utf8_buffer()
	if bytes.size() > MAX_BYTES:
		return false
	var decoded := _decode(bytes,Kind.TABLE,merged)
	if decoded.error:
		return false
	# Validate both destinations first. A committed table can only depend on
	# grants already on disk. A later table write failure never revokes them.
	if not _store_grants(player_path,player,merged,profile):
		return false
	# A manual save may update recency alone. Keep the previous distinct
	# gameplay snapshot in the backup instead of replacing it with a clone.
	if table.error == "" and table.data.has("board") and decoded.data.has("board"):
		table.data.board.erase("stamp")
		decoded.data.board.erase("stamp")
		if table.data == decoded.data:
			var target := ProjectSettings.globalize_path(path)
			return table.raw == bytes or _replace(_stage(target,bytes),target)
	return _write(path,bytes,table)
