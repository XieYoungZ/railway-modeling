extends RefCounted
## One modular layout, one optional R24. History holds layouts;
## driving state, camera, ground and the shared collection are outside edit history.
const Layout := preload("res://scripts/construction/layout.gd")
const Boards := preload("res://scripts/construction/baseboards.gd")
const Clearance := preload("res://scripts/construction/track_clearance.gd")
const Example := preload("res://scripts/construction/network_example.gd")
const Profile := preload("res://scripts/construction/player_profile.gd")
const Legacy := preload("res://scripts/construction/legacy_v2.gd")
const Save := preload("res://scripts/core/starter_save.gd")
const Route := preload("res://scripts/railway/starter_route.gd")
const STOCK := Save.STOCK
# Protective stop for the tabletop controller, independent of traction.
const BRAKE_MPS2 := 6.0
const END_EPS_M := 1e-8
const CONTENT_REVISION := "pp05b-network.1"
const SCENERY_REVISION := "ux07-scenery.1"
const BOARD_REVISION := "bb01-boards.1"
const GROUND_REVISION := "bb02-ground.1"
const GROUNDS := ["maple","grass","desert"]
const MIN_BOARD_ZOOM := 0.035

var profile: Profile
var owned: Dictionary:
	get: return profile.owned
var creative := false
var ground := "maple"
var layout := {}
var train := {}
var view := {}
var path := {} # derived network, plus the active train route
var revision := 0
var past: Array[Dictionary] = []
var future: Array[Dictionary] = []
var _reserved_roots := {}
var _next_track := 1
var _next_prop := 1

func _init(player: Profile = null) -> void:
	profile = player if player != null else Profile.new()

static func _legacy_props(props: Dictionary) -> bool:
	return props.is_empty() or (props.size() == 1 and props.get("bench1") is Dictionary \
		and is_same(props.bench1.get("code"),Layout.BENCH))

func snapshot() -> Dictionary:
	# Use the earliest compatible reader. An older version must identify
	# unsupported content as newer instead of recovering a stale backup.
	var content := CONTENT_REVISION if _legacy_props(layout.get("props",{})) else SCENERY_REVISION
	if layout.has("boards"):
		content = BOARD_REVISION
	var data := {"schema":3,"track_schema":Route.DATA.data.schema_version,"content_revision":content,
		"creative":creative,"layout":layout,"train":train,"view":view}
	if ground != "maple":
		data.content_revision = GROUND_REVISION
		data["ground"] = ground
	return data.duplicate(true)

# Switching surface materials keeps the current build preview valid.
func set_ground(value: String) -> String:
	if value not in GROUNDS:
		return "ground"
	ground = value
	return ""

func new_game(blank := false, unlimited := false) -> void:
	var route := Route.new()
	route.build()
	var error := _from_drive(route,{"meters":0.0,"direction":1,"speed":36.0,"running":false,
		"focus":Vector3.ZERO,"yaw":-0.13,"tilt":0.82,"zoom":1.0,"following":false,
		"muted":false,"n_units":false},blank,unlimited)
	if error:
		push_error("Invalid workshop kit: "+error)

func import_drive_v1(slot: String) -> String:
	var route := Route.new()
	route.build()
	var old := Save.read_state(slot,route,STOCK.data[0].max_speed_kmh)
	if old.get("stage") != Save.DRIVE:
		return "unsupported_v1"
	return _from_drive(route,old)

func _from_drive(route: Route, old: Dictionary, blank := false, unlimited := false) -> String:
	var base := Layout.empty() if blank else Layout.from_kit(route)
	var network := Layout.compile_network(base,owned,unlimited)
	if network.error:
		return network.error
	var a := {} if blank else Layout.anchor(network.routes[0],home_m(route) + old.meters)
	var consist := {"id":"train1","vehicle":"rs1","asset":STOCK.data[0].id,
		"revision":STOCK.data[0].revision,"anchor":a,"meters":old.meters,
		"direction":old.direction,"speed":old.speed,"running":old.running}
	var camera := {"focus":[old.focus.x,old.focus.y,old.focus.z],"yaw":old.yaw,
		"tilt":old.tilt,"zoom":old.zoom,"following":old.following,
		"muted":old.muted,"n_units":old.n_units}
	return _install(base,consist,camera,network,unlimited)

func claimed() -> bool:
	return profile.claimed()

func claim() -> bool:
	if not profile.claim():
		return false
	revision += 1
	return true

func set_creative(value: bool) -> String:
	if creative == value:
		return ""
	if layout.is_empty():
		return "layout"
	if not value:
		for count in Layout.free_counts(layout,owned).values():
			if count < 0:
				return "shortage"
	creative = value
	revision += 1
	return ""

# Reserve roots on installation and commit only. A split retires the root
# until merge, and undo or a discarded branch must not recycle its identity.
func next_track_id() -> String:
	return "rail%04d" % _next_track

func next_prop_id() -> String:
	return "prop%04d" % _next_prop

func _remember_ids() -> void:
	for id in layout.tracks.keys() + layout.props.keys():
		_reserved_roots[id.get_slice(".",0)] = true
	while _reserved_roots.has(next_track_id()):
		_next_track += 1
	while _reserved_roots.has(next_prop_id()):
		_next_prop += 1

static func _valid_train(t: Dictionary, network: Dictionary) -> bool:
	return t.size() == 9 and is_same(t.get("id"),"train1") and is_same(t.get("vehicle"),"rs1") \
		and is_same(t.get("asset"),STOCK.data[0].id) and is_same(t.get("revision"),STOCK.data[0].revision) \
		and Layout.number(t.get("direction")) and absf(t.direction) == 1 and Layout.number(t.get("meters")) \
		and Layout.number(t.get("speed")) and t.speed >= 0 and t.speed <= STOCK.data[0].max_speed_kmh \
		and t.get("running") is bool and (not t.running or t.speed > 0) and t.get("anchor") is Dictionary \
		and ((t.anchor.is_empty() and not t.running) or Layout.valid_anchor(network,t.anchor))

static func _valid_view(v: Dictionary, multi_board := false) -> bool:
	if not (v.get("focus") is Array and v.focus.size() == 3 and v.focus.all(Layout.number)):
		return false
	if v.has("fit_all") and (not multi_board or not v.fit_all is bool):
		return false
	return v.size() == (8 if v.has("fit_all") else 7) and Vector3(v.focus[0],v.focus[1],v.focus[2]).is_finite() \
		and Layout.number(v.get("yaw")) and Layout.number(v.get("tilt")) and v.tilt >= 0.13 \
		and v.tilt <= 1.56 and Layout.number(v.get("zoom")) \
		and v.zoom >= (MIN_BOARD_ZOOM if multi_board else 0.76) and v.zoom <= 12 \
		and v.get("following") is bool and v.get("muted") is bool and v.get("n_units") is bool

func import_v2(raw: Dictionary) -> String:
	var error := Legacy.validate(raw)
	if error:
		return error
	if not raw.get("train") is Dictionary or not raw.get("view") is Dictionary \
			or not raw.train.get("anchor") is Dictionary or not is_same(raw.train.anchor.get("entry"),"A"):
		return "state"
	var base := Layout.from_v2(raw.layout)
	var network := Layout.compile_network(base,raw.owned)
	if network.error:
		return network.error
	error = _install(base,raw.train,raw.view,network,false)
	if not error and raw.owned.has(Layout.BENCH):
		profile.claim()
	return error

func restore(raw: Variant) -> String:
	if not raw is Dictionary or not Layout.number(raw.get("schema")) or raw.schema != 3 \
			or raw.get("content_revision") not in [CONTENT_REVISION,SCENERY_REVISION,BOARD_REVISION,GROUND_REVISION] \
			or not Layout.number(raw.get("track_schema")) or raw.track_schema != Route.DATA.data.schema_version:
		return "version"
	var themed: bool = raw.content_revision == GROUND_REVISION
	if themed:
		if not raw.get("ground") is String or raw.ground == "maple" or raw.ground not in GROUNDS:
			return "ground"
	elif raw.has("ground"):
		return "ground"
	if raw.size() != (8 if themed else 7) or not raw.get("creative") is bool or not raw.get("layout") is Dictionary \
			or not raw.get("view") is Dictionary or not raw.get("train") is Dictionary \
			or not raw.train.get("anchor") is Dictionary:
		return "structure"
	if not themed and raw.layout.has("boards") != (raw.content_revision == BOARD_REVISION):
		return "structure"
	if raw.content_revision == CONTENT_REVISION and raw.layout.get("props") is Dictionary \
			and not _legacy_props(raw.layout.props):
		return "prop"
	var network := Layout.compile_network(raw.layout,owned,raw.creative,raw.train.anchor)
	if network.error:
		return network.error
	return _install(raw.layout,raw.train,raw.view,network,raw.creative,raw.get("ground","maple"))

# Keep the original M1-PC deployment point independent of wheel odometry.
static func home_m(route: Route) -> float:
	return route.straight*0.31

# Signed R24 coupler offsets measured from the model origin. A reversed
# locomotive needs the longer B end on the increasing side of the old route.
static func _fit_error(route: Route, s: float, flipped: bool) -> String:
	if not is_finite(s):
		return "end"
	if route.length < Layout.COUPLER_A_M - Layout.COUPLER_B_M:
		return "short"
	if not route.closed:
		var centre := route.length-s if flipped else s
		if centre+Layout.COUPLER_B_M < -1e-9 or centre+Layout.COUPLER_A_M > route.length+1e-9:
			return "end"
	return ""

static func _bind(network: Dictionary, a: Dictionary, running := false) -> bool:
	if a.is_empty():
		network.route = Route.new()
		network.route.closed = false
		return not running
	if not Layout.valid_anchor(network,a):
		return false
	var route: Route = network.routes[network.by_id[a.piece].component]
	if _fit_error(route,Layout.distance(network,a),false):
		return false
	network.route = route
	return true

func _install(base: Dictionary, t: Dictionary, camera: Dictionary, network: Dictionary,
		unlimited: bool, surface := "maple") -> String:
	if not _valid_train(t,network) or not _valid_view(camera,base.has("boards")) \
			or (camera.following and t.anchor.is_empty()) \
			or not _bind(network,t.anchor,t.running):
		return "state"
	layout = base.duplicate(true)
	train = t.duplicate(true)
	train.direction = int(t.direction)
	view = camera.duplicate(true)
	path = network
	if train.running and at_end():
		train.running = false
	creative = unlimited
	ground = surface
	past.clear()
	future.clear()
	_reserved_roots.clear()
	_next_track = 1
	_next_prop = 1
	_remember_ids()
	revision += 1
	return ""

func on_rails() -> bool:
	return not train.is_empty() and not train.anchor.is_empty()

func can_place_train(component: int, s: float, flipped: bool) -> String:
	if train.is_empty() or component < 0 or component >= path.routes.size():
		return "target"
	if train.running:
		return "moving"
	return _fit_error(path.routes[component],s,flipped)

func place_train(component: int, s: float, flipped: bool) -> String:
	var error := can_place_train(component,s,flipped)
	if error:
		return error
	var a := Layout.anchor(path.routes[component],s)
	if flipped:
		a.entry = Layout.opposite(a.entry)
	var network := Layout.compile_network(layout,owned,creative,a)
	if network.error:
		return network.error
	if flipped:
		# The loop seam may move. Mirror within the selected piece and let
		# anchor() resolve its old entrance to the following piece at zero.
		var part: Dictionary = network.by_id[a.piece]
		a = Layout.anchor(network.routes[part.component],part.start+(part.length-a.offset_m))
	if not _bind(network,a):
		return "end"
	path = network
	train.anchor = a
	train.direction = 1
	train.meters = 0.0
	train.speed = 36.0
	train.running = false
	view.following = false
	revision += 1
	return ""

func collect_train() -> String:
	if train.running:
		return "moving"
	if not on_rails():
		return "target"
	train.anchor = {}
	view.following = false
	_bind(path,{})
	revision += 1
	return ""

func position_m() -> float:
	return Layout.distance(path,train.anchor) if on_rails() else 0.0

# The compiled route always points towards the locomotive's A end.
# Measure from the leading coupler, including after a flipped placement.
func remaining_m() -> float:
	if not on_rails() or path.route.closed:
		return INF
	var s := position_m()
	if train.direction > 0:
		return maxf(0.0,path.route.length-Layout.COUPLER_A_M-s)
	return maxf(0.0,s+Layout.COUPLER_B_M)

func at_end() -> bool:
	return remaining_m() <= END_EPS_M

func actual_speed_kmh() -> float:
	if not on_rails() or not train.running:
		return 0.0
	var d := remaining_m()
	if d <= END_EPS_M:
		return 0.0
	return minf(train.speed,sqrt(2.0*BRAKE_MPS2*d)*3.6)

func tick(seconds: float) -> void:
	if not on_rails() or not train.running or not is_finite(seconds) or seconds <= 0:
		return
	var speed: float = train.speed / 3.6
	if speed <= 0:
		train.running = false
		return
	var travel := speed*seconds
	if not path.route.closed:
		var d := remaining_m()
		var cruise := maxf(0.0,d-speed*speed/(2.0*BRAKE_MPS2))
		if travel > cruise:
			# Split the step exactly at the start of braking. The remaining
			# distance determines the safe speed even on a mid-stop reload.
			var braking_time := seconds-cruise/speed
			var entry_speed := minf(speed,sqrt(2.0*BRAKE_MPS2*d))
			var exit_speed := maxf(0.0,entry_speed-BRAKE_MPS2*braking_time)
			travel = d-exit_speed*exit_speed/(2.0*BRAKE_MPS2)
		if d-travel <= END_EPS_M:
			travel = d
			train.running = false
	var delta_m: float = train.direction * travel
	if is_finite(train.meters + delta_m):
		train.meters += delta_m
		train.anchor = Layout.anchor(path.route,position_m()+delta_m)

# Equal length exchange is just one edit on a graph. Relink both external
# ends even when a neighbour is reversed or the span is at a dead end.
static func _replace(candidate: Dictionary, id: String, split: bool) -> String:
	var tracks: Dictionary = candidate.tracks
	if not tracks.has(id):
		return "target"
	var root := id if split else id.left(-2)
	var a := root+".a"
	var b := root+".b"
	if split:
		if tracks[id].code != Layout.LONG:
			return "target"
		if tracks.has(a) or tracks.has(b):
			return "id"
		var second: Dictionary = tracks[root].duplicate()
		var step := Route.local_pose(Route.DATA.data.pieces[Layout.SHORT].length_m,0)
		var end := Layout.pose(second) * step
		second.code = Layout.SHORT
		second.x = end.origin.x
		second.z = end.origin.z
		tracks[a] = tracks[root]
		tracks[a].code = Layout.SHORT
		tracks[b] = second
		tracks.erase(root)
		candidate.links.append([a,"B",b,"A"])
	else:
		if id not in [a,b] or not tracks.has(a) or not tracks.has(b) or tracks.has(root) \
				or tracks[a].code != Layout.SHORT or tracks[b].code != Layout.SHORT:
			return "target"
		var seam := [a,"B",b,"A"]
		if not candidate.links.has(seam):
			seam = [b,"A",a,"B"]
		if not candidate.links.has(seam):
			return "target"
		candidate.links.erase(seam)
		tracks[root] = tracks[a]
		tracks[root].code = Layout.LONG
		tracks.erase(a)
		tracks.erase(b)
	for link in candidate.links:
		for i in [0,2]:
			if split and link[i] == root:
				link[i] = a if link[i+1] == "A" else b
			elif not split and link[i] in [a,b]:
				link[i] = root
	return ""

func _check(candidate: Dictionary) -> Dictionary:
	var network := Layout.compile_network(candidate,owned,creative,train.anchor)
	if network.error:
		return network
	if on_rails():
		var touched: Array = layout.tracks.keys().filter(func(id): return layout.tracks[id] != candidate.tracks.get(id))
		if Layout.occupied(path,train.anchor,touched):
			return {"error":"occupied"}
	if not _bind(network,train.anchor,train.running):
		return {"error":"park"}
	# History cannot open the loop under a deployed train, even at rest.
	if path.route.closed and not network.route.closed:
		return {"error":"park"}
	return network

# A move replaces both original connections as one transaction. The network
# compiler checks the actual endpoints, tangents and port availability.
static func _place(candidate: Dictionary, intent: Dictionary) -> String:
	var id: String = intent.id
	var moving: bool = intent.action == "move"
	if candidate.tracks.has(id) != moving or not intent.get("piece") is Dictionary:
		return "target"
	if moving and not is_same(intent.piece.get("code"),candidate.tracks[id].code):
		return "target"
	var links: Variant = intent.get("links",[])
	if not links is Array or links.size() > 2:
		return "connection"
	for edge in links:
		if not edge is Array or edge.size() != 4 or is_same(edge[0],id) == is_same(edge[2],id):
			return "connection"
	if moving:
		candidate.links = candidate.links.filter(func(edge): return edge[0] != id and edge[2] != id)
	candidate.tracks[id] = intent.piece.duplicate()
	for edge in links:
		candidate.links.append(edge.duplicate())
	return ""

# Placement commands carry solved world poses and explicit connections.
# Cursor projection and snap candidate choice belong to the construction UI.
func _plan(intent: Variant, preview_only := false) -> Dictionary:
	if layout.is_empty() or not intent is Dictionary or not intent.get("action") is String:
		return {"error":"intent"}
	var candidate := layout.duplicate(true)
	var id: Variant = intent.get("id")
	if intent.action in ["split","merge","place","move","remove","place_prop","move_prop","remove_prop"] \
			and not Layout.valid_id(id):
		return {"error":"target"}
	if on_rails() and intent.action in ["place","move","remove","clear","kit","example","disconnect"]:
		return {"error":"park"}
	match intent.action:
		"add_board","remove_board":
			if not intent.get("cell") is Vector2i:
				return {"error":"board_target"}
			var failure := Boards.change(candidate,intent.cell,intent.action == "add_board")
			if failure:
				return {"error":failure}
		"split","merge":
			var failure := _replace(candidate,id,intent.action == "split")
			if failure:
				return {"error":failure}
		"place","move":
			var failure := _place(candidate,intent)
			if failure:
				return {"error":failure}
		"remove":
			if not candidate.tracks.erase(id):
				return {"error":"target"}
			candidate.links = candidate.links.filter(func(edge): return edge[0] != id and edge[2] != id)
		"connect","disconnect":
			var link: Variant = intent.get("link")
			if not link is Array or link.size() != 4:
				return {"error":"connection"}
			if intent.action == "connect":
				candidate.links.append(link.duplicate(true))
			else:
				var opposite := [link[2],link[3],link[0],link[1]]
				if not candidate.links.has(link) and not candidate.links.has(opposite):
					return {"error":"connection"}
				candidate.links.erase(link if candidate.links.has(link) else opposite)
		"clear":
			candidate = Layout.empty()
		"example":
			candidate = Example.build()
		"kit":
			var route := Route.new()
			route.build()
			candidate = Layout.from_kit(route)
		"place_prop","move_prop":
			var moving: bool = intent.action == "move_prop"
			if candidate.props.has(id) != moving or candidate.tracks.has(id) or not intent.get("piece") is Dictionary:
				return {"error":"target"}
			if moving and not is_same(intent.piece.get("code"),candidate.props[id].code):
				return {"error":"target"}
			candidate.props[id] = intent.piece.duplicate()
			# A creative prop ghost changes no rails, train or limited stock.
			# Recheck the complete candidate on commit, history and load.
			if preview_only and creative:
				var why := Layout.prop_error(id,intent.piece,path.by_id,path.prop_bins,false,path.boards)
				return {"error":why} if why else {"error":"","candidate":candidate}
		"remove_prop":
			if not candidate.props.erase(id):
				return {"error":"target"}
		"bench":
			var p: Variant = intent.get("pose")
			if not p is Dictionary:
				return {"error":"prop"}
			candidate.props["bench1"] = {"code":Layout.BENCH,"x":p.get("x"),"z":p.get("z"),"yaw":p.get("yaw")}
		"remove_bench":
			if not candidate.props.erase("bench1"):
				return {"error":"target"}
		_:
			return {"error":"intent"}
	# Whole-layout recipes replace the contents, never the table beneath them.
	if intent.action in ["clear","example","kit"] and layout.has("boards"):
		candidate["boards"] = layout.boards.duplicate(true)
	var network := _check(candidate)
	if intent.action == "remove_board" and network.error in ["pose","bounds","prop"]:
		return {"error":"board_occupied"}
	if network.error:
		return network
	if intent.action in ["place","move"] and Clearance.conflicts(network,id):
		return {"error":"overlap"}
	return {"error":"","candidate":candidate,"path":network}

func preview(intent: Variant) -> Dictionary:
	var plan := _plan(intent,true)
	if plan.error:
		return plan
	var request := {"error":"","revision":revision,"intent":intent.duplicate(true),"ghost":plan.candidate}
	if intent.action in ["place","move"]:
		var component: int = plan.path.by_id[intent.id].component
		request["closed"] = plan.path.routes[component].closed
	return request

func _accept_edit(candidate: Dictionary, network: Dictionary) -> void:
	layout = candidate
	path = network
	# Removing the last extension must leave a readable legacy camera state.
	if not layout.has("boards"):
		view.erase("fit_all")
		view.zoom = maxf(view.zoom,0.76)
	revision += 1

func commit(request: Variant) -> String:
	if not request is Dictionary or not Layout.number(request.get("revision")) \
			or request.revision != revision or not request.get("intent") is Dictionary:
		return "stale"
	# Recompute with the live coupler positions. Ghost geometry is presentation only.
	var plan := _plan(request.intent)
	if plan.error:
		return plan.error
	past.append(layout)
	future.clear()
	_accept_edit(plan.candidate,plan.path)
	_remember_ids()
	return ""

func history(redo := false) -> String:
	var source := future if redo else past
	var destination := past if redo else future
	if source.is_empty():
		return "empty"
	var loop := _check(source.back())
	if loop.error:
		return loop.error
	destination.append(layout)
	_accept_edit(source.pop_back(),loop)
	return ""
