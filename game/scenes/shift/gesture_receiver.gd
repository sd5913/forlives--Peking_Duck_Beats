extends Node
## Local-only finger counts and landmarks. Camera frames stay in the Python worker.
signal gesture_triggered(number: int)
signal status_changed(message: String)
signal hand_changed(landmarks: Array)
const Gate = preload("res://scenes/shift/gesture_gate.gd")
const STATUS_ZH := {
	"Camera off · use action cards or keyboard": "摄像头关闭 · 可用操作卡或键盘",
	"Camera port unavailable; mouse and keyboard remain available.": "摄像头端口不可用；鼠标和键盘仍可使用。",
	"Camera signal lost · mouse and keyboard available": "摄像头信号丢失 · 鼠标和键盘可用",
	"Camera stopped · use action cards or keyboard": "摄像头已停止 · 可用操作卡或键盘",
	"Camera port unavailable": "摄像头端口不可用",
	"Camera setup missing · see docs/technical/SHIFT-FLOW.md": "摄像头配置缺失 · 见 docs/technical/SHIFT-FLOW.md",
	"Camera starting · allow access if prompted": "摄像头启动中 · 如提示请允许访问",
	"Camera could not start": "摄像头无法启动",
	"Camera process exited · check camera access and setup": "摄像头程序已退出 · 请检查权限与配置",
	"Web camera bridge unavailable · use desktop Godot": "网页版暂不支持摄像头连接 · 请使用桌面版 Godot",
}
var gate := Gate.new()
var peer := PacketPeerUDP.new()
var listening := false
var latest_number := -1
var hand_landmarks: Array = []
var hand_side := ""
var _has_camera_sample := false
var _startup_elapsed := 0.0
var age := 100.0
var camera_pid := -1
var language := "en"
var status_en := "Camera off · use action cards or keyboard"
var status := "Camera off · use action cards or keyboard"
var enabled := true


func _ready() -> void:
	listening = peer.bind(4243, "127.0.0.1") == OK
	if not listening:
		_set_status("Camera port unavailable; mouse and keyboard remain available.")


func set_language(value: String) -> void:
	if language == value:
		return
	language = value
	status = _localize(status_en)
	status_changed.emit(status)


func _localize(text: String) -> String:
	return STATUS_ZH.get(text, text) if language == "zh" else text


func invalidate() -> void:
	gate.invalidate()


func _process(delta: float) -> void:
	age += delta
	_startup_elapsed += delta
	if camera_pid > 0 and not OS.is_process_running(camera_pid):
		camera_pid = -1
		latest_number = -1
		gate.invalidate()
		_clear_hand()
		if status_en.begins_with("Camera starting") or status_en.begins_with("Camera connected"):
			_set_status("Camera process exited · check camera access and setup")
	var processed := 0
	while listening and peer.get_available_packet_count() > 0 and processed < 64:
		processed += 1
		var packet := peer.get_packet()
		if packet.size() > 1024:
			continue
		var data = JSON.parse_string(packet.get_string_from_utf8())
		if not data is Dictionary:
			continue
		if data.get("type") == "sample" and data.get("number") is float:
			var raw := float(data.number)
			if raw == floorf(raw) and raw >= -1 and raw <= 5:
				latest_number = int(raw)
				age = 0.0
				_has_camera_sample = true
				if status_en.begins_with("Camera signal lost"):
					_set_status("Camera connected · show a stable gesture; lower hand between actions")
				var side := str(data.get("side", ""))
				hand_side = side if side in ["Left", "Right"] else ""
				_accept_hand(data.get("hand", []))
		elif data.get("type") == "status":
			_set_status(str(data.get("message", "")))
	if age > 0.8 and (_has_camera_sample or _startup_elapsed > 8.0):
		latest_number = -1
		_clear_hand()
		if camera_pid > 0:
			_set_status("Camera signal lost · mouse and keyboard available")
	if not enabled:
		gate.invalidate()
		return
	var action := gate.sample(latest_number, minf(delta, 0.1))
	if action >= 0:
		gesture_triggered.emit(action)


func toggle_camera() -> void:
	if camera_pid > 0 and OS.is_process_running(camera_pid):
		OS.kill(camera_pid)
		camera_pid = -1
		latest_number = -1
		_clear_hand()
		gate.invalidate()
		_set_status("Camera stopped · use action cards or keyboard")
		return
	if not listening:
		_set_status("Camera port unavailable")
		return
	if OS.has_feature("web"):
		_set_status("Web camera bridge unavailable · use desktop Godot")
		return
	var python := _camera_python_path()
	var script := ProjectSettings.globalize_path("res://../tools/shift_camera.py").simplify_path()
	if not FileAccess.file_exists(python) or not FileAccess.file_exists(script):
		_set_status("Camera setup missing · see docs/technical/SHIFT-FLOW.md")
		return
	camera_pid = OS.create_process(python, PackedStringArray([script]))
	age = 0.0
	_startup_elapsed = 0.0
	_has_camera_sample = false
	latest_number = -1
	_clear_hand()
	_set_status("Camera starting · allow access if prompted" if camera_pid > 0 else "Camera could not start")


func restart_camera() -> void:
	# A stale PID must not cause a start followed immediately by a stop.
	if camera_pid > 0 and OS.is_process_running(camera_pid):
		toggle_camera()
	else:
		camera_pid = -1
	toggle_camera()


func preview_status() -> String:
	if _has_camera_sample and age <= 0.8:
		if hand_landmarks.size() == 21 and latest_number >= 0:
			return "Gesture recognized: " + ("Fist" if latest_number == 0 else str(latest_number))
		return "Camera connected · show your hand"
	if camera_pid > 0:
		return "Camera starting…" if not _has_camera_sample and _startup_elapsed < 8.0 else "Camera signal lost · restart camera"
	if status_en.begins_with("Camera off") or status_en.begins_with("Camera stopped"):
		return "Camera off · click Start Camera"
	return "Camera unavailable · hover for details"


func _camera_python_path() -> String:
	var executable := "Scripts/python.exe" if OS.get_name() == "Windows" else "bin/python"
	var configured := OS.get_environment("MAGIC_KITCHEN_CAMERA_PYTHON")
	if not configured.is_empty() and FileAccess.file_exists(configured):
		return configured
	var project_root := ProjectSettings.globalize_path("res://../").simplify_path().trim_suffix("/").trim_suffix("\\")
	var candidates := [
		project_root.path_join(".venv-gesture").path_join(executable),
		project_root.get_base_dir().path_join("forlives--magic_kitchen").path_join(".venv-gesture").path_join(executable),
	]
	for candidate in candidates:
		if FileAccess.file_exists(candidate):
			return candidate
	return ""


func _accept_hand(points: Variant) -> void:
	if not points is Array or points.size() != 21:
		_clear_hand()
		return
	var validated: Array = []
	for item in points:
		if not item is Array or item.size() != 2 or not (item[0] is float or item[0] is int) or not (item[1] is float or item[1] is int):
			_clear_hand()
			return
		var x := float(item[0])
		var y := float(item[1])
		if not is_finite(x) or not is_finite(y) or absf(x) > 2.0 or absf(y) > 2.0:
			_clear_hand()
			return
		validated.append(Vector2(x, y))
	hand_landmarks = validated
	hand_changed.emit(hand_landmarks)


func _clear_hand() -> void:
	hand_side = ""
	if hand_landmarks.is_empty():
		return
	hand_landmarks = []
	hand_changed.emit(hand_landmarks)


func _set_status(text: String) -> void:
	if text != status_en:
		status_en = text
		status = _localize(text)
		status_changed.emit(status)


func _exit_tree() -> void:
	if camera_pid > 0 and OS.is_process_running(camera_pid):
		OS.kill(camera_pid)
	peer.close()
