extends RefCounted
## Layout data uses model mm. World positions use tabletop metres.
## Vehicle assets and their running gear keep prototype metres in local space.
const US_N := 160.0
const N_GAUGE_MM := 9.0  # Inner faces. Independent of prototype gauge / scale.
const MM_PER_M := 1000.0

var denominator: float

func _init(scale_denominator: float = US_N) -> void:
	assert(is_finite(scale_denominator) and scale_denominator > 0.0)
	denominator = scale_denominator

func prototype_m_to_mm(metres: float) -> float:
	return metres * MM_PER_M / denominator

func mm_to_prototype_m(mm: float) -> float:
	return mm * denominator / MM_PER_M

static func mm_to_world(mm: float) -> float:
	return mm / MM_PER_M

static func world_to_mm(metres: float) -> float:
	return metres * MM_PER_M

static func distance_m(signed_kmh: float, seconds: float) -> float:
	return signed_kmh / 3.6 * seconds

func speed_mm_s(signed_kmh: float) -> float:
	return prototype_m_to_mm(distance_m(signed_kmh, 1.0))

func travel_seconds(length_mm: float, signed_kmh: float) -> float:
	if length_mm == 0.0:
		return 0.0
	if signed_kmh == 0.0:
		return INF
	return absf(length_mm / speed_mm_s(signed_kmh))

func vehicle_transform(pose_mm: Transform3D) -> Transform3D:
	# Apply scale once above the GLB. Never scale an already scaled translation.
	return Transform3D(pose_mm.basis.scaled(Vector3.ONE / denominator), pose_mm.origin / MM_PER_M)
