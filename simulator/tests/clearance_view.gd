extends SceneTree
## Optional orthographic evidence frame. Both markers use the measured local
## extremum coordinates, projected with the current Godot camera.
const STARTER := preload("res://scenes/starter.tscn")
const OUTSIDE := Color("b63814")
const INSIDE := Color("0c5e70")
var app: Node
var data: Dictionary
var station: float
var font := SystemFont.new()
var overlay := Control.new()

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var file := OS.get_environment("FL06_REPORT")
	var target := OS.get_environment("FL06_IMAGE")
	if not FileAccess.file_exists(file) or target.is_empty():
		printerr("Set FL06_REPORT to the JSON from check_clearance.py and FL06_IMAGE to an output PNG")
		quit(2)
		return
	data = JSON.parse_string(FileAccess.get_file_as_string(file))
	root.size = Vector2i(1320,500)
	font.font_names = PackedStringArray(["Noto Sans CJK SC","Microsoft YaHei","PingFang SC"])
	font.font_weight = 600
	app = STARTER.instantiate()
	app.save_path = OS.get_temp_dir().path_join("fl06_view_%s.cfg" % Time.get_ticks_usec())
	root.add_child(app)
	app.open_box()
	app.assemble(16)
	DirAccess.remove_absolute(app.save_path)
	app.hud.hide()
	app.set_physics_process(false)
	await process_frame
	station = app.route.straight + app.route.radius * PI/4
	app.motion.meters = station - app.initial_m
	app.motion.roll()
	app.solver.place(station)
	var body: Node3D = app.motion.model
	app.camera.size = 7.7
	app.camera.position = body.position + Vector3.UP*250
	app.camera.look_at(body.position, -body.basis.z)
	root.add_child(overlay)
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay.draw.connect(draw_limits)
	await process_frame
	await RenderingServer.frame_post_draw
	var status := root.get_texture().get_image().save_png(target)
	quit(status)

func line(offset: float, color: Color) -> void:
	var points := PackedVector2Array()
	for j in range(-120,121):
		var angle: float = PI/4 + j*0.1/app.route.radius
		var center := Vector3(app.route.straight/2, 0, 0)
		var world: Vector3 = center + Vector3(sin(angle),0,cos(angle))*(app.route.radius+offset)
		points.append(app.camera.unproject_position(world))
	overlay.draw_polyline(points,color,2.5,true)

func label(point: Vector2, text: String, color: Color) -> void:
	var style := StyleBoxFlat.new()
	style.bg_color = color
	style.set_corner_radius_all(8)
	var width := font.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,21).x + 32
	overlay.draw_style_box(style,Rect2(point,Vector2(width,44)))
	overlay.draw_string(font,point+Vector2(16,30),text,HORIZONTAL_ALIGNMENT_LEFT,-1,21,Color.WHITE)

func marker(row: Dictionary, anchor: Vector2, title: String, color: Color) -> void:
	var pos: Vector3 = app.motion.model.transform * Vector3(row.local_x_m,0,row.local_z_m)
	var point: Vector2 = app.camera.unproject_position(pos)
	overlay.draw_line(point,anchor+Vector2(54,22),color,3,true)
	overlay.draw_circle(point,9,Color.WHITE)
	overlay.draw_circle(point,6,color)
	label(anchor,title+"   %.3f m" % row.m,color)

func draw_limits() -> void:
	line(data.groups.stairs.outside.m,OUTSIDE)
	line(-data.groups.body.inside.m,INSIDE)
	marker(data.groups.body.inside,Vector2(436,27),"弯道内侧   /   驾驶室窗框",INSIDE)
	marker(data.groups.stairs.outside,Vector2(110,423),"弯道外侧   /   B 端侧梯",OUTSIDE)
	label(Vector2(923,423),"RS-1     ·     M1-PC     /     R 50.40 m",Color("143c34"))
