extends RefCounted
## Summarize completed frame intervals after the timed run. Keep the caller's order.

static func summarize(frame_us: PackedInt64Array) -> Dictionary:
	var durations := PackedInt64Array()
	var elapsed_us := 0.0
	var slow := 0
	for us in frame_us:
		if us <= 0:
			continue
		durations.append(us)
		elapsed_us += us
		if us > 33_000:
			slow += 1

	var n := durations.size()
	if n == 0:
		return {"n": 0, "fps": 0.0, "p50_ms": 0.0, "p95_ms": 0.0,
			"p99_ms": 0.0, "max_ms": 0.0, "over_33_ms": 0}

	# Nearest-rank percentiles, consistent with photo_study.gd.
	durations.sort()
	return {
		"n": n,
		"fps": n * 1_000_000.0 / elapsed_us,
		"p50_ms": durations[ceili(0.50 * n) - 1] / 1000.0,
		"p95_ms": durations[ceili(0.95 * n) - 1] / 1000.0,
		"p99_ms": durations[ceili(0.99 * n) - 1] / 1000.0,
		"max_ms": durations[n - 1] / 1000.0,
		"over_33_ms": slow,
	}
