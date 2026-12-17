extends RefCounted
## One unmodified box, two independent lines. This recipe is evaluated only
## when requested. A subsequent load uses the player's edited graph.
const Layout := preload("res://scripts/construction/layout.gd")
const Route := preload("res://scripts/railway/starter_route.gd")

static func build() -> Dictionary:
	var layout := Layout.empty()
	var arc := Layout.CURVE
	var line := [Layout.LONG,arc,arc,arc,arc,Layout.LONG,arc,arc,arc,arc]
	_chain(layout,"loop",Vector3(-58,0,50.4),0.0,line,true)
	var yard := [Layout.LONG,"S62PC",Layout.SHORT,"S124C","S62FPC",Layout.LONG]
	_chain(layout,"yard",Vector3(41,0,60),PI/3,yard,false)
	return layout

static func _chain(layout: Dictionary, prefix: String, start: Vector3, yaw: float, codes: Array, closed: bool) -> void:
	var frame := Transform3D(Basis(Vector3.UP,yaw),start)
	var previous := ""
	var exit := ""
	for i in codes.size():
		var id := prefix+str(i)
		var info: Dictionary = Route.DATA.data.pieces[codes[i]]
		var r: float = info.get("radius_m",0.0)
		var span: float = r * deg_to_rad(info.angle_deg) if r else info.length_m
		var tip := frame*Route.local_pose(span,r)
		# Alternate the orientation of straight pieces on the open line.
		var reverse := not closed and i%2 == 1
		var base := tip.rotated_local(Vector3.UP,PI) if reverse else frame
		layout.tracks[id] = {"code":codes[i],"x":base.origin.x,"z":base.origin.z,"yaw":base.basis.get_euler().y}
		if previous:
			layout.links.append([previous,exit,id,"B" if reverse else "A"])
		previous = id
		exit = "A" if reverse else "B"
		frame = tip
	if closed:
		layout.links.append([previous,exit,prefix+"0","A"])
