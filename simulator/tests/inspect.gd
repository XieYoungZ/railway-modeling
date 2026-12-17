## Run from the project root with godot --headless --script tests/inspect.gd.
extends SceneTree
var failed := false

func _initialize() -> void:
	call_deferred("run")

func check(condition: bool, message: String) -> void:
	if not condition:
		push_error(message)
		failed = true

func inspect_stock(app: Node, i: int) -> void:
	var spec: Dictionary = app.stock[i]
	check(spec.id==["cnw_1066", "prr_4935"][i],"GD04 vehicle order")
	check(spec.gauge_mm==1435,"Prototype gauge")
	check(absf(spec.coupler_span_m-app.span)<0.0001,"Catalog span")
	check(app.hud.title.text==spec.name,"Catalog name")
	var mats := {}
	var ntris := 0
	var textured := 0
	var meshes := app.train.find_children("*","MeshInstance3D",true,false) as Array
	for n in meshes:
		for j in n.mesh.get_surface_count():
			var m = n.get_active_material(j)
			mats[m.resource_name] = m
			ntris += int(n.mesh.surface_get_array_index_len(j)/3.0)
	for m in mats.values():
		if m.albedo_texture:
			textured += 1
			check(m.albedo_texture.get_size()==Vector2(4096,2048),"Missing 4K texture")
			print(m.resource_name, "  ", m.albedo_texture.get_size())
	check(textured==[1,2][i],"Texture count")
	check(meshes.size()==[404,639][i],"Mesh count")
	check(mats.size()==[22,31][i],"Material count")
	check(ntris==[167124,164342][i],"Triangle count")
	check(absf(app.span-[16.75765,24.2316][i])<0.0001,"Coupler span")
	for key in ["Coupling_Point_A","Coupling_Point_B"]:
		var coupler = app.train.find_child(key,true,false)
		check(absf(coupler.global_position.y-spec.coupler_height_m)<0.0001,"Catalog coupler height")
		check(absf(coupler.global_position.y-0.88)<0.0001,"Coupler height")
	var wheels = app.train.find_children("Wheelset_*" if i==0 else "Axle?*", "Node3D", true, false)
	var count := 0
	for w in wheels:
		if i==1 and not (w.name.begins_with("AxleA") or w.name.begins_with("AxleB")):
			continue
		var expected := 0.508 if i==0 else (0.4572 if "P" in w.name else 0.7239)
		check(absf(w.global_position.y-expected)<0.0001,"Axle centre height "+str(w.name))
		check(w.name in spec.wheelsets,"Catalog wheelset")
		count += 1
	check(count==spec.wheelsets.size(),"Catalog axle count")
	check(count==[4,10][i],"Axle count")
	print("Stock ",i," meshes=",meshes.size()," materials=",mats.size()," triangles=",ntris," axles=",count)

func run() -> void:
	var app = load("res://scenes/main.tscn").instantiate()
	root.add_child(app)
	var heads = app.stage.find_children("RailHead*","MeshInstance3D",false,false)
	check(heads.size()==2,"Rail head count")
	check(absf(absf(heads[0].position.z-heads[1].position.z)-heads[0].mesh.size.z-1.435)<0.00001,"Gauge")
	check(absf(heads[0].position.y + 0.5*heads[0].mesh.size.y)<0.00001,"Rail top")
	var folder := OS.get_environment("RAIL_SHOTS")
	for i in 2:
		app.hud.stock.get_child(i).pressed.emit()
		inspect_stock(app,i)
		for id in 5:
			app.hud.views.get_child(id).pressed.emit()
			check(app.preset==id and app.camera.transform.is_finite(),"Camera preset")
			if id==4:
				check(app.focus.is_equal_approx(app.train.find_child("Coupling_Point_A",true,false).global_position),"A-end focus")
			if folder and DisplayServer.get_name()!="headless":
				await RenderingServer.frame_post_draw
				var path = folder.path_join("train%d-view%d.png" % [i,id])
				check(root.get_texture().get_image().save_png(path)==OK,"Save screenshot")
		app.view(0)
		var start = app.camera.transform
		app.adjust(Vector2(26,9),0.75,false)
		check(app.preset==-1 and not start.is_equal_approx(app.camera.transform),"Rotate and zoom")
		var focus = app.focus
		app.adjust(Vector2(-18,7),1,true)
		check(not focus.is_equal_approx(app.focus),"Pan")
		app.view(0)
		check(start.is_equal_approx(app.camera.transform),"Camera reset")
		app.hud.light.pressed.emit()
		check(app.warm,"Warm light")
		app.hud.light.pressed.emit()
		check(not app.warm,"Neutral light")
	app.select_train(0)
	check(app.current==0,"Switch back")
	print("FAIL" if failed else "PASS GD01-03")
	quit(1 if failed else 0)
