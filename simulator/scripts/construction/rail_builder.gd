extends RefCounted
## Pointer interaction for the Parts tool. A lifted piece remains on the
## saved board until a single validated move replaces it and both joints.
const Layout := preload("res://scripts/construction/layout.gd")
const Snap := preload("res://scripts/construction/track_snap.gd")
const Preview := preload("res://scripts/railway/track_preview.gd")
var app: Node
var ghost := Preview.new()
var code := Layout.LONG
var heading := 0.0
var flip := false
var magnet := true
var move_tool := false
var moving := ""
var hot := ""
var plan := {}
var proposal := {}
var problem := ""
var state := ""
var _pressed := false
var _lift_at := Vector2.INF
var _pointer := Vector2.INF

func setup(controller: Node) -> void:
	app = controller
	app.add_child(ghost)
	ghost.setup(app.track)

func sockets() -> Array:
	return Snap.sockets(app.session.path,moving)

func stock_left() -> int:
	return app.session.owned.get(code,0)-app.session.path.counts.get(code,0)

func _hide() -> void:
	ghost.hide()
	if moving and app.nodes.has(moving):
		app.nodes[moving].visible = true
	plan = {}
	proposal = {}
	problem = ""
	state = ""
	_pointer = Vector2.INF
	hot = ""
	app.ui.queue_redraw()

func cancel() -> void:
	_hide()
	moving = ""
	_pressed = false
	_lift_at = Vector2.INF

func pick(next: String) -> void:
	cancel()
	if next != code:
		flip = false
	code = next
	move_tool = false
	app.ui.sync()

func set_move(value: bool) -> void:
	cancel()
	move_tool = value
	app.ui.sync()

func mode(unlimited: bool) -> void:
	var error: String = app.session.set_creative(unlimited)
	if error:
		var free := Layout.free_counts(app.session.layout,app.session.owned)
		for item in free:
			if free[item] < 0:
				var label: String = "长椅" if item == Layout.BENCH else item
				app.ui.message("套装缺 %d 件 %s，保留创意模式" % [-free[item],label])
				return
		app.ui.message(app.explain(error))
		return
	cancel()
	app.save_now()
	app.ui.sync()

func rotate(direction := 1) -> void:
	if not moving and move_tool:
		return
	heading = wrapf(heading+direction*PI/12,-PI,PI)
	if proposal and proposal.links:
		# Leave the socket to rotate a free piece. F swaps ends at a fixed joint.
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

# Wheel zoom, camera drags and resize all change the world point under
# the cursor. Keep Enter and mouse release on the same projected pose.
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
	state = "invalid" if problem else ("closed" if plan.closed else ("snap" if proposal.links else "free"))
	if moving:
		app.nodes[moving].visible = false
	ghost.show_piece(code,Layout.pose(proposal.piece),state)
	app.ui.queue_redraw()

func point(at: Vector2) -> void:
	if app.on_rails():
		return
	if move_tool and not moving:
		hot = app.hit_site(at)
		app.ui.queue_redraw()
		return
	var camera: Camera3D = app.camera
	var centre: Variant = Plane(Vector3.UP,0).intersects_ray(camera.project_ray_origin(at),camera.project_ray_normal(at))
	if not centre is Vector3:
		_hide()
		return
	_pointer = at
	var ports := sockets()
	var target := Snap.aim(app.session.path,ports,camera,at,app.ui.factor) if magnet else []
	var id: String = moving if moving else app.session.next_track_id()
	proposal = Snap.solve(app.session.path,ports,target,id,code,centre,heading,flip)
	proposal["action"] = "move" if moving else "place"
	_evaluate()

func _lift(id: String, at: Vector2) -> void:
	var piece: Dictionary = app.session.layout.tracks[id]
	moving = id
	hot = ""
	code = piece.code
	flip = false
	var middle: Transform3D = Layout.pose(piece)*Snap.geometry(code).middle
	heading = middle.basis.get_euler().y
	_lift_at = at
	_pointer = app.camera.unproject_position(middle.origin)
	proposal = {"action":"move","id":id,"piece":piece,"links":app.session.layout.links.filter(
		func(edge): return edge[0]==id or edge[2]==id)}
	_evaluate()
	app.ui.sync()

func remove() -> void:
	if not moving:
		return
	var request: Dictionary = app.session.preview({"action":"remove","id":moving})
	var why: String = request.error if request.error else app.session.commit(request)
	if why:
		app.ui.message(app.explain(why))
		return
	app.after_edit("轨件已收回")

func commit() -> void:
	if not plan:
		return
	var error: String = problem if problem else app.session.commit(plan)
	if error:
		app.ui.message(app.explain(error))
		return
	var closed: bool = plan.closed
	var joined: int = proposal.links.size()
	# Keep the selected catalogue item armed for the next click.
	app.after_edit("闭环完成，可以放车" if closed else ("两段线路已接通" if joined == 2 else ""))

func leave_board() -> void:
	_pressed = false
	_lift_at = Vector2.INF
	if not moving and (proposal or hot):
		_hide()

func click(at: Vector2, down: bool) -> void:
	if app.on_rails():
		if down:
			app.ui.message("请先停车并收车，再铺轨")
		return
	if down:
		_pressed = true
		if move_tool and not moving:
			var id: String = app.hit_site(at)
			if id:
				_lift(id,at)
			else:
				_pressed = false
			return
		point(at)
	elif _pressed:
		_pressed = false
		var picked_up: bool = at.distance_to(_lift_at) <= 4.0*app.ui.factor
		_lift_at = Vector2.INF
		# Support both drag-and-drop and click to pick up, click to drop.
		if not picked_up:
			point(at)
			commit()
