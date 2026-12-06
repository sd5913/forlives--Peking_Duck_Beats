extends Node
## Local-only finger counts and landmarks. Camera frames stay in the Python worker.
signal gesture_triggered(number: int)
signal status_changed(message: String)
signal hand_changed(landmarks: Array)
signal hands_changed(hands: Array)
## Motion strokes ("slap" / "chop") for the roasting station. Kept separate from
## the finger-count channel so old numeric input and the new gestures coexist.
signal stroke_triggered(kind: String)
signal cooking_triggered(kind: String)
signal sauce_hold_sample(active: bool)
const CookingMotion = preload("res://scenes/shift/cooking_motion.gd")
var cooking_motion := CookingMotion.new()
var cooking_detectors := {"place": cooking_motion, "spread": CookingMotion.new(), "roll": CookingMotion.new()}
var cooking_enabled := false
var cooking_kind := "place"
var _last_cooking_kind := ""
var cooking_status := "Pinch once on the beat"
var side_gate := Gate.new()
var _side_sample_time := -1.0
const Gate = preload("res://scenes/shift/gesture_gate.gd")
const HandStroke = preload("res://scenes/shift/hand_stroke.gd")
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
var stroke := HandStroke.new()
## Roasting strokes accept either hand; cooking has its own input mode.
var strokes_enabled := false
var peer := PacketPeerUDP.new()
var _web_running := false
var listening := false
var latest_number := -1
var hand_landmarks: Array = []
## All hands seen this frame (up to two), each a 21-point Vector2 array. Used by
## the cooking preview so a two-hand fold shows both hands, not just the first.
var hand_set: Array = []
var hand_side := ""
var _has_camera_sample := false
var _startup_elapsed := 0.0
var age := 100.0
var camera_pid := -1
## Counts down while a killed worker is given time to release the lens.
const RESTART_DELAY := 0.6
var _restart_in := 0.0
## The worker takes a few seconds to import MediaPipe and open the lens. Before
## this deadline it is still booting; after it, silence means a real failure.
const STARTUP_TIMEOUT := 8.0
var _startup_timeout := 30.0 if OS.has_feature("web") else STARTUP_TIMEOUT
var language := "en"
var status_en := "Camera off · use action cards or keyboard"
var status := "Camera off · use action cards or keyboard"
var enabled := true
## Palm span (index knuckle to pinky knuckle) in frame-height units. MediaPipe
## only returns 2D normalised points, so "too close / too far" is inferred from
## how much of the frame the hand fills - never from real distance.
const FRAME_ASPECT := 16.0 / 9.0
## Calibrated against a typical 60-degree webcam: about 1.15 m away is the far
## edge of comfort. "Too close" starts when the hand fills over half the frame -
## a palms-on-the-desk player sits well inside the old 0.34 limit and spent the
## whole session being told to step back, which also disabled their strokes.
const FAR_SPAN_DEFAULT := 0.085
const NEAR_SPAN_DEFAULT := 0.52
## Landmarks this close to the frame border mean part of the hand is cut off.
const EDGE_MARGIN := 0.012
## A state must hold this long before it is reported, so one dropped frame
## never flashes a hint at the player.
const STATE_HOLD := 0.15
## How long a hand that was just here may stay missing before the UI says so. The
## worker replays for 0.22 s; this is the second net, at the layer that actually
## owns the skeleton and the "No hand seen" line.
const HAND_GRACE := 0.25
var _hand_grace := 0.0
## Which border the hand vanished past, "" when it was comfortably in frame. A chop
## that drops out of the bottom is the usual reason a gesture "disconnects", and
## saying so is far more useful than a bare "No hand seen".
var _lost_edge := ""
var far_span := FAR_SPAN_DEFAULT
var near_span := NEAR_SPAN_DEFAULT
## "ok", "far", "near" or "absent" - the raw classification, then the debounced
## one the UI reads.
var hand_state := "absent"
var _raw_state := "absent"
var _raw_elapsed := 0.0


func _ready() -> void:
	side_gate.stable_seconds = .06
	side_gate.release_seconds = .10
	side_gate.allow_changed_gesture = true
	for kind in cooking_detectors:
		cooking_detectors[kind].action = kind
	if OS.has_feature("web"):
		listening = true
		return
	listening = peer.bind(4243, "127.0.0.1") == OK
	if not listening:
		_set_status("Camera port unavailable; mouse and keyboard remain available.")
	far_span = _env_threshold("MAGIC_KITCHEN_HAND_FAR", FAR_SPAN_DEFAULT)
	near_span = _env_threshold("MAGIC_KITCHEN_HAND_NEAR", NEAR_SPAN_DEFAULT)


## Venue-specific calibration without rebuilding: export the env var before
## launching the game and the thresholds follow.
func _env_threshold(name: String, fallback: float) -> float:
	var raw := OS.get_environment(name).strip_edges()
	if raw.is_empty() or not raw.is_valid_float():
		return fallback
	var value := raw.to_float()
	return value if value > 0.0 else fallback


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
	stroke.reset()
	for kind in cooking_detectors:
		cooking_detectors[kind].reset()
	_last_cooking_kind = ""
	side_gate.invalidate()
	_side_sample_time = -1.0


func _process(delta: float) -> void:
	age += delta
	_startup_elapsed += delta
	# A restart that killed the old worker waits here before opening the lens
	# again: killing and re-launching in the same frame made the new worker exit
	# with "camera unavailable" on Windows, which looked like the button doing
	# nothing at all.
	if _restart_in > 0.0:
		_restart_in -= delta
		if _restart_in <= 0.0:
			_restart_in = 0.0
			toggle_camera()
	if not OS.has_feature("web") and camera_pid > 0 and not OS.is_process_running(camera_pid):
		camera_pid = -1
		latest_number = -1
		gate.invalidate()
		_clear_hand()
		if status_en.begins_with("Camera starting") or status_en.begins_with("Camera connected"):
			_set_status("Camera process exited · check camera access and setup")
	var packets: Array = []
	if OS.has_feature("web"):
		var raw_packets = JavaScriptBridge.eval("window.MKCamera ? window.MKCamera.drain() : '[]'", true)
		if raw_packets is String:
			var decoded = JSON.parse_string(raw_packets)
			if decoded is Array:
				packets = decoded
	else:
		while listening and peer.get_available_packet_count() > 0 and packets.size() < 64:
			var packet := peer.get_packet()
			if packet.size() <= 4096:
				packets.append(JSON.parse_string(packet.get_string_from_utf8()))
	for data in packets:
		if not data is Dictionary:
			continue
		if data.get("type") == "status" and OS.has_feature("web"):
			_web_running = bool(data.get("running", false))
			camera_pid = 1 if _web_running else -1
			if not _web_running:
				_has_camera_sample = false
				latest_number = -1
				gate.invalidate()
				_clear_hand()
		if data.get("type") == "sample" and data.get("number") is float:
			_feed_cooking(data)
			_update_hand_set(data.get("hands", []))
			var raw := float(data.number)
			var side := str(data.get("side", ""))
			if raw == floorf(raw) and raw >= -1 and raw <= 5:
				latest_number = int(raw)
				age = 0.0
				_has_camera_sample = true
				if status_en.begins_with("Camera signal lost"):
					_set_status("Camera connected · show a stable gesture; lower hand between actions")
				hand_side = side if side in ["Left", "Right"] else ""
				if _accept_hand(data.get("hand", [])):
					# A good frame refreshed the pose and the grace window.
					pass
				elif _hand_grace > 0.0 and not hand_landmarks.is_empty():
					# Missing or unreadable landmarks. Never erase a skeleton that is
					# being tracked for one bad packet: a hand moving fast produces
					# exactly these frames, and dropping the pose on them is what made
					# the preview blink out mid-gesture. No stroke can fire meanwhile,
					# because a frozen palm does not move.
					_hand_grace -= minf(delta, 0.1)
					latest_number = -1
				else:
					_clear_hand()
		elif data.get("type") == "status":
			_set_status(str(data.get("message", "")))
	if age > 0.8 and (_has_camera_sample or _startup_elapsed > _startup_timeout):
		latest_number = -1
		_clear_hand()
		if camera_pid > 0:
			_set_status("Camera signal lost · mouse and keyboard available")
	_update_hand_state(minf(delta, 0.1))
	if not enabled:
		invalidate()
		return
	var action := gate.sample(-1 if cooking_enabled else latest_number, minf(delta, 0.1))
	if action >= 0:
		gesture_triggered.emit(action)
	_feed_stroke(minf(delta, 0.1))


func _feed_cooking(data: Dictionary) -> void:
	if not cooking_enabled or not enabled:
		sauce_hold_sample.emit(false)
		for kind in cooking_detectors:
			cooking_detectors[kind].reset()
		return
	if not data.has("hands") and not data.get("hand", []).is_empty():
		cooking_status = "Camera update needed · restart camera"
		return
	var hands: Array = []
	for raw in data.get("hands", []):
		if not raw is Dictionary:
			continue
		var hand := CookingMotion.extract(raw.get("points", []), str(raw.get("side", "")), float(data.get("aspect", 4.0 / 3.0)))
		if not hand.is_empty():
			hands.append(hand)
	var now := float(data.get("timestamp", Time.get_ticks_usec() / 1000000.0))
	var sample_delta := 0.0 if _side_sample_time < 0 else now - _side_sample_time
	_side_sample_time = now
	if _last_cooking_kind != cooking_kind:
		for kind in cooking_detectors:
			cooking_detectors[kind].reset()
		side_gate.invalidate()
		_last_cooking_kind = cooking_kind
	if cooking_kind == "sides":
		cooking_status = "Sides: 1 Hawthorn · 2 Scallion · 3 Cucumber"
		var number := int(data.get("number", -1))
		if hands.size() != 1 or not number in [1, 2, 3]:
			number = -1
		if sample_delta <= 0 or sample_delta > .22:
			side_gate.invalidate()
			return
		var event := side_gate.sample(number, minf(.1, sample_delta))
		if event >= 0:
			gesture_triggered.emit(event)
		return
	if not cooking_kind in cooking_detectors:
		return

	var detector = cooking_detectors[cooking_kind]
	var event: String = detector.update(hands, now)
	if cooking_kind == "spread":
		sauce_hold_sample.emit(hands.size() == 1 and now <= detector.moving_until)
	cooking_status = {"place": "Pinch once on the beat", "spread": "Spoon: start on head, keep moving", "roll": "Both hands: curl fingers on the beat"}[cooking_kind]
	if cooking_kind == "roll":
		cooking_status = "2 hands: curl fingers" if hands.size() == 2 else "Roll: show both hands (%d/2)" % hands.size()
	if not event.is_empty():
		cooking_status = {"place": "Place detected", "spread": "Spread started · keep moving", "roll": "Fold detected"}[event]
		cooking_triggered.emit(event)


## Motion gestures ride on the same 21 landmarks.
##
## Only "far" is disqualifying: a distant hand compresses the whole trajectory,
## which is exactly where a displacement threshold starts lying. "Near" is the
## opposite problem - the same sweep covers MORE of the frame, so the thresholds
## still hold. Blocking "near" as well meant a player sitting close to the lens
## (very common at a desk) could wave all day and never turn a duck.
func _feed_stroke(delta: float) -> void:
	if not strokes_enabled:
		return
	if hand_state != "ok" and hand_state != "near":
		return
	if hand_landmarks.size() != 21:
		return
	var palm: Vector2 = (_aspect_point(hand_landmarks[0]) + _aspect_point(hand_landmarks[9])) * 0.5
	var kind := stroke.feed(palm, Time.get_ticks_msec() / 1000.0, delta)
	if kind.is_empty():
		return
	stroke_triggered.emit(kind)


func toggle_camera() -> void:
	if OS.has_feature("web"):
		if _web_running:
			JavaScriptBridge.eval("window.MKCamera && window.MKCamera.stop()", true)
			_web_running = false
			camera_pid = -1
			_has_camera_sample = false
			latest_number = -1
			invalidate()
			_clear_hand()
			_set_status("Camera stopped · use action cards or keyboard")
		else:
			_web_running = true
			camera_pid = 1
			_startup_elapsed = 0.0
			_has_camera_sample = false
			age = 0.0
			JavaScriptBridge.eval("window.MKCamera && window.MKCamera.start()", true)
			_set_status("Camera starting · allow access if prompted")
		return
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
	_restart_in = 0.0
	age = 0.0
	_startup_elapsed = 0.0
	_has_camera_sample = false
	_hand_grace = 0.0
	_lost_edge = ""
	latest_number = -1
	_clear_hand()
	_set_status("Camera starting · allow access if prompted" if camera_pid > 0 else "Camera could not start")


func restart_camera() -> void:
	if OS.has_feature("web"):
		if camera_starting():
			return
		if _web_running:
			toggle_camera()
			_restart_in = RESTART_DELAY
		else:
			toggle_camera()
		return
	# Impatient clicks must not kill a boot that is almost ready: the worker
	# spends seconds in imports before its first frame.
	if camera_starting():
		return
	if _restart_in > 0.0:
		# Already waiting out a restart; a second click is not a third worker.
		return
	# A stale PID must not cause a start followed immediately by a stop.
	if camera_pid > 0 and OS.is_process_running(camera_pid):
		toggle_camera()
		# Let the old worker release the lens before opening it again. The start
		# is picked up by _process, so the button stays responsive meanwhile.
		_restart_in = RESTART_DELAY
		_set_status("Camera restarting · allow access if prompted")
		return
	camera_pid = -1
	toggle_camera()


func preview_status() -> String:
	if cooking_enabled and camera_streaming():
		return cooking_status
	if _has_camera_sample and age <= 0.8:
		if hand_landmarks.size() == 21 and latest_number >= 0:
			return "Gesture recognized: " + ("Fist" if latest_number == 0 else str(latest_number))
		return "Camera connected · show your hand"
	if camera_pid > 0:
		return "Camera starting…" if not _has_camera_sample and _startup_elapsed < _startup_timeout else "Camera signal lost · restart camera"
	if _restart_in > 0.0:
		return "Camera restarting…"
	if status_en.begins_with("Camera off") or status_en.begins_with("Camera stopped"):
		return "Camera off · click Start Camera"
	# Never hide why the camera died behind "hover for details": the button next
	# to this line IS the retry, so name it.
	return "Camera failed · click Start Camera to retry"


## True while the worker process is alive but has not produced a frame yet.
func camera_starting() -> bool:
	return camera_pid > 0 and not _has_camera_sample and _startup_elapsed < _startup_timeout


## True only when the worker is actually streaming frames. The worker sends one
## sample per frame even with no hand in view, so this does not require the
## player to be showing a gesture - only that the feed is live.
func camera_streaming() -> bool:
	return camera_pid > 0 and _has_camera_sample and age <= 0.8


## Palm span in frame-height units. MediaPipe normalises x and y separately, so
## x is scaled by the frame aspect first, otherwise a 16:9 stream measures the
## hand as narrower than it is and every player looks "too far".
func hand_span() -> float:
	if hand_landmarks.size() != 21:
		return 0.0
	var index_knuckle: Vector2 = _aspect_point(hand_landmarks[5])
	var pinky_knuckle: Vector2 = _aspect_point(hand_landmarks[17])
	var wrist: Vector2 = _aspect_point(hand_landmarks[0])
	var middle_knuckle: Vector2 = _aspect_point(hand_landmarks[9])
	return maxf((index_knuckle - pinky_knuckle).length(), (wrist - middle_knuckle).length())


func _aspect_point(item: Vector2) -> Vector2:
	return Vector2(item.x * FRAME_ASPECT, item.y)


## Normalised bounding box of the 21 landmarks, for the frame-edge test.
func hand_bounds() -> Rect2:
	if hand_landmarks.size() != 21:
		return Rect2()
	var minimum: Vector2 = hand_landmarks[0]
	var maximum: Vector2 = hand_landmarks[0]
	for item in hand_landmarks:
		minimum = minimum.min(item)
		maximum = maximum.max(item)
	return Rect2(minimum, maximum - minimum)


## Instant read of the hand's framing. "too close" can only be approximated from
## 2D landmarks: either the hand fills too much of the frame or the frame is
## already cropping it.
func classify_hand() -> String:
	if hand_landmarks.size() != 21:
		return "absent"
	var span := hand_span()
	if span < far_span:
		return "far"
	var bounds := hand_bounds()
	if bounds.position.x < EDGE_MARGIN or bounds.position.y < EDGE_MARGIN:
		return "near"
	if bounds.end.x > 1.0 - EDGE_MARGIN or bounds.end.y > 1.0 - EDGE_MARGIN:
		return "near"
	return "near" if span > near_span else "ok"


func _update_hand_state(delta: float) -> void:
	var raw := classify_hand()
	if raw != _raw_state:
		_raw_state = raw
		_raw_elapsed = 0.0
		return
	_raw_elapsed += delta
	if _raw_elapsed >= STATE_HOLD:
		hand_state = raw


## Which border the hand is running into, "" when it sits comfortably in frame.
## Up and down mean the same thing to the player in a mirrored picture; left and
## right do not, so the side case is reported without a direction.
func hand_edge() -> String:
	if hand_landmarks.size() != 21:
		return ""
	var bounds := hand_bounds()
	if bounds.position.y < EDGE_MARGIN:
		return "top"
	if bounds.end.y > 1.0 - EDGE_MARGIN:
		return "bottom"
	if bounds.position.x < EDGE_MARGIN or bounds.end.x > 1.0 - EDGE_MARGIN:
		return "side"
	return ""


## One short line for the camera status slot; empty when there is nothing to
## coach, so the caller keeps whatever status it was already showing.
func proximity_status() -> String:
	if not camera_streaming():
		return ""
	match hand_state:
		"absent":
			if _lost_edge == "bottom":
				return "Hand dropped below the frame · start the chop higher"
			if _lost_edge == "top":
				return "Hand went above the frame · keep it in view"
			return "No hand seen · hold a hand up in front of the lens"
		"far":
			return "Too far · move closer to the camera"
		"near":
			# A cropped hand is the usual reason a gesture is only half seen, so
			# name the border instead of saying "too close" whenever it is the edge.
			match hand_edge():
				"top":
					return "Hand too high · lower it a little"
				"bottom":
					return "Hand too low · raise it a little"
				"side":
					return "Hand off the edge · keep it in the middle"
			return "Too close · move back a little"
	return ""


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


## Returns a validated 21-point Vector2 array, or an empty array when the raw
## payload is unusable. Kept separate from _accept_hand so the two-hand channel
## can validate every hand the same way without touching the single-hand pose.
func _validated_points(points: Variant) -> Array:
	if not points is Array or points.size() != 21:
		return []
	var validated: Array = []
	for item in points:
		if not item is Array or item.size() != 2 or not (item[0] is float or item[0] is int) or not (item[1] is float or item[1] is int):
			return []
		var x := float(item[0])
		var y := float(item[1])
		if not is_finite(x) or not is_finite(y) or absf(x) > 2.0 or absf(y) > 2.0:
			return []
		validated.append(Vector2(x, y))
	return validated


## Broadcast every hand in the current frame (up to two) as validated landmarks,
## so the cooking preview can draw both hands during the two-hand fold.
func _update_hand_set(raw_hands: Array) -> void:
	var hands: Array = []
	for raw in raw_hands:
		if not raw is Dictionary:
			continue
		var validated := _validated_points(raw.get("points", []))
		if validated.size() == 21:
			hands.append(validated)
	hand_set = hands
	hands_changed.emit(hand_set)


## Returns false when the payload cannot be used. A rejected payload leaves the
## previous pose untouched: the caller decides whether to bridge or to clear, so one
## corrupt packet can never blank a skeleton that is being tracked.
func _accept_hand(points: Variant) -> bool:
	if not points is Array or points.size() != 21:
		return false
	var validated: Array = []
	for item in points:
		if not item is Array or item.size() != 2 or not (item[0] is float or item[0] is int) or not (item[1] is float or item[1] is int):
			return false
		var x := float(item[0])
		var y := float(item[1])
		if not is_finite(x) or not is_finite(y) or absf(x) > 2.0 or absf(y) > 2.0:
			return false
		validated.append(Vector2(x, y))
	hand_landmarks = validated
	_lost_edge = ""
	_hand_grace = HAND_GRACE
	hand_changed.emit(hand_landmarks)
	return true


func _clear_hand() -> void:
	hand_side = ""
	hand_state = "absent"
	_raw_state = "absent"
	_raw_elapsed = 0.0
	_hand_grace = 0.0
	stroke.reset()
	for kind in cooking_detectors:
		cooking_detectors[kind].reset()
	_last_cooking_kind = ""
	side_gate.invalidate()
	_side_sample_time = -1.0
	if hand_landmarks.is_empty():
		return
	# Remember where the hand was when it vanished. A chop that drops out of the
	# bottom of the frame is the usual reason a gesture "disconnects", and the
	# player needs to hear that instead of a bare "No hand seen".
	var palm := Vector2.ZERO
	for index in [0, 5, 9, 13, 17]:
		palm += hand_landmarks[index]
	var height := (palm / 5.0).y
	_lost_edge = "bottom" if height > 0.70 else ("top" if height < 0.24 else "")
	hand_landmarks = []
	hand_changed.emit(hand_landmarks)


func _set_status(text: String) -> void:
	if text != status_en:
		status_en = text
		status = _localize(text)
		status_changed.emit(status)


func _exit_tree() -> void:
	if OS.has_feature("web"):
		JavaScriptBridge.eval("window.MKCamera && window.MKCamera.stop()", true)
		return
	if camera_pid > 0 and OS.is_process_running(camera_pid):
		OS.kill(camera_pid)
	peer.close()

