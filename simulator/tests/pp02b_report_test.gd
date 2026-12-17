extends SceneTree

const Report := preload("res://tests/pp02b_report.gd")
var checks := 0
var failures := 0

func check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		printerr("FAIL ", label)

func _initialize() -> void:
	var metrics := {"n":300, "fps":60.123, "p50_ms":16.3, "p95_ms":19.987,
		"p99_ms":28.74, "max_ms":57.3, "over_33_ms":2}
	var run := {"key":"A", "metrics":metrics, "mib":0, "views":[]}
	var data := {"version":"0.2.1-pp02b.1", "session":"003718", "os":"Windows",
		"size":"1920 × 1080", "smoke":false, "status":"partial", "note":"",
		"renderers":[{"method":"gl_compatibility", "driver":"opengl3", "gpu":"GPU A",
			"first_frame_ms":502.4, "restore_ms":6.2, "vsync":0}], "runs":[run]}
	var snapshot := data.duplicate(true)
	var rows := Report.rows(data)
	var text := Report.summary(data)
	check(rows == [{"key":"A", "title":"现行画面", "fps":60.123, "p95_ms":19.987,
		"p99_ms":28.74, "mib":0.0}] and typeof(rows[0].mib) == TYPE_FLOAT, "raw A row")
	check(data == snapshot, "read only")
	check(text.contains("部分完成") and text.contains("003718") and text.contains(data.version),
		"partial status, session and version")
	check(text.contains("Windows · 1920 × 1080") and text.contains("GPU A"), "device and size")
	check(text.contains("Compatibility / opengl3") and text.contains("垂直同步关闭")
		and text.contains("首帧 502.4 ms · 读档 6.2 ms"), "renderer startup")
	check(text.contains("A 现行画面｜60.1｜16.30 / 19.99 / 28.74 / 57.30｜2 / 300｜不可用"),
		"rounded frame times and slow count, unavailable memory")
	check(not text.contains("Forward+") and not text.contains("自检"), "only measured A")

	data.status = "complete"
	data.renderers.append({"method":"forward_plus", "driver":"vulkan", "gpu":"GPU B",
		"first_frame_ms":800, "restore_ms":5, "vsync":1})
	for key in ["B","C","D"]:
		var extra := run.duplicate(true)
		extra.key = key
		extra.mib = 245.24
		for camera in ["ride","curve","low"]:
			extra.views.append({"name":camera, "metrics":metrics, "mib":221.08})
		data.runs.append(extra)
	# Persisted JSON can contain floats even for frame counts and enums.
	data = JSON.parse_string(JSON.stringify(data))
	rows = Report.rows(data)
	text = Report.summary(data)
	check(rows.size()==4 and rows[1].title=="仅 Forward+" and rows[2].title=="摄影＋景深"
		and rows[3].title=="摄影无景深" and is_equal_approx(rows[3].mib,245.24), "four UI rows")
	check(text.contains("已完成") and text.contains("Forward+ / vulkan · GPU GPU B · 垂直同步开启"),
		"second renderer and JSON numeric types")
	check(text.count("跟车")==3 and text.count("弯道")==3 and text.count("贴轨")==3
		and text.count("221.1")==9 and text.count("245.2")==3, "individual camera samples")

	data.smoke = true
	data.note = "用户停止测试"
	data.status = "interrupted"
	data.runs.clear()
	data.renderers.clear()
	text = Report.summary(data)
	check(text.begins_with("【仅供流程自检，非性能成绩】"), "smoke warning on first line")
	check(text.contains("已中断") and text.contains(data.note), "interrupted with reason")
	check(Report.rows(data).is_empty() and text.contains("暂无帧率数据"), "empty results")
	run.metrics.n = 0
	data.runs.append(run)
	check(Report.summary(data).contains("无有效帧"), "no positive intervals")
	print("PP02b report ", checks, " checks, failures ", failures)
	quit(1 if failures else 0)
