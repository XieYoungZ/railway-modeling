extends SceneTree
const Save := preload("res://scripts/core/starter_save.gd")
const Route := preload("res://scripts/railway/starter_route.gd")
const MAX_SPEED := 96.5
var path := "user://test_starter_%s.cfg" % Time.get_ticks_usec()
var route := Route.new()
var failures := 0
var tests := 0

func check(ok: bool, label: String) -> void:
	tests += 1
	if not ok:
		failures += 1
		printerr("FAIL ",label)

func load_state() -> Dictionary:
	return Save.read_state(path, route, MAX_SPEED)

func _initialize() -> void:
	route.build()
	check(load_state().is_empty(),"no slot")
	var old := ConfigFile.new()
	old.set_value("kits","M1-PC",true)
	check(old.save(path)==OK and load_state()=={"legacy":true},"migrate original ownership")

	var state := {"stage":1,"placed":0,"speed":36.0,"direction":1,"running":false,
		"meters":0.0,"muted":false,"n_units":false,"following":false,
		"zoom":1.0,"yaw":-0.13,"tilt":0.82,"focus":Vector3.ZERO}
	check(Save.write_state(path,route,state) and load_state()==state,"tray")
	for amount in route.parts.size():
		state.stage = 2
		state.placed = amount
		check(Save.write_state(path,route,state) and load_state()==state,"build %d"%amount)
	var slot := ConfigFile.new()
	check(slot.load(path)==OK and slot.get_value("save","layout").next.back()==-1,"open end")
	state.merge({"stage":3,"placed":16,"speed":MAX_SPEED,"direction":-1,"running":true,
		"meters":-1234567.890123456,"muted":true,"n_units":true,"following":true,
		"zoom":5.6,"yaw":0.35,"tilt":0.42,"focus":Vector3(1.1234567,0,-2.9876554)},true)
	check(Save.write_state(path,route,state) and load_state()==state,"moving, reversed, camera, audio")
	check(Save.read_state(path,route,60.0).is_empty(),"lower speed limit")
	check(slot.load(path)==OK and slot.get_value("save","layout").next.back()==0,"closed loop")
	route.build("V6-PC")
	check(load_state().is_empty(),"wrong geometry")
	route.build()
	state.running = false
	state.speed = 0.0
	check(Save.write_state(path,route,state) and load_state()==state,"stopped at zero")

	# A failed save must not replace a good slot.
	var invalid := {"stage":99,"placed":15,"direction":0,"meters":NAN,"speed":97.0,
		"zoom":0.0,"yaw":INF,"tilt":-1.0,"focus":Vector3(NAN,0,0),"muted":1}
	for key in invalid:
		var bad := state.duplicate()
		bad[key] = invalid[key]
		check(not Save.write_state(path,route,bad) and load_state()==state, "reject "+key)
	var broken := state.duplicate()
	broken.erase("speed")
	check(not Save.write_state(path,route,broken) and load_state()==state,"missing field")

	# Reject structurally valid files with incompatible or broken content.
	for key in ["vehicle","layout","state"]:
		slot.load(path)
		var backup = slot.get_value("save",key)
		if key == "layout":
			var layout: Dictionary = backup.duplicate(true)
			layout.next[8] = 0
			slot.set_value("save",key,layout)
		else:
			slot.set_value("save",key,"invalid")
		check(slot.save(path)==OK and load_state().is_empty(),"broken "+key)
		slot.set_value("save",key,backup)
		slot.save(path)
	slot.set_value("save","version",Save.VERSION+1)
	check(slot.save(path)==OK and load_state()=={"newer":true},"future version")
	check(not Save.write_state(path,route,state) and load_state()=={"newer":true},"protect newer data")
	check(not FileAccess.file_exists(path+".tmp"),"no stale temp file")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	print("FL09 save checks ",tests,", failures ",failures)
	quit(int(failures>0))
