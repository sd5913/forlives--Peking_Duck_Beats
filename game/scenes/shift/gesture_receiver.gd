extends Node
## Local-only raw finger counts. No camera frames or remote network access.
signal gesture_triggered(number: int)
signal status_changed(message: String)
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
}
var gate := Gate.new()
var peer := PacketPeerUDP.new()
var listening := false
var latest_number := -1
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
		elif data.get("type") == "status":
			_set_status(str(data.get("message", "")))
	if age > 0.8:
		latest_number = -1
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
		gate.invalidate()
		_set_status("Camera stopped · use action cards or keyboard")
		return
	if not listening:
		_set_status("Camera port unavailable")
		return
	var environment := ProjectSettings.globalize_path("res://../.venv-gesture")
	var python := environment.path_join("Scripts/python.exe" if OS.get_name() == "Windows" else "bin/python")
	var script := ProjectSettings.globalize_path("res://../tools/shift_camera.py")
	if not FileAccess.file_exists(python) or not FileAccess.file_exists(script):
		_set_status("Camera setup missing · see docs/technical/SHIFT-FLOW.md")
		return
	camera_pid = OS.create_process(python, PackedStringArray([script]))
	_set_status("Camera starting · allow access if prompted" if camera_pid > 0 else "Camera could not start")


func _set_status(text: String) -> void:
	if text != status_en:
		status_en = text
		status = _localize(text)
		status_changed.emit(status)


func _exit_tree() -> void:
	if camera_pid > 0 and OS.is_process_running(camera_pid):
		OS.kill(camera_pid)
	peer.close()
