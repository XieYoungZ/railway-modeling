extends SceneTree

const Metrics := preload("res://tests/pp02b_metrics.gd")
var failures := 0
var checks := 0

func check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		printerr("FAIL ", label)

func _initialize() -> void:
	var empty := Metrics.summarize(PackedInt64Array())
	check(empty == {"n": 0, "fps": 0.0, "p50_ms": 0.0, "p95_ms": 0.0,
		"p99_ms": 0.0, "max_ms": 0.0, "over_33_ms": 0}, "empty run")
	check(Metrics.summarize(PackedInt64Array([-5, 0])) == empty, "no positive intervals")

	var one := Metrics.summarize(PackedInt64Array([0, 12_500, -1]))
	check(one.n == 1 and one.fps == 80.0, "only valid intervals contribute")
	check(one.p50_ms == 12.5 and one.p95_ms == 12.5 and one.p99_ms == 12.5
		and one.max_ms == 12.5 and one.over_33_ms == 0, "single sample in milliseconds")

	var mixed := PackedInt64Array([33_001, 10_000, 33_000, 10_000])
	var original := mixed.duplicate()
	var stats := Metrics.summarize(mixed)
	check(mixed == original, "preserve chronological order")
	check(stats.n == 4 and is_equal_approx(stats.fps, 4_000_000.0 / 86_001.0),
		"FPS uses total elapsed time")
	check(stats.p50_ms == 10.0 and stats.max_ms == 33.001, "nearest rank with duplicates")
	check(stats.over_33_ms == 1, "count only frames strictly over 33 ms")

	var descending := PackedInt64Array()
	for i in range(100, 0, -1):
		descending.append(i * 1000)
	stats = Metrics.summarize(descending)
	check(stats.p50_ms == 50.0 and stats.p95_ms == 95.0 and stats.p99_ms == 99.0,
		"sort before computing percentiles")
	check(stats.max_ms == 100.0 and stats.over_33_ms == 67, "tail count and maximum")
	descending.append(101_000)
	stats = Metrics.summarize(descending)
	check(stats.p50_ms == 51.0 and stats.p95_ms == 96.0 and stats.p99_ms == 100.0,
		"round fractional ranks up")
	print("PP02b metrics ", checks, " checks, failures ", failures)
	quit(1 if failures else 0)
