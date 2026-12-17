extends Node
## The application owns one player library and opens at most one live simulation.
const Library := preload("res://scripts/core/board_library.gd")
const Home := preload("res://scripts/ui/home.gd")
const Workshop := preload("res://scenes/workshop.tscn")
const Save := preload("res://scripts/core/starter_save.gd")
const DisplayPreferences := preload("res://scripts/core/display_preferences.gd")
const SettingsPanel := preload("res://scripts/ui/display_settings.gd")
const Style := preload("res://scripts/ui/dcc_style.gd")
const ERRORS := {
	"name":"请输入 1 至 24 个字符的沙盘名称，避免特殊符号。",
	"duplicate":"已有同名沙盘，换个名字即可保留两张沙盘。",
	"profile":"玩家资料异常，请先检查存档。",
	"kit":"请先领取首盒。",
	"layout":"初始布局不可用，请选择其他布局。",
	"save":"写入失败，请检查存储空间后重试。"
}
var library := Library.new()
var home: Control
var board: Node
var pending_path := ""
var transition := false
var closing := false
var storage: JavaScriptObject
var preferences := DisplayPreferences.new()
var display: Dictionary
var settings: CanvasLayer

func _ready() -> void:
	get_tree().auto_accept_quit = false
	if OS.has_feature("web"):
		storage = JavaScriptBridge.get_interface("railwayStorage")
	display = preferences.load_saved()
	Style.light = display.light
	preferences.apply(get_window(),display)
	_show_home()

# The same modal owns input on either screen. Suspending the scene also pauses
# traction, audio and autosaves, without rewriting the current train state.
func _settings() -> void:
	if transition or settings or (home and home.screen != "home"):
		return
	if board:
		board.ui.pack.cancel()
		board.process_mode = PROCESS_MODE_DISABLED
	else:
		home.process_mode = PROCESS_MODE_DISABLED
	settings = SettingsPanel.new()
	add_child(settings)
	settings.theme_changed.connect(_refresh_theme)
	settings.save_requested.connect(_save_settings)
	settings.cancelled.connect(_close_settings)
	settings.setup(preferences,display)

func _refresh_theme() -> void:
	if home:
		home.refresh_theme()
	if board:
		board.ui.refresh_theme()

func _save_settings(data: Dictionary) -> void:
	transition = true
	var ok := Save.is_persistent() and preferences.save(data)
	if ok and not await _sync_disk():
		# Do not leave an unconfirmed in-memory write to flush on a later save.
		preferences.save(display)
		ok = false
	transition = false
	if not ok:
		settings.save_failed()
		return
	display = data
	_close_settings()

func _close_settings() -> void:
	settings.hide()
	settings.queue_free()
	settings = null
	if board:
		board.process_mode = PROCESS_MODE_INHERIT
		board.refresh()
	else:
		home.process_mode = PROCESS_MODE_INHERIT

func _show_home(kit_only := false) -> void:
	home = Home.new()
	add_child(home)
	home.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	var items: Array = [] if kit_only else library.scan()
	home.setup(library,items,kit_only)
	home.settings_requested.connect(_settings)
	home.open_requested.connect(_open)
	home.create_requested.connect(_create)
	home.resume_create.connect(_retry)
	home.kit_requested.connect(_claim)
	home.expansion_requested.connect(_claim.bind(true))
	home.back_to_workshop.connect(_cancel_kit)

func _dismiss_home() -> void:
	home.hide()
	home.set_process_input(false)
	home.queue_free()
	home = null

func _busy(value: bool) -> void:
	transition = value
	if home:
		home.busy = value
		home.process_mode = PROCESS_MODE_DISABLED if value else PROCESS_MODE_INHERIT
		home.warn("保存中…" if value else "")

func _sync_disk() -> bool:
	if not Save.is_persistent():
		return false
	if storage:
		storage.flush()
		while storage.pending:
			await get_tree().process_frame
		return not storage.failed
	if OS.has_feature("web"):
		JavaScriptBridge.force_fs_sync()
	return true

func _can_write() -> bool:
	if transition:
		return false
	if Save.is_persistent():
		return true
	home.warn("浏览器未启用本地存储，无法保存。请检查浏览器设置。")
	return false

func _claim(expansion := false) -> void:
	if not _can_write():
		return
	_busy(true)
	var ok := library.claim_expansion() if expansion else library.claim_kit()
	if ok:
		ok = await _sync_disk()
	_busy(false)
	if not ok:
		home.warn(ERRORS.save)
		return
	if board:
		_cancel_kit()
		board.builder.mode(false)
	else:
		home.show_page(home.screen if expansion else home.previous)
		home.warn("免费扩展已加入收藏。每张沙盘可多用 2 节 S124PC 和 1 张站前长椅。" if expansion else "M1-PC 已加入收藏。每张沙盘均可使用整套轨件。")
		home.message_box.add_theme_color_override("font_color",Home.Finish.AMBER)

func _create(title: String, layout: String, creative: bool, vehicle: bool, ground := "maple") -> void:
	if not _can_write():
		return
	_busy(true)
	var result := library.create_board(title,layout=="oval",creative,layout=="maple",ground)
	_busy(false)
	if result.error:
		home.warn(ERRORS.get(result.error,ERRORS.save))
		return
	pending_path = result.path
	home.using_vehicle = vehicle
	await _retry()

func _retry() -> void:
	if transition or not pending_path:
		return
	_busy(true)
	var ok := await _sync_disk()
	_busy(false)
	if not ok:
		home.retry_create = true
		home.show_page("new")
		return
	var path := pending_path
	pending_path = ""
	home.retry_create = false
	_open(path,home.using_vehicle)

func _open(path: String, vehicle: bool) -> void:
	if transition or board:
		return
	# Validate again at the point of use. Never silently open a substitute.
	var item := {}
	for entry in library.scan():
		if entry.path == path:
			item = entry
			break
	if item.is_empty() or not item.session:
		home.boards = library.scan()
		home.show_page("load")
		home.warn("未能打开该沙盘，原有进度已保留。")
		return
	transition = true
	_dismiss_home()
	board = Workshop.instantiate()
	board.library = library
	board.save_path = item.path
	board.board_name = item.name
	board.board_status = item.status
	board.session = item.session
	board.settings_requested.connect(_settings)
	board.home_requested.connect(_leave)
	board.kit_requested.connect(_offer_kit)
	add_child(board)
	if not board.read_only:
		if vehicle and board.on_rails():
			board.ui.message("RS-1 已在这张沙盘上")
		elif vehicle and board.placed:
			board.placement.begin()
		elif vehicle:
			board.ui.message("请先铺轨，再从车辆栏放车")
		elif board.placed and not board.on_rails():
			board.ui.message("将 RS-1 拖到轨道上，按 F 翻转")
	transition = false

func _offer_kit() -> void:
	if home or transition or board.read_only:
		return
	board.process_mode = PROCESS_MODE_DISABLED
	board.hide()
	board.ui.hide()
	_show_home(true)

func _cancel_kit() -> void:
	if transition or not board:
		return
	_dismiss_home()
	board.show()
	board.ui.show()
	board.process_mode = PROCESS_MODE_INHERIT
	board.refresh()

func _leave() -> void:
	if transition or not board:
		return
	transition = true
	# Freeze simulation, including input, until the browser confirms the write.
	board.process_mode = PROCESS_MODE_DISABLED
	if not board.read_only:
		board.ui.message("正在保存沙盘…")
		var written: bool = board.save_now()
		while board._awaiting_disk:
			await get_tree().process_frame
		if not written or board.save_warning:
			board.process_mode = PROCESS_MODE_INHERIT
			board.ui.message("保存失败，仍在原沙盘，请重试")
			transition = false
			closing = false
			return
	board.dirty = false
	board.queue_free()
	board = null
	if closing:
		get_tree().quit()
		return
	transition = false
	_show_home()

func _notification(what: int) -> void:
	if what != NOTIFICATION_WM_CLOSE_REQUEST or transition:
		return
	if settings:
		settings.cancel()
	if not board:
		get_tree().quit()
		return
	closing = true
	if home:
		_cancel_kit()
	_leave()
