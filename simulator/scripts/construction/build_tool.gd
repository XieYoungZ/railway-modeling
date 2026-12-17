extends RefCounted
## A click selects, a drag lifts, a catalogue pick arms repeated placement.
## Moving only hides the committed mesh. Saves always see the original pose
## until the session accepts the edit and both endpoints together.
const Layout := preload("res://scripts/construction/layout.gd")
const Snap := preload("res://scripts/construction/track_snap.gd")
const Props := preload("res://scripts/construction/scenery_catalog.gd")
const Scenery := preload("res://scripts/railway/scenery.gd")
const Preview := preload("res://scripts/railway/track_preview.gd")
var app: Node
var ghost := Preview.new()
var prop_ghost: Node3D
var code := ""
var selected := ""
var moving := ""
var heading := 0.0
var flip := false
var magnet := true
var hot := ""
var hot_prop := false
var plan := {}
var proposal := {}
var problem := ""
var state := ""
var _pressed := Vector2.INF
var _pointer := Vector2.INF

func setup(controller: Node) -> void:
	app = controller
	app.add_child(ghost)
	ghost.setup(app.track)

func is_prop() -> bool:
	return Props.LABELS.has(code)

func placing() -> bool:
	return not code.is_empty() and selected.is_empty()

func sockets() -> Array:
	return Snap.sockets(app.session.path,moving)

func stock_left() -> int:
	return app.session.owned.get(code,0)-app.session.path.counts.get(code,0)

func _source() -> Dictionary:
	return app.prop_nodes if is_prop() else app.nodes

func _hide() -> void:
	ghost.hide()
	if prop_ghost:
		prop_ghost.hide()
	if moving and _source().has(moving):
		_source()[moving].show()
	plan = {}
	proposal = {}
	problem = ""
	state = ""
	_pointer = Vector2.INF
	hot = ""
	app.ui.queue_redraw()

func cancel() -> void:
	finish_edit(false)

func finish_edit(repeat: bool) -> void:
	_hide()
	_pressed = Vector2.INF
	if repeat:
		return
	moving = ""
	selected = ""
	code = ""
	heading = 0.0
	flip = false

func pick(next: String, angle := 0.0) -> void:
	cancel()
	code = next
	heading = angle
	app.ui.sync()

func mode(unlimited: bool) -> void:
	var error: String = app.session.set_creative(unlimited)
	if error:
		var free := Layout.free_counts(app.session.layout,app.session.owned)
		for item in free:
			if free[item] < 0:
				app.ui.message("套装缺 %d 件 %s，保留创意模式" % [-free[item],Props.LABELS.get(item,item)])
				return
		app.ui.message(app.explain(error))
		return
	app.clear_selection()
	app.save_now()

func _allowed() -> bool:
	return is_prop() or not app.on_rails()

func _centre(item: Dictionary) -> Transform3D:
	if not is_prop():
		return Layout.pose(item)*Snap.geometry(code).middle
	var frame := Layout.pose(item)
	frame.origin.y = app.Track.TABLE
	return frame

func centre() -> Vector3:
	return _centre(_item(selected)).origin

func _item(id: String) -> Dictionary:
	return app.session.layout.props[id] if is_prop() else app.session.layout.tracks[id]

func copy() -> void:
	if selected:
		app.ui.tray.reveal(code)
		pick(code,heading)

func rotate(direction := 1) -> void:
	if not code or not _allowed():
		return
	if selected:
		lift()
	heading = wrapf(heading+direction*PI/12,-PI,PI)
	if not is_prop() and proposal and proposal.links and not moving:
		app.ui.message("吸附时按 F 换端，移出端口后可旋转")
	_refresh()

func swap_ends() -> void:
	flip = not flip
	_refresh()

func toggle_snap() -> void:
	magnet = not magnet
	_refresh()

func _refresh() -> void:
	if _pointer.is_finite():
		point(_pointer)
	app.ui.sync()

func camera_pointer(at: Vector2) -> void:
	if proposal:
		_pointer = at

func camera_changed() -> void:
	if _pointer.is_finite() and proposal:
		if app.ui.on_board(_pointer):
			point(_pointer)
		else:
			leave_board()

func _evaluate() -> void:
	plan = app.session.preview(proposal)
	problem = plan.error
	if moving:
		_source()[moving].hide()
		var ok: Button = app.ui.buttons.ok
		ok.disabled = not problem.is_empty()
		ok.mouse_default_cursor_shape = Control.CURSOR_ARROW if ok.disabled else Control.CURSOR_POINTING_HAND
	if is_prop():
		if not prop_ghost or prop_ghost.get_meta("code","") != code:
			if prop_ghost:
				prop_ghost.hide()
				prop_ghost.queue_free()
			prop_ghost = Scenery.create(code)
			prop_ghost.set_meta("code",code)
			app.add_child(prop_ghost)
		prop_ghost.transform = _centre(proposal.piece)
		prop_ghost.show()
		state = "invalid" if problem else "free"
	else:
		state = "invalid" if problem else ("closed" if plan.closed else ("snap" if proposal.links else "free"))
		ghost.show_piece(code,Layout.pose(proposal.piece),state)
	app.ui.queue_redraw()

# Test the projected model volume, with a small screen-space target for
# furniture that would be only a few pixels across at whole-table scale.
func _prop_at(at: Vector2) -> String:
	var camera: Camera3D = app.camera
	var ray := camera.project_ray_origin(at)
	var normal := camera.project_ray_normal(at)
	var near := INF
	var best: float = 8.0*app.ui.factor
	var result := ""
	for id in app.session.layout.props:
		var item: Dictionary = app.session.layout.props[id]
		var box: Vector3 = Props.SIZES[item.code]
		var frame: Transform3D = app.prop_nodes[id].transform
		frame.origin.y += box.y*0.5
		var inv := frame.inverse()
		var hit: Variant = AABB(-box*0.5,box).intersects_ray(inv*ray,inv.basis*normal)
		if hit is Vector3:
			var depth := ray.distance_to(frame*hit)
			if depth < near:
				result = id
				near = depth
		elif near == INF:
			var dist := at.distance_to(camera.unproject_position(frame.origin))
			if dist < best:
				result = id
				best = dist
	return result

func point(at: Vector2) -> void:
	if not placing():
		if selected and _pressed.is_finite() and at.distance_to(_pressed) > 5*app.ui.factor and _allowed():
			lift()
		else:
			hot = _prop_at(at)
			hot_prop = not hot.is_empty()
			if not hot_prop:
				hot = app.hit_site(at)
			app.ui.queue_redraw()
			return
	if not _allowed():
		return
	var camera: Camera3D = app.camera
	var plane := Plane(Vector3.UP,app.Track.TABLE if is_prop() else 0.0)
	var pos: Variant = plane.intersects_ray(camera.project_ray_origin(at),camera.project_ray_normal(at))
	if not pos is Vector3:
		_hide()
		return
	_pointer = at
	if is_prop():
		proposal = {"action":"move_prop" if moving else "place_prop",
			"id":moving if moving else app.session.next_prop_id(),
			"piece":{"code":code,"x":pos.x,"z":pos.z,"yaw":heading}}
	else:
		var ports := sockets()
		var target := Snap.aim(app.session.path,ports,camera,at,app.ui.factor) if magnet else []
		var id: String = moving if moving else app.session.next_track_id()
		proposal = Snap.solve(app.session.path,ports,target,id,code,pos,heading,flip)
		proposal["action"] = "move" if moving else "place"
	_evaluate()

func lift() -> void:
	if not selected or not _allowed():
		return
	moving = selected
	selected = ""
	hot = ""
	var item := _item(moving)
	_pointer = app.camera.unproject_position(_centre(item).origin)
	if is_prop():
		proposal = {"action":"move_prop","id":moving,"piece":item}
	else:
		proposal = {"action":"move","id":moving,"piece":item,"links":app.session.layout.links.filter(
			func(edge): return edge[0]==moving or edge[2]==moving)}
	_evaluate()
	app.ui.sync()

func remove() -> void:
	if not (selected or moving) or not _allowed():
		return
	var request: Dictionary = app.session.preview({"action":"remove_prop" if is_prop() else "remove",
		"id":moving if moving else selected})
	var why: String = request.error if request.error else app.session.commit(request)
	if why:
		app.ui.message(app.explain(why))
		return
	app.after_edit("已收回 " + str(Props.LABELS.get(code,code)))

func commit() -> void:
	if not plan:
		return
	var error: String = problem if problem else app.session.commit(plan)
	if error:
		app.ui.message(app.explain(error))
		return
	var joined: int = proposal.get("links",[]).size()
	var text := "闭环完成，可以放车" if plan.get("closed",false) else ("两段线路已接通" if joined == 2 else "")
	var repeat := moving.is_empty()
	if repeat and not app.session.creative and stock_left() <= 0:
		repeat = false
		if not text:
			text = "%s 已用完" % Props.LABELS.get(code,code)
	app.after_edit(text,repeat)

func leave_board() -> void:
	_pressed = Vector2.INF
	if not moving and (proposal or hot):
		_hide()

func click(at: Vector2, down: bool) -> void:
	if down:
		if not placing():
			cancel()
			point(at)
			if hot:
				selected = hot
				code = app.session.layout.props[hot].code if hot_prop else app.session.layout.tracks[hot].code
				heading = _centre(_item(selected)).basis.get_euler().y
			app.ui.sync()
		elif not _allowed():
			app.ui.message("请先停车并收车，再铺轨")
			return
		else:
			point(at)
		_pressed = at
	elif _pressed.is_finite():
		_pressed = Vector2.INF
		if placing():
			point(at)
			commit()
