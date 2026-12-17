extends RefCounted
## Analytic reference only. Distance zero is the near edge (+Z) facing +X.
## Positive distance turns left. Reverse travel preserves the A-end orientation.
var radius_mm: float
var length_mm: float:
	get: return TAU * radius_mm

func _init(radius: float) -> void:
	assert(is_finite(radius) and radius > 0.0)
	radius_mm = radius

func sample_mm(signed_mm: float) -> Transform3D:
	# Wrap only the local coordinate, never the odometer or wheel phase.
	var angle := fposmod(signed_mm, length_mm) / radius_mm
	var heading := Basis(Vector3.UP, angle)
	return Transform3D(heading, heading.z * radius_mm)
