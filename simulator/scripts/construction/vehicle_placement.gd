extends RefCounted
## Reuse the parked model for a transient preview. The session and its solver
## retain the committed anchor until an entire placement has been accepted.
const Snap := preload("res://scripts/construction/train_snap.gd")
const Solver := preload("res://scripts/vehicles/rs1_path.gd")
const Layout := preload("res://scripts/construction/layout.gd")

var app: Node
var ghost: Solver
var active := false
var flipped := false
var target := {}
var problem := ""
var pointer := Vector2.INF
var dragging := false
var from_card := false
var _lifting := false
var _start := Vector2.INF
var _revision := -1

func setup(controller: Node) -> void:
	app = controller
	ghost = Solver.new(app.route,app.motion.model)

func begin() -> void:
	if app.motion.running:
		app.ui.message("请先停车再移动车辆")
		return
	if not app.editor or active:
		return
	app.cancel()
	app.ui.pack.cancel()
	app.tool = "vehicle"
	app.hover = ""
	app.sync_train()
	active = true
	_revision = app.session.revision
	app.ui.notice = ""
	if app.on_rails():
		var anchor: Dictionary = app.session.train.anchor
		target = {"component":app.session.path.by_id[anchor.piece].component,"s":app.session.position_m()}
	_evaluate()
	app.ui.sync()

func _restore() -> void:
	app.motion.model.visible = app.on_rails()
	if app.on_rails():
		app.solver.place(app.session.position_m())

func cancel() -> void:
	if not active:
		return
	active = false
	flipped = false
	dragging = false
	from_card = false
	_lifting = false
	target = {}
	pointer = Vector2.INF
	problem = ""
	ghost.route = null
	_restore()
	if app.tool == "vehicle":
		app.tool = "network"
	app.ui.sync()

func flip() -> void:
	if active:
		flipped = not flipped
		_evaluate()

func point(at: Vector2) -> void:
	if not active:
		return
	pointer = at
	target = {}
	if app.ui.on_board(at):
		target = Snap.nearest(app.session.path.routes,app.camera,at,22.0*app.ui.factor)
	_evaluate()

func _evaluate() -> void:
	problem = ""
	if target:
		problem = app.session.can_place_train(target.component,target.s,flipped)
	if target and not problem:
		ghost.route = app.session.path.routes[target.component]
		ghost.place(target.s,flipped)
		app.motion.model.show()
	else:
		_restore()
	var drop: Button = app.ui.buttons.drop
	drop.disabled = not target or not problem.is_empty()
	drop.mouse_default_cursor_shape = Control.CURSOR_ARROW if drop.disabled else Control.CURSOR_POINTING_HAND
	app.ui.queue_redraw()

func commit() -> void:
	if not active:
		return
	if _revision != app.session.revision or app.motion.running:
		cancel()
		app.ui.message("线路已改变，请重新放车")
		return
	if not target:
		app.ui.message("请把机车移到轨道上")
		return
	problem = app.session.place_train(target.component,target.s,flipped)
	if problem:
		app.ui.message(reason())
		return
	# Keep the odometer independent of the selected line's origin.
	app.motion.reset()
	app.motion.speed = app.session.train.speed
	app.following = false
	app.apply_layout()
	cancel()
	app.ui.open_handset()
	app.save_now()
	app.ui.message("按 F 换向后发车" if app.at_end() else "RS-1 已上轨，按空格发车")

func reason() -> String:
	match problem:
		"short": return "轨道太短，放不下整台机车"
		"end": return "车钩超出尽头，请往中间移"
		"moving": return "请先停车再移动车辆"
	return "请选择可用轨道"

func _over_train(at: Vector2) -> bool:
	if not app.on_rails() or app.motion.running or not app.ui.on_board(at):
		return false
	var frame: Transform3D = app.motion.model.transform
	var a: Vector2 = app.camera.unproject_position(frame*Vector3(Layout.COUPLER_A_M,2,0))
	var b: Vector2 = app.camera.unproject_position(frame*Vector3(Layout.COUPLER_B_M,2,0))
	return Geometry2D.get_closest_point_to_segment(at,a,b).distance_to(at) < maxf(
		11*app.ui.factor,2.2*app.get_viewport().get_visible_rect().size.y/app.camera.size)

# Capture the release even over a GUI control. A click on the card arms
# click-to-place. Dragging and releasing over a rail completes the same action.
func mouse(event: InputEventMouse) -> bool:
	var at := event.position
	if event is InputEventMouseMotion:
		if dragging and not event.button_mask & MOUSE_BUTTON_MASK_LEFT:
			cancel()
			return false
		if dragging and _lifting:
			if at.distance_to(_start) < 4*app.ui.factor:
				return true
			_lifting = false
		if active and (dragging or app.ui.on_board(at)):
			if not event.button_mask & (MOUSE_BUTTON_MASK_MIDDLE | MOUSE_BUTTON_MASK_RIGHT):
				point(at)
				return dragging
			pointer = at
		return false
	if not event is InputEventMouseButton or event.button_index != MOUSE_BUTTON_LEFT:
		return false
	if event.pressed:
		var card: bool = app.ui.card_hit(at)
		var lift: bool = not active and app.tool == "network" and _over_train(at)
		if not (card or lift or (active and app.ui.on_board(at))):
			return false
		begin()
		if not active:
			return false
		_start = at
		from_card = card
		dragging = true
		_lifting = lift
		if not card and not lift:
			point(at)
		return true
	if not dragging:
		return false
	dragging = false
	if _lifting and at.distance_to(_start) < 4*app.ui.factor:
		cancel()
	elif not from_card and app.ui.card_hit(at) and app.on_rails():
		app.toggle_train()
	elif app.ui.on_board(at):
		point(at)
		commit()
	elif not from_card or at.distance_to(_start) > 6*app.ui.factor:
		cancel()
	return true
