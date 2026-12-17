extends RefCounted
## Gate for the old, fixed M1-PC save format. Run before converting next_id
## links or crediting anything. Session handles train and camera validation.
const Layout := preload("res://scripts/construction/layout.gd")
const Profile := preload("res://scripts/construction/player_profile.gd")
const Route := preload("res://scripts/railway/starter_route.gd")
const CONTENT_REVISION := "pp05-m1pc-r24.1"

static func validate(data: Dictionary) -> String:
	if not Layout.number(data.get("schema")) or data.schema != 2 \
			or not Layout.number(data.get("track_schema")) or data.track_schema != Route.DATA.data.schema_version \
			or not is_same(data.get("content_revision"),CONTENT_REVISION):
		return "version"
	if not data.get("layout") is Dictionary or not data.get("owned") is Dictionary:
		return "structure"
	if not Profile.valid_stock(data.owned,data.owned.has(Layout.BENCH)):
		return "inventory"
	var layout: Dictionary = data.layout
	if layout.size() != 3 or not layout.get("tracks") is Dictionary or not layout.get("props") is Dictionary:
		return "layout"
	# The only permitted edit was a pair of short straights in a long slot.
	var order := {}
	var straight := 0.0
	for slot in Layout.SLOTS.size():
		var key := "p%02d" % slot
		var code: String = Layout.SLOTS[slot]
		if code != Layout.CURVE:
			straight += Route.DATA.data.pieces[code].length_m/2
		if code == Layout.LONG and not layout.tracks.has(key):
			order[key+".a"] = Layout.SHORT
			order[key+".b"] = Layout.SHORT
		else:
			order[key] = code
	var ids := order.keys()
	if not is_same(layout.get("origin"),ids[0]):
		return "origin"
	if layout.tracks.size() != ids.size():
		return "connection"
	var radius: float = Route.DATA.data.pieces[Layout.CURVE].radius_m
	var datum := Transform3D(Basis.IDENTITY,Vector3(-straight/2,0,radius))
	var first := datum
	var previous := datum
	for i in ids.size():
		var id: String = ids[i]
		var p: Variant = layout.tracks.get(id)
		if not p is Dictionary or p.size() != 5 or not is_same(p.get("next_id"),ids[(i+1)%ids.size()]):
			return "connection"
		if not is_same(p.get("code"),order[id]):
			return "asset"
		if not Layout._on_board(p) or absf(p.yaw) > PI+Layout.EPS_RAD:
			return "pose"
		var actual := Layout.pose(p)
		if not _aligned(datum,actual) or not _aligned(previous,actual):
			return "joint"
		if i == 0:
			first = actual
		var info: Dictionary = Route.DATA.data.pieces[p.code]
		var r := radius if p.code == Layout.CURVE else 0.0
		var step := Route.local_pose(r*deg_to_rad(info.angle_deg) if r else info.length_m,r)
		previous = actual * step
		datum = datum * step
	if not _aligned(previous,first):
		return "joint"
	for id in layout.props:
		var p: Variant = layout.props[id]
		if not is_same(id,"bench1") or not p is Dictionary or p.size() != 4 \
				or not is_same(p.get("code"),Layout.BENCH) or Layout.bench_error(p,{}):
			return "prop"
		# The old analytic oval used tighter tolerances than the network.
		var dx := maxf(absf(p.x)-straight/2,0)
		if absf(sqrt(dx*dx+p.z*p.z)-radius) < 3.4-1e-9:
			return "clearance"
	for count in Layout.free_counts(layout,data.owned).values():
		if count < 0:
			return "shortage"
	return ""

static func _aligned(a: Transform3D, b: Transform3D) -> bool:
	return a.origin.distance_to(b.origin) <= Layout.EPS_M and a.basis.x.angle_to(b.basis.x) <= Layout.EPS_RAD
