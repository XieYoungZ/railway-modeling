extends RefCounted
## Rigid sectional track. End A is local x=0. End B is at the end of the arc.
## World coordinates are prototype metres. Stored links are undirected port pairs.
const Route := preload("res://scripts/railway/starter_route.gd")
# FL06 measurements at the two R24 coupling markers, relative to the model origin.
const COUPLER_A_M := 8.302625
const COUPLER_B_M := -8.455025
const BENCH := "test.bench"
const BENCH_LENGTH := 2.4
const BENCH_WIDTH := 0.9
const BENCH_CLEARANCE := 3.4
const SHORT := "S124PC"
const LONG := "S248PC"
const CURVE := "R315-45PC"
const EPS_M := 0.0005
const EPS_RAD := 0.00001
# Only the PP05 legacy reader and the starter grant use these slots.
const SLOTS := [LONG,LONG,"S124C","S62FPC",CURVE,CURVE,CURVE,CURVE,
	"S62PC",SHORT,LONG,LONG,CURVE,CURVE,CURVE,CURVE]

static func number(n: Variant) -> bool:
	return typeof(n) in [TYPE_INT,TYPE_FLOAT] and is_finite(n)

static func empty() -> Dictionary:
	return {"tracks":{}, "links":[], "props":{}}

static func from_kit(route: Route) -> Dictionary:
	var layout := empty()
	for i in route.parts.size():
		var p := route.parts[i]
		var id := "p%02d" % i
		layout.tracks[id] = {"code":p.code, "x":p.pose.origin.x, "z":p.pose.origin.z,
			"yaw":p.pose.basis.get_euler().y}
		if i+1 < route.parts.size() or route.closed:
			layout.links.append([id,"B","p%02d" % ((i+1) % route.parts.size()),"A"])
	return layout

# Called only after validating the old contract. Never infer a new connection
# from two pieces merely sharing coordinates.
static func from_v2(old: Dictionary) -> Dictionary:
	var layout := empty()
	layout.props = old.props.duplicate(true)
	for id in old.tracks:
		var p: Dictionary = old.tracks[id].duplicate()
		layout.links.append([id,"B",p.next_id,"A"])
		p.erase("next_id")
		layout.tracks[id] = p
	return layout

static func stock(expanded: bool) -> Dictionary:
	var counts := {}
	for code in SLOTS:
		counts[code] = counts.get(code,0) + 1
	if expanded:
		counts[SHORT] += 2
		counts[BENCH] = 1
	return counts

static func free_counts(layout: Dictionary, owned: Dictionary) -> Dictionary:
	var left := owned.duplicate()
	for item in layout.tracks.values() + layout.props.values():
		left[item.code] = left.get(item.code, 0) - 1
	return left

static func _on_board(p: Dictionary) -> bool:
	return number(p.get("x")) and number(p.get("z")) and number(p.get("yaw")) \
		and absf(p.x) <= 121 and absf(p.z) <= 66 and Vector2(p.yaw,0).is_finite()

static func pose(p: Dictionary) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, p.yaw), Vector3(p.x, 0, p.z))

static func _inside(point: Vector3) -> bool:
	return absf(point.x) <= 121 + EPS_M and absf(point.z) <= 66 + EPS_M

# Check the two ballast edges, including the extrema inside a bend. The
# rerailer ramps and feeder socket protrude beyond this 4 m strip.
static func _fits(part: Dictionary) -> bool:
	var origin: Transform3D = part.pose
	var distances := [0.0, part.length]
	if part.radius:
		var yaw := origin.basis.get_euler().y
		var step := PI/2
		var angle := (floorf(yaw/step)+1)*step-yaw
		while angle*part.radius < part.length:
			distances.append(angle*part.radius)
			angle += step
	for d in distances:
		var frame := origin * Route.local_pose(d,part.radius)
		if not _inside(frame.origin + frame.basis.z*2) or not _inside(frame.origin - frame.basis.z*2):
			return false
	if part.info.role == "rerailer":
		for dx in [-3.9,3.9]:
			for z in [-5.5,5.5]:
				if not _inside(origin * Vector3(part.length/2+dx,0,z)):
					return false
	elif part.info.role == "feeder":
		for dx in [-0.295,0.295]:
			if not _inside(origin * Vector3(part.length/2+dx,0,4.625)):
				return false
	return true

static func rail_distance(point: Vector3, part: Dictionary) -> float:
	var local: Vector3 = part.pose.inverse()*point
	var r: float = part.radius
	if not r:
		return Vector2(local.x-clampf(local.x,0,part.length),local.z).length()
	# In the rigid piece frame the circle centre is (0, -r).
	var angle := atan2(local.x,local.z+r)
	if angle >= 0 and angle*r <= part.length:
		return absf(Vector2(local.x,local.z+r).length()-r)
	return minf(local.length(),local.distance_to(Route.local_pose(part.length,r).origin))

static func bench_error(p: Dictionary, parts: Dictionary) -> String:
	if not _on_board(p):
		return "prop"
	var c := absf(cos(p.yaw))
	var s := absf(sin(p.yaw))
	if absf(p.x) + (c*BENCH_LENGTH+s*BENCH_WIDTH)/2 > 121 \
			or absf(p.z) + (s*BENCH_LENGTH+c*BENCH_WIDTH)/2 > 66:
		return "prop"
	# Half the bench diagonal plus R24's measured sweep, with a margin.
	var centre := Vector3(p.x,0,p.z)
	for part in parts.values():
		if rail_distance(centre,part) < BENCH_CLEARANCE - 0.00001:
			return "clearance"
	return ""

static func valid_id(id: Variant) -> bool:
	return id is String and not id.is_empty() and id.length() <= 128 and id == id.strip_edges()

static func _part(id: String, p: Variant) -> Dictionary:
	if not p is Dictionary or p.size() != 4 or not p.get("code") is String \
			or not Route.DATA.data.pieces.has(p.code):
		return {"error":"asset"}
	if not _on_board(p) or absf(p.yaw) > PI+EPS_RAD:
		return {"error":"pose"}
	var info: Dictionary = Route.DATA.data.pieces[p.code]
	var r: float = info.radius_m if info.kind == "curve" else 0.0
	var span: float = r*deg_to_rad(info.angle_deg) if r else info.length_m
	var frame := pose(p)
	var part := {"id":id, "code":p.code, "info":info, "pose":frame, "radius":r,
		"length":span, "tip":frame*Route.local_pose(span,r)}
	return part if _fits(part) else {"error":"bounds"}

# The current catalogue is planar and single-gauge. Each port has an outward
# tangent. Two A or two B ends can mate just as well as an A and a B.
static func outward(part: Dictionary, end: String) -> Transform3D:
	return part.tip if end == "B" else part.pose.rotated_local(Vector3.UP,PI)

static func joint_fits(a: Transform3D, b: Transform3D) -> bool:
	return a.origin.distance_to(b.origin) <= EPS_M and a.basis.x.angle_to(-b.basis.x) <= EPS_RAD

static func _connect(link: Variant, parts: Dictionary, mates: Dictionary) -> String:
	if not link is Array or link.size() != 4 or not link[0] is String or not link[2] is String \
			or not link[1] is String or not link[3] is String or link[0] == link[2]:
		return "connection"
	var ports: Array[Transform3D] = []
	for i in [0,2]:
		var id: String = link[i]
		var end: String = link[i+1]
		if not parts.has(id) or end not in ["A","B"] or mates[id].has(end):
			return "connection"
		ports.append(outward(parts[id],end))
	if not joint_fits(ports[0],ports[1]):
		return "joint"
	mates[link[0]][link[1]] = [link[2],link[3]]
	mates[link[2]][link[3]] = [link[0],link[1]]
	return ""

# Every validated piece has exactly one internal A-B path. Walk from free
# ends first, then from the smallest remaining ID of each closed component.
# A reverse traversal changes the sign of curvature, never the physical mesh.
static func _walk(first: Array, parts: Dictionary, mates: Dictionary) -> Route:
	var route := Route.new()
	var port := first
	while true:
		var id: String = port[0]
		var part: Dictionary = parts[id].duplicate()
		part.entry = port[1]
		part.start = route.length
		if part.entry == "B":
			part.pose = part.tip.rotated_local(Vector3.UP,PI)
			part.radius = -part.radius
		route.parts.append(part)
		route.length += part.length
		route.counts[part.code] = route.counts.get(part.code,0)+1
		if part.radius:
			route.radius = maxf(route.radius,absf(part.radius))
		else:
			route.straight += part.length/2
		port = mates[id].get("B" if part.entry == "A" else "A",[])
		if port.is_empty() or port == first:
			route.closed = not port.is_empty()
			break
	return route

static func opposite(entry: String) -> String:
	return "B" if entry == "A" else "A"

static func compile_network(layout: Dictionary, owned: Dictionary, creative := false, facing := {}) -> Dictionary:
	if layout.size() != 3 or not layout.get("tracks") is Dictionary \
			or not layout.get("links") is Array or not layout.get("props") is Dictionary:
		return {"error":"layout"}
	var ids: Array = layout.tracks.keys()
	if not ids.all(valid_id) or layout.links.size() > ids.size():
		return {"error":"connection"}
	ids.sort()
	var parts := {}
	var mates := {}
	var counts := {}
	var total := 0.0
	for id in ids:
		var p := _part(id,layout.tracks[id])
		if p.has("error"):
			return p
		parts[id] = p
		mates[id] = {}
		counts[p.code] = counts.get(p.code,0)+1
		total += p.length
	for link in layout.links:
		var problem := _connect(link,parts,mates)
		if problem:
			return {"error":problem}
	for key in layout.props:
		var prop: Variant = layout.props[key]
		if not is_same(key,"bench1") or not prop is Dictionary or prop.size() != 4 or not is_same(prop.get("code"),BENCH):
			return {"error":"prop"}
		var why := bench_error(prop,parts)
		if why:
			return {"error":why}
	if not creative:
		for code in owned:
			if not code is String or not number(owned[code]) or owned[code] < 0 or floorf(owned[code]) != owned[code]:
				return {"error":"inventory"}
		var left := free_counts(layout,owned)
		for code in left:
			if left[code] < 0:
				return {"error":"shortage","code":code,"missing":-left[code]}

	var openings := []
	var seeds := []
	for id in ids:
		for end in ["A","B"]:
			if not mates[id].has(end):
				openings.append([id,end])
		seeds.append([id,"A"])
	var routes: Array[Route] = []
	for port in openings + seeds:
		if parts[port[0]].has("component"):
			continue
		var route := _walk(port,parts,mates)
		# An anchor's entry defines the front of the locomotive. Reverse a
		# line from its other free port, or a loop from the same first piece.
		if not facing.is_empty():
			for p in route.parts:
				if is_same(p.id,facing.get("piece")) and is_same(facing.get("entry"),opposite(p.entry)):
					var first: Dictionary = route.parts[0] if route.closed else route.parts.back()
					route = _walk([first.id,opposite(first.entry)],parts,mates)
					break
		for p in route.parts:
			var canonical: Dictionary = parts[p.id]
			canonical.component = routes.size()
			canonical.start = p.start
			canonical.entry = p.entry
		routes.append(route)
	return {"error":"", "by_id":parts, "mates":mates, "routes":routes, "counts":counts,
		"length":total, "open_ports":openings}

static func anchor(route: Route, s: float) -> Dictionary:
	if route.parts.is_empty() or not is_finite(s):
		return {}
	var d := fposmod(s,route.length) if route.closed else clampf(s,0,route.length)
	for i in range(route.parts.size()-1,-1,-1):
		var p := route.parts[i]
		if d >= p.start:
			var offset: float = d-p.start
			# Roundoff at a joint can produce a full-length offset. Store the
			# next entry at zero, except for the free end of an open line.
			if offset >= p.length or d == route.length:
				if i+1 < route.parts.size() or route.closed:
					p = route.parts[(i+1)%route.parts.size()]
					offset = 0.0
				else:
					offset = p.length
			return {"piece":p.id,"entry":p.entry,"offset_m":offset}
	return {}

static func valid_anchor(path: Dictionary, a: Dictionary) -> bool:
	if a.size() != 3 or not a.get("piece") is String or not number(a.get("offset_m")):
		return false
	var part: Variant = path.by_id.get(a.piece)
	if part == null or not is_same(a.get("entry"),part.entry) or a.offset_m < 0:
		return false
	var route: Route = path.routes[part.component]
	return a.offset_m < part.length or (not route.closed and route.parts.back().id == a.piece and a.offset_m == part.length)

static func distance(path: Dictionary, a: Dictionary) -> float:
	return path.by_id[a.piece].start + a.offset_m

static func occupied(path: Dictionary, a: Dictionary, ids: Array) -> bool:
	if a.is_empty():
		return false
	var s := distance(path,a)
	var index: int = path.by_id[a.piece].component
	var route: Route = path.routes[index]
	for id in ids:
		var part: Dictionary = path.by_id[id]
		if part.component != index:
			continue
		var centre: float = part.start + part.length/2
		var delta := s-centre
		if route.closed:
			delta = wrapf(delta,-route.length/2,route.length/2)
		if delta + COUPLER_A_M >= -part.length/2 - EPS_M \
				and delta + COUPLER_B_M <= part.length/2 + EPS_M:
			return true
	return false
