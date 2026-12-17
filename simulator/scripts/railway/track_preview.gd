extends Node3D
## A movable copy of the actual section. Only the preview owns these nodes
## and materials, so a change of colour cannot affect installed track.
const Track := preload("res://scripts/railway/pc_track.gd")
const TINT := {
	"free": Color("319763"),
	"snap": Color("43edb8"),
	"closed": Color("ffb222"),
	"invalid": Color("f33735"),
}
var _track: Track
var _sections := {}
var _finishes := {}
var _active: Node3D
var _state := ""

func setup(track: Node3D) -> void:
	hide()
	for section in _sections.values():
		section.free()
	_sections.clear()
	_finishes.clear()
	_active = null
	_state = ""
	_track = track as Track

func show_piece(code: String, pose: Transform3D, state: String) -> void:
	var specs: Dictionary = Track.Route.DATA.data.pieces
	if not is_instance_valid(_track) or not specs.has(code) or not TINT.has(state):
		hide()
		return
	if not _sections.has(code):
		_sections[code] = _build(specs[code])
		_state = "" # The new section may introduce a new finish.
	if _active != _sections[code]:
		if _active:
			_active.hide()
		_active = _sections[code]
		_active.show()
	if _state != state:
		_state = state
		_paint(TINT[state])
	transform = pose
	show()

func _build(info: Dictionary) -> Node3D:
	var radius: float = info.get("radius_m", 0.0)
	var length: float = radius * deg_to_rad(info.angle_deg) if radius else info.length_m
	var section := _track.segment({"radius": radius, "length": length, "info": info})
	# Leave the pose exact for endpoint guides. Lift the ghost off coincident rails.
	section.position.y = 0.04
	for item in section.get_children():
		var source: Material
		if item is MultiMeshInstance3D:
			source = item.multimesh.mesh.surface_get_material(0)
		else:
			source = item.get_active_material(0)
		if not _finishes.has(source):
			_finishes[source] = _finish(source)
		item.material_override = _finishes[source]
		item.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(section)
	return section

func _finish(source: Material) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	# Transparent batches are sorted by their centres. Draw the bed and ties
	# first even when the camera looks along a long section.
	if source == _track.ballast:
		mat.render_priority = -4
		mat.emission_enabled = true
		mat.emission_energy_multiplier = 0.18
	else:
		mat.metallic = source.metallic
		mat.roughness = source.roughness
		if source == _track.concrete:
			mat.render_priority = -3
		elif source == _track.clip:
			mat.render_priority = -2
		elif source == _track.web:
			mat.render_priority = -1
		elif source == _track.steel:
			mat.render_priority = 1
	return mat

func _paint(tint: Color) -> void:
	for source in _finishes:
		var mat: StandardMaterial3D = _finishes[source]
		if source == _track.ballast:
			mat.albedo_color = Color(tint, 0.78)
			mat.emission = tint
		elif source == _track.steel:
			mat.albedo_color = Color(Color("f1f9ff").lerp(tint, 0.12), 0.98)
		else:
			var blend := 0.45 if source == _track.concrete or source == _track.deck else 0.16
			mat.albedo_color = Color(source.albedo_color.lerp(tint, blend), 0.92)
