extends SceneTree
## PP01 probes only. Use a temporary 17-piece recipe and a disposable save.
const Route := preload("res://scripts/railway/starter_route.gd")
const Audio := preload("res://scripts/audio/train_audio.gd")
const Save := preload("res://scripts/core/starter_save.gd")
const Track := preload("res://scripts/railway/pc_track.gd")
var failures := 0

func _initialize() -> void:
	call_deferred("run")

func check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		printerr("FAIL ", message)

func loop(kit: String) -> Route:
	var route := Route.new()
	route.build(kit)
	var track := Track.new()
	root.add_child(track)
	track.build(route)
	var poses := []
	for piece in track.pieces:
		poses.append(piece.transform)
	check(route.broken_joint(poses) == -1, kit + " closure")
	print("%s: %d pieces, %.6f m, %.6f s at 36 km/h" % [kit,poses.size(),route.length,route.length/10.0])
	track.free()
	return route

func parallel(inner: Route, outer: Route) -> void:
	# Corresponding straight pieces have the same fraction and curved pieces
	# subtend the same angle. Comparing equal total travel would misalign them.
	check(inner.parts.size() == outer.parts.size(), "matching piece count")
	var spacing := inner.units.mm_to_prototype_m(Route.DATA.data.parallel_centres_mm)
	var error := 0.0
	var drift := 0.0
	for i in inner.parts.size():
		var a := inner.parts[i]
		var b := outer.parts[i]
		for k in 100:
			var s: float = a.start + a.length*k/100.0
			var t: float = b.start + b.length*k/100.0
			error = maxf(error, absf(inner.sample(s).distance_to(outer.sample(t))-spacing))
			drift = maxf(drift, outer.sample(s).distance_to(outer.sample(t)))
	check(error < 0.0001, "parallel centre spacing")
	print("Spacing %.2f m, max error %.9f m, same-distance drift %.6f m" % [spacing,error,drift])

func crossings(route: Route) -> void:
	var audio := Audio.new()
	root.add_child(audio)
	audio.setup(route,route.straight*0.31)
	for direction in [1,-1]:
		var before := audio.hits_played
		audio.update_sound(1.0,true,false,0,0,10,0)
		for i in range(1,3211):
			audio.update_sound(route.length/32100.0,true,false,36,direction*route.length*i/3210.0,10,0)
		var hits := audio.hits_played-before
		check(hits == 4 * route.parts.size(),"axle crossings")
		print("%d pieces, direction %+d, impacts %d" % [route.parts.size(),direction,hits])
	audio.free()

func run() -> void:
	var m1 := loop("M1-PC")
	parallel(loop("V5-PC"),m1)
	parallel(m1,loop("V6-PC"))
	var ovals: Dictionary = Route.DATA.data.ovals
	var alt: Dictionary = ovals["M1-PC"].duplicate(true)
	alt.near_left_to_right[0] = "S124PC"
	alt.near_left_to_right.insert(1,"S124PC")
	ovals["_pp01_test"] = alt
	var edited := loop("_pp01_test")
	ovals.erase("_pp01_test")
	check(edited.parts.size() == 17 and absf(m1.length-edited.length)<1e-6, "equal length replacement")
	var delta := 0.0
	for i in 2000:
		var s := m1.length*i/2000.0
		delta = maxf(delta,m1.sample(s).distance_to(edited.sample(s)))
	print("Maximum centreline difference %.9f m" % delta)
	check(delta < 0.0001,"same centreline")
	crossings(m1)
	crossings(edited)
	var slot := "user://pp01_probe_%d.cfg" % Time.get_ticks_usec()
	var state := {"stage":3,"placed":17,"speed":36.0,"direction":1,"running":true,
		"meters":126.5,"muted":false,"n_units":false,"following":true,"zoom":5.6,
		"yaw":0.35,"tilt":0.42,"focus":Vector3.ZERO}
	check(Save.write_state(slot,edited,state),"save custom layout")
	check(Save.read_state(slot,edited,96.5) == state,"read with matching layout")
	# Diagnostic only. A future reader may be able to rebuild from the slot.
	print("17-piece save accepted with default M1-PC: ",Save.read_state(slot,m1,96.5) == state)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(slot))
	print("PP01 failures ",failures)
	quit(1 if failures else 0)
