extends RefCounted
## Keep raw values for the UI. Only round when building the clipboard text.

const TITLES := {"A":"现行画面", "B":"仅 Forward+", "C":"摄影＋景深", "D":"摄影无景深"}
const VIEWS := {"ride":"跟车", "curve":"弯道", "low":"贴轨"}
const STATUS := {"partial":"部分完成", "complete":"已完成", "interrupted":"已中断"}
const METHODS := {"gl_compatibility":"Compatibility", "forward_plus":"Forward+"}
const VSYNC := {0:"关闭", 1:"开启", 2:"自适应", 3:"邮箱模式"}

static func rows(data: Dictionary) -> Array:
	var output := []
	for run in data.runs:
		var m: Dictionary = run.metrics
		output.append({
			"key":run.key, "title":TITLES[run.key], "fps":float(m.fps),
			"p95_ms":float(m.p95_ms), "p99_ms":float(m.p99_ms), "mib":float(run.mib)
		})
	return output

static func _line(label: String, sample: Dictionary) -> String:
	var m: Dictionary = sample.metrics
	var memory := "%.1f" % sample.mib if sample.mib > 0 else "不可用"
	if m.n == 0:
		return "%s｜无有效帧｜估算显存 %s" % [label, memory]
	return "%s｜%.1f｜%.2f / %.2f / %.2f / %.2f｜%d / %d｜%s" % [
		label, m.fps, m.p50_ms, m.p95_ms, m.p99_ms, m.max_ms, m.over_33_ms, m.n, memory
	]

static func summary(data: Dictionary) -> String:
	var lines := PackedStringArray()
	if data.smoke:
		lines.append("【仅供流程自检，非性能成绩】")
	lines.append("铁路沙盘 PP02b %s · %s · 测试编号 %s" % [
		data.version, STATUS[data.status], data.session
	])
	lines.append("%s · %s" % [data.os, data.size])
	if not data.note.is_empty():
		lines.append(data.note)
	for r in data.renderers:
		lines.append("%s / %s · GPU %s · 垂直同步%s · 首帧 %.1f ms · 读档 %.1f ms" % [
			METHODS.get(r.method, r.method), r.driver, r.gpu, VSYNC.get(int(r.vsync), "未知"),
			r.first_frame_ms, r.restore_ms
		])
	if data.runs.is_empty():
		lines.append("暂无帧率数据")
	else:
		lines.append("")
		lines.append("方案与机位｜平均帧率 (FPS)｜P50 / P95 / P99 / 最长帧时间 (ms)｜超过 33 ms 的帧数 / 总帧数｜估算显存 (MiB)")
		for run in data.runs:
			lines.append(_line("%s %s" % [run.key,TITLES[run.key]], run))
			for view in run.views:
				lines.append(_line("  "+VIEWS[view.name], view))
	return "\n".join(lines)
