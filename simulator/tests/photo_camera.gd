extends RefCounted
## Shared framing for the PP04 stills and PP02b repeatable motion path.
static func frame(app, view: String) -> void:
	var cam: Camera3D = app.camera
	var body: Transform3D = app.motion.model.global_transform
	cam.set_orthogonal(1.0, 0.5, 850.0)
	app.overview()
	app.update_camera()
	match view:
		"yard":
			pass # Native overview, full depth of field.
		"ride":
			app.toggle_follow()
		"curve":
			cam.set_perspective(21.5, 0.2, 480.0)
			var target := body * Vector3(1.1, 1.38, 0)
			cam.position = target + body.basis * Vector3(19.4, 6.65, 17.5)
			cam.look_at(target)
		"detail":
			cam.set_perspective(23.75, 0.15, 480.0)
			var target := body * Vector3(-4.35, 1.93, 0)
			cam.position = target + body.basis * Vector3(-7.9, 3.05, 11.4)
			cam.look_at(target)
		"joint":
			cam.set_orthogonal(9.8, 0.1, 480.0)
			var target := app.route.sample(app.route.straight - 4.1) as Vector3
			cam.position = target + Vector3(4.2, 19, 12.5)
			cam.look_at(target)
		"low":
			cam.set_perspective(25, 0.2, 480.0)
			var target := body * Vector3(3.5, 1.88, 0)
			cam.position = target + body.basis * Vector3(16.4, .45, 7.8)
			cam.look_at(target)
