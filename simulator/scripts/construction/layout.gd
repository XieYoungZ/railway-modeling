extends RefCounted
## Rigid sectional track. End A is local x=0. End B is at the end of the arc.
## World coordinates are prototype metres. Stored links are undirected port pairs.
const Route := preload("res://scripts/railway/starter_route.gd")
const Boards := preload("res://scripts/construction/baseboards.gd")
const Scenery := preload("res://scripts/construction/scenery_catalog.gd")
# FL06 measurements at the two R24 coupling markers, relative to the model origin.
const COUPLER_A_M := 8.302625
const COUPLER_B_M := -8.455025
const BENCH := Scenery.BENCH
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

static func _on_board(p: Dictionary, grid := Boards.ORIGIN) -> bool:
	if not number(p.get("x")) or not number(p.get("z")) or not number(p.get("yaw")) \
			or not Vector2(p.yaw,0).is_finite():
		return false
	# Both edges are inclusive, even if only the negative-side tile exists.
	for cell: Vector2i in grid:
		if absf(p.x-cell.x*Boards.SIZE.x)<=Boards.SIZE.x/2 and absf(p.z-cell.y*Boards.SIZE.y)<=Boards.SIZE.y/2:
			return true
	return false

static func pose(p: Dictionary) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, p.yaw), Vector3(p.x, 0, p.z))

static func _box_fits(grid: Dictionary, box: Rect2, frame: Transform2D, tolerance := EPS_M) -> bool:
	var area := frame*box
	for hole in Boards.gaps(grid,area,tolerance):
		# World axes already overlap. Test the two local axes too.
		if box.intersects(frame.inverse()*hole):
			return false
	return true

# Clip a convex polygon against one side of a line.
static func _clip(points: PackedVector2Array, normal: Vector2, distance := 0.0) -> PackedVector2Array:
	var result := PackedVector2Array()
	if points.is_empty():
		return result
	var prev := points[-1]
	for point in points:
		var a := prev.dot(normal)-distance
		var b := point.dot(normal)-distance
		if (a<0) != (b<0):
			result.append(prev.lerp(point,a/(a-b)))
		if b>=0:
			result.append(point)
		prev = point
	return result

static func _curve_fits(grid: Dictionary, part: Dictionary, frame: Transform2D) -> bool:
	var r: float = part.radius
	var centre := frame.origin-frame.y*r
	var end := frame * Transform2D(-part.length/r,Vector2.ZERO)
	# The extrema occur at a radial end or a cardinal direction in the sweep.
	var area := Rect2(frame.origin,Vector2.ZERO)
	for axis: Vector2 in [frame.y,end.y,Vector2.LEFT,Vector2.RIGHT,Vector2.UP,Vector2.DOWN]:
		if axis.dot(frame.x)>=-EPS_RAD and axis.dot(end.x)<=EPS_RAD:
			area = area.expand(centre+axis*(r-2)).expand(centre+axis*(r+2))
	for hole in Boards.gaps(grid,area,EPS_M):
		# The clipped cell is convex, so its radial distances form an interval.
		# Intersect it with the 4 m annular strip, including between sample points.
		var a := hole.position-centre
		var b := hole.end-centre
		var polygon := PackedVector2Array([a,Vector2(b.x,a.y),b,Vector2(a.x,b.y)])
		polygon = _clip(_clip(polygon,frame.x),-end.x)
		var nearest := INF
		var farthest := 0.0
		for i in polygon.size():
			var p := polygon[i]
			var q := polygon[i-1]
			var closest := Geometry2D.get_closest_point_to_segment(Vector2.ZERO,p,q)
			nearest = minf(nearest,closest.length())
			farthest = maxf(farthest,p.length())
		if nearest<=r+2 and farthest>=r-2:
			return false
	return true

static func _ramp_fits(grid: Dictionary, frame: Transform2D, mid: float, side: int) -> bool:
	var corners := frame * PackedVector2Array([Vector2(mid-6.4,side*1.94),Vector2(mid+6.4,side*1.94),
		Vector2(mid+3.9,side*5.5),Vector2(mid-3.9,side*5.5)])
	var area := Rect2(corners[0],Vector2.ZERO)
	for p in corners:
		area = area.expand(p)
	for hole in Boards.gaps(grid,area,EPS_M):
		var overlap := _clip(corners,Vector2.RIGHT,hole.position.x)
		overlap = _clip(overlap,Vector2.LEFT,-hole.end.x)
		overlap = _clip(overlap,Vector2.DOWN,hole.position.y)
		overlap = _clip(overlap,Vector2.UP,-hole.end.y)
		if not overlap.is_empty():
			return false
	return true

static func _fits(part: Dictionary, grid := Boards.ORIGIN) -> bool:
	var origin: Transform3D = part.pose
	var frame := Transform2D(-origin.basis.get_euler().y,Vector2(origin.origin.x,origin.origin.z))
	if part.radius:
		return _curve_fits(grid,part,frame)
	if not _box_fits(grid,Rect2(0,-2,part.length,4),frame):
		return false
	var mid: float = part.length/2
	if part.info.role == "rerailer":
		return _ramp_fits(grid,frame,mid,1) and _ramp_fits(grid,frame,mid,-1)
	if part.info.role == "feeder":
		return _box_fits(grid,Rect2(mid-0.92,1.525,1.84,1.05),frame) \
			and _box_fits(grid,Rect2(mid-0.67,2.495,1.34,0.65),frame) \
			and _box_fits(grid,Rect2(mid-0.295,3.075,0.59,1.55),frame)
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

static func bench_error(p: Dictionary, parts: Dictionary, grid := Boards.ORIGIN) -> String:
	if not _on_board(p,grid):
		return "prop"
	var size := Vector2(BENCH_LENGTH,BENCH_WIDTH)
	if not _box_fits(grid,Rect2(-size/2,size),Transform2D(-p.yaw,Vector2(p.x,p.z)),0):
		return "prop"
	# Half the bench diagonal plus R24's measured sweep, with a margin.
	var centre := Vector3(p.x,0,p.z)
	for part in parts.values():
		if rail_distance(centre,part) < BENCH_CLEARANCE - 0.00001:
			return "clearance"
	return ""

# For two oriented footprints, projecting onto the two axes of each box
# tests all four separating axes. Neighbouring fence ends may touch.
static func _overlap(a: Rect2, b: Rect2, b_to_a: Transform2D) -> bool:
	return a.intersects(b_to_a * b) and b.intersects(b_to_a.inverse() * a)

static func _blocks_rail(box: Rect2, frame: Transform2D, part: Dictionary) -> bool:
	const MARGIN := 2.1 # Half the roadbed, plus 10 cm.
	var d := rail_distance(Vector3(frame.origin.x,0,frame.origin.y),part)
	var special: bool = part.info.role in ["rerailer","feeder"]
	if d > box.size.length()/2 + (5.5 if special else MARGIN):
		return false
	var pose_3d: Transform3D = part.pose
	var rail := Transform2D(-pose_3d.basis.get_euler().y,Vector2(pose_3d.origin.x,pose_3d.origin.z))
	var local := frame.inverse() * rail
	var length: float = part.length
	var r: float = part.radius
	if not r:
		if part.info.role == "rerailer" and _overlap(box,Rect2(length/2-3.9,-5.5,7.8,11),local):
			return true
		if part.info.role == "feeder" and _overlap(box,Rect2(length/2-0.295,0,0.59,4.625),local):
			return true
		return _overlap(box,Rect2(-MARGIN,-MARGIN,length+2*MARGIN,2*MARGIN),local)
	# Bound each arc by short tangent strips with < 2 cm of chord error.
	# Working in the prop frame lets long buildings sit parallel to the rails.
	var steps := ceili((length/r)/(2*acos(1.0-0.02/r)))
	var half := length/(2*steps)
	# Cover the outer edge too, where consecutive tangents spread apart.
	var span := (r+MARGIN)*sin(half/r)
	var strip := Rect2(-span,-MARGIN-0.02,span*2,2*(MARGIN+0.02))
	for i in steps:
		var theta := (2*i+1)*half/r
		var middle := Transform2D(-theta,Vector2(r*sin(theta),r*(cos(theta)-1)))
		if _overlap(box,strip,local*middle):
			return true
	# Also protect the free ends beyond the physical strip.
	for tip in [Vector2.ZERO,Vector2(r*sin(length/r),r*(cos(length/r)-1))]:
		var p: Vector2 = local * tip
		if p.distance_to(p.clamp(box.position,box.end)) < MARGIN:
			return true
	return false

# A compiled network owns its own immutable lookup. Only compilation inserts
# entries. A preview reads the current network, skipping the item being moved.
static func prop_error(id: Variant, p: Variant, parts: Dictionary, bins: Dictionary, add := false,
		grid := Boards.ORIGIN) -> String:
	if not valid_id(id) or parts.has(id) or not p is Dictionary or p.size() != 4 or not _on_board(p,grid):
		return "prop"
	if not p.get("code") is String or not Scenery.SIZES.has(p.code):
		return "asset"
	if id == "bench1":
		# Keep the original bench envelope and permissive legacy rotation.
		if p.code != BENCH:
			return "prop"
		var why := bench_error(p,parts,grid)
		if why:
			return why
	elif absf(p.yaw) > PI+EPS_RAD:
		return "prop"
	var size: Vector3 = Scenery.SIZES[p.code]
	var footprint := Vector2(size.x,size.z)
	var box := Rect2(-footprint/2,footprint)
	var frame := Transform2D(-p.yaw,Vector2(p.x,p.z))
	var bounds := frame * box
	if not _box_fits(grid,box,frame):
		return "prop"
	if id != "bench1":
		for part in parts.values():
			if _blocks_rail(box,frame,part):
				return "clearance"
	# Only test nearby scenery. Include every cell touched by a rotated asset.
	var first := Vector2i((bounds.position/16).floor())
	var last := Vector2i((bounds.end/16).floor())
	var shape := {"id":id,"box":box.grow(-EPS_M/2),"frame":frame}
	var inverse := frame.inverse()
	for x in range(first.x,last.x+1):
		for y in range(first.y,last.y+1):
			var cell := Vector2i(x,y)
			var nearby: Array = bins.get(cell,[])
			for other in nearby:
				if other.id != id and _overlap(shape.box,other.box,inverse*other.frame):
					return "prop_overlap"
			if add:
				nearby.append(shape)
				bins[cell] = nearby
	return ""

static func valid_id(id: Variant) -> bool:
	return id is String and not id.is_empty() and id.length() <= 128 and id == id.strip_edges()

static func _part(id: String, p: Variant, grid := Boards.ORIGIN) -> Dictionary:
	if not p is Dictionary or p.size() != 4 or not p.get("code") is String \
			or not Route.DATA.data.pieces.has(p.code):
		return {"error":"asset"}
	if not _on_board(p,grid) or absf(p.yaw) > PI+EPS_RAD:
		return {"error":"pose"}
	var info: Dictionary = Route.DATA.data.pieces[p.code]
	var r: float = info.radius_m if info.kind == "curve" else 0.0
	var span: float = r*deg_to_rad(info.angle_deg) if r else info.length_m
	var frame := pose(p)
	var part := {"id":id, "code":p.code, "info":info, "pose":frame, "radius":r,
		"length":span, "tip":frame*Route.local_pose(span,r)}
	return part if _fits(part,grid) else {"error":"bounds"}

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
	if layout.size() != (4 if layout.has("boards") else 3) or not layout.get("tracks") is Dictionary \
			or not layout.get("links") is Array or not layout.get("props") is Dictionary:
		return {"error":"layout"}
	var grid := Boards.cells(layout)
	if grid.is_empty():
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
		var p := _part(id,layout.tracks[id],grid)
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
	var prop_bins := {}
	for id in layout.props:
		var why := prop_error(id,layout.props[id],parts,prop_bins,true,grid)
		if why:
			return {"error":why}
		var code: String = layout.props[id].code
		counts[code] = counts.get(code,0)+1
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
		"length":total, "open_ports":openings, "prop_bins":prop_bins, "boards":grid}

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
