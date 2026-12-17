extends SceneTree

var errors := 0
var output := OS.get_environment("RAIL_SHOTS")

func _initialize() -> void:
	call_deferred("run")

func verify(condition: bool, what: String) -> void:
	if not condition:
		errors += 1
		if errors < 6:
			push_error(what)

func shot(key: String) -> void:
	if output.is_empty() or DisplayServer.get_name()=="headless":
		return
	await RenderingServer.frame_post_draw
	verify(root.get_texture().get_image().save_png(output.path_join(key+".png"))==OK,"save")

func run() -> void:
	var app = load("res://scenes/main.tscn").instantiate()
	root.add_child(app)
	app.set_physics_process(false)
	var m = app.motion
	for i in 2:
		app.select_train(i)
		app.reset_motion()
		var worst := 0.0
		for side in [1,-1,0]:
			app.set_curve(side)
			var a: float = m.pick("FrameA").rotation.y
			verify(side == 0 or side * a > 0.01,"frame yaw")
			for w in m.axles:
				var p: Vector3 = w.global_position
				var diff := absf(p.z) if side==0 else absf(Vector2(p.x,p.z+180*side).length()-180)
				worst = maxf(diff,worst)
			var rail = app.stage.get_node("RailHead")
			var points = rail.mesh.get_mesh_arrays()[0] if side==0 else rail.mesh.surface_get_arrays(0)[0]
			for point in points:
				var p: Vector3 = rail.transform * point
				var dz := absf(p.z) if side==0 else absf(Vector2(p.x,p.z+180*side).length()-180)
				verify(minf(absf(dz-0.7175),absf(dz-0.7875))<0.00005,"rail gauge")
			app.hud.play.pressed.emit()
			for step in 60:
				app._physics_process(1.0/60)
			verify(absf(m.meters-8.0/3.6)<0.00001,"forward distance")
			for n in m.axles.size():
				var w: Node3D = m.axles[n]
				verify(absf(angle_difference(w.rotation.z,-m.meters/w.global_position.y))<0.0001,"wheel phase")
			if side == 1:
				app.view(0)
				await shot("stock%d"%i)
				app.view(5)
				await shot("truck%d"%i)
			app.hud.play.pressed.emit()
			var before: float = m.meters
			app._physics_process(2.0)
			verify(before==m.meters,"pause drift")
			app.hud.direction.pressed.emit()
			app.hud.play.pressed.emit()
			app._physics_process(1.0)
			verify(absf(m.meters)<0.00001,"reverse distance")
			app.reset_motion()
			for w in m.axles:
				verify(w.rotation.is_zero_approx(),"reset")
		verify(worst < (0.00003 if i==0 else 0.0061),"axle lateral error")
		print("Stock ",i," max axle offset mm ",worst*1000)
		var vmax := 0.0
		for n in 7:
			app.hud.cycle_speed()
			vmax = maxf(m.speed,vmax)
		verify(vmax==[96.5,160.9][i],"speed limit")
		if i==1:
			var error := 0.0
			for e in 2:
				var end: String = ["A","B"][e]
				for j in 101:
					m.pose_arm(e,j/100.0)
					var shoe: Vector3 = m.pick("Shoe"+end).global_position
					for side in ["L","R"]:
						var tip: Vector3 = m.pick("Upper"+end+side).to_global(Vector3(1.46 if side=="L" else -1.46,0,0))
						error = maxf(error, absf(tip.y-shoe.y))
						error = maxf(error, absf(absf(tip.x-shoe.x)-0.108))
			print("Panto 404 endpoint samples, max error mm ",error*1000)
			verify(error<0.00001,"panto closure")
			app.reset_motion()
			for j in 2:
				app.hud.pantos.get_child(j).pressed.emit()
			app._physics_process(2.0)
			verify(m.arms==[1.0,0.0],"independent pantographs")
			app.set_curve(-1)
			app.set_light(true)
			app.view(1)
			await shot("arms")
	app.select_train(0)
	verify(m.axles.size()==4 and m.meters==0 and not m.running,"switch")
	print("GD04 checks, failures ",errors)
	quit(1 if errors else 0)
