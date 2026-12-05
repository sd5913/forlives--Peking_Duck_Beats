extends Control
## Presentation adapter for the contributor's scene; the shared session owns all rules.
const INGREDIENTS := ["duck", "hawthorn", "cucumber", "scallion", "sauce"]
const NAMES := {"duck": "Sliced Duck", "hawthorn": "Hawthorn Strips", "cucumber": "Cucumber Strips", "scallion": "Scallion Strips", "sauce": "Sweet Bean Sauce"}
const NAMES_ZH := {"duck": "片鸭肉", "hawthorn": "山楂丝", "cucumber": "黄瓜丝", "scallion": "葱丝", "sauce": "甜面酱"}
const TO_SHARED := {"duck": "duck_meat", "hawthorn": "hawthorn", "cucumber": "cucumber", "scallion": "scallion", "sauce": "sweet_sauce"}
const INPUT_ORDER := ["duck", "hawthorn", "scallion", "cucumber", "sauce"]
## Contributor scene ships with English baked into its labels. These mappings
## localise both the runtime strings and the statically authored scene text.
const ZH := {
	"Peking Duck Kitchen": "北京烤鸭厨房", "Order %s": "订单 %s", "Order": "订单",
	"Peking Duck": "北京烤鸭", "Sliced duck": "片鸭肉", "Sliced Duck": "片鸭肉",
	"Cucumber": "黄瓜丝", "Scallion": "葱丝", "Scallions": "葱丝", "Hawthorn": "山楂丝",
	"Sweet Bean Sauce": "甜面酱", "Hawthorn Sticks": "山楂丝", "Hawthorn Strips": "山楂丝",
	"Scallion Strips": "葱丝", "Cucumber Strips": "黄瓜丝", "Sauce": "甜面酱",
	"Wrap × 1": "饼卷 × 1", "Roll [0]": "卷制 [0]", "Undo": "撤销",
	"Gesture Status: ": "手势状态：", "Simulate one-finger gesture": "模拟单指手势", "Simulate fist gesture": "模拟握拳手势",
	"Gesture Status: Waiting for input": "手势状态：等待输入",
	"Gesture Status: Recognized": "手势状态：已识别", "Gesture Status: Camera unavailable": "手势状态：摄像头不可用",
	"Restart Camera": "重启摄像头", "Camera": "摄像头", "Start Camera": "启动摄像头", "Stop Camera": "关闭摄像头",
	"1. Add sliced duck": "1. 加入片鸭肉", "Show one finger": "伸出一根手指",
	"2 · Add Other Ingredients": "2 · 加入其他配菜", "Show 2–5 fingers / press 2–5": "伸出 2–5 根手指 / 按 2–5",
	"3. Roll the wrap": "3. 卷制饼卷", "Make a fist to roll": "握拳卷制",
	"Add Sliced Duck": "加入片鸭肉", "Add Other Ingredients": "加入其他配菜", "Roll The Wrap": "卷制饼卷",
	"Waiting": "等待中", "Waiting for input": "等待输入", "Recognized": "已识别", "Camera unavailable": "摄像头不可用",
	"In progress": "进行中", "Done": "完成", "Ready": "就绪", "Ready  ·  Show 1": "就绪 · 伸出 1 根手指",
	"Ready · Show 1": "就绪 · 伸出 1 根手指", "Ready to serve": "可交付", "Rolling…": "卷制中…",
	"Resume (Esc)": "继续（Esc）", "Pause (Esc)": "暂停（Esc）",
	"Paused · press Esc to resume": "已暂停 · 按 Esc 继续",
	"Waiting for accepted, sliced duck": "等待接单与片鸭",
	"Wrap ready · complete this order": "饼卷已完成 · 可以交付",
	"Accept this ticket at Order Station first": "请先到点单台接单",
	"Go to Roasting Station · roast, take out, then slice": "前往烤炉台 · 烤制、出炉、片鸭",
	"Duck is in the oven · return to Roasting Station": "烤鸭在炉中 · 返回烤炉台",
	"Finish slicing at Roasting Station before adding duck": "请先到烤炉台片鸭，再加鸭肉",
	"Serve this wrap": "交付这份饼卷", "Roll the wrap before serving": "先卷制再交付",
	"Make a fist or press Space": "握拳或按空格", "Add sliced duck before rolling": "先加片鸭肉再卷制",
	"Roll now · missing or extra ingredients affect your score": "立即卷制 · 配料缺失或多加会影响评分",
	"Roast and slice first": "请先烤制并片鸭",
	"Add sliced duck · show 1 finger or press 1": "加入片鸭肉 · 伸出 1 根手指或按 1",
	"Add %s · show %d fingers": "加入%s · 伸出%d根手指", "Remove %s": "移除%s",
	" · already added": " · 已加入", " · roast and slice the duck first": " · 请先烤制并片鸭", " · click to add": " · 点击加入",
	"%d / %d required sides": "配菜 %d / %d", "No waiting order": "暂无等待订单", "Switch to ": "切换到",
	"Extra: ": "多加：", " · click its ticket row to remove": " · 点击小票行移除", "Next: ": "下一步：",
	"Recipe matched · make a fist or press Space to roll": "配方匹配 · 握拳或按空格卷制",
	"Patience %ds · %s": "耐心剩余 %d 秒 · %s", "no order": "无订单",
	"pending": "待接单", "accepted": "已接单", "roasting": "烘烤中", "preparing": "料理中",
	"ready_to_serve": "待交付", "served": "已交付", "expired": "已过期", "waiting": "等待中",
}
var host: Control
var session: Node
var view: Control
var order_id := ""
var required: Array[String] = []
var added: Array[String] = []
var rolled := false
var completed := false
var paused := false
var highlighted_ingredient := ""
var highlighted_action := ""
var gesture_state := "waiting"
var queue_ids: Array[String] = []
var language := "en"
var _patience: Label
var correction_buttons: Dictionary = {}


func _t(text: String) -> String:
	return ZH.get(text, text) if language == "zh" else text


func name_of(id: String) -> String:
	return NAMES_ZH.get(id, NAMES.get(id, id)) if language == "zh" else NAMES.get(id, id)


## Replace the contributor scene's baked English in one pass after its display
## refresh, so runtime labels and static scene labels share one language.
func localize_static(node: Node) -> void:
	if node is Label:
		var label := node as Label
		if not label.text.is_empty():
			label.text = _t(label.text)
	elif node is Button:
		var button := node as Button
		if not button.text.is_empty():
			button.text = _t(button.text)
		if not button.tooltip_text.is_empty():
			button.tooltip_text = _t(button.tooltip_text)
	for child in node.get_children():
		localize_static(child)


func initialize(shared_host: Control) -> void:
	host = shared_host
	session = host.session
	language = str(host.language)
	set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
	size = Vector2(1440, 900)
	view = $Canvas
	read_session()
	view.initialize(self)
	# Move the shared hanger and attached tickets together, without shifting the worktop.
	for node_name in ["OrderHanger", "OrderTicket", "Queue1", "Queue2", "Queue3"]:
		view.get_node("Game/" + node_name).position.y -= 20.0
	view.feedback.clip_text = true
	view.feedback.size.x = 1120
	view.camera_button.position = Vector2(1220, 7)
	for index in range(INGREDIENTS.size()):
		var ingredient: String = INGREDIENTS[index]
		if ingredient == "duck":
			continue
		var correction := Button.new()
		correction.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		correction.flat = true
		correction.tooltip_text = _t("Remove %s") % name_of(ingredient)
		correction.pressed.connect(func(): _remove_ingredient(TO_SHARED[ingredient]))
		view.order_rows[index].add_child(correction)
		correction_buttons[ingredient] = correction
	_patience = Label.new()
	_patience.position = Vector2(27, 502)
	_patience.size = Vector2(290, 32)
	_patience.add_theme_font_override("font", host._font)
	_patience.add_theme_font_size_override("font_size", 16)
	_patience.add_theme_color_override("font_color", Color("542c14"))
	view.get_node("Game/OrderTicket").add_child(_patience)
	view.update_display()
	localize_static(view)
	refresh_times()


func read_session() -> void:
	order_id = session.manager.selected_order_id
	var order: Dictionary = session.manager.get_order(order_id)
	var food: Dictionary = session.current_food()
	required.clear()
	added.clear()
	for local_id in INGREDIENTS:
		for item in order.get("ingredients", []):
			if item.id == TO_SHARED[local_id]:
				required.append(local_id)
		if TO_SHARED[local_id] in food.get("ingredients", []):
			added.append(local_id)
	rolled = food.get("stage") == "ready"
	completed = food.get("stage") != "preparing"
	paused = session.paused
	highlighted_ingredient = INPUT_ORDER[host.preparation_highlight - 1] if host.preparation_highlight > 0 else ""
	highlighted_action = "roll_wrap" if host.preparation_highlight == 0 else ""
	gesture_state = "unavailable" if host.receiver.status.to_lower().contains("unavailable") else ("recognized" if host.preparation_highlight >= 0 else "waiting")


func _add_ingredient(ingredient: String) -> void:
	var index := INPUT_ORDER.find(ingredient)
	if index >= 0:
		host._perform_action(index + 1)


func _roll() -> void:
	host._perform_action(0)


func _undo() -> void:
	var food: Dictionary = session.current_food()
	var ingredients: Array = food.get("ingredients", [])
	for index in range(ingredients.size() - 1, -1, -1):
		if ingredients[index] != "duck_meat":
			_remove_ingredient(ingredients[index])
			return


func _remove_ingredient(shared_id: String) -> void:
	if session.remove_ingredient(shared_id):
		host.preparation_highlight = -1


func _submit() -> void:
	session.serve_current()


func _toggle_pause() -> void:
	host._pause()


func _restart_camera() -> void:
	host.receiver.toggle_camera()


func navigate(destination: String) -> void:
	var shared: String = {"order": "order", "roasting": "roast", "cooking": "prepare"}.get(destination, "prepare")
	host._navigate(shared)


func select_queue_order(slot: int) -> void:
	if slot < queue_ids.size():
		host._select(queue_ids[slot])


func refresh_queue_cards() -> void:
	queue_ids.clear()
	for order in session.manager.get_visible_orders():
		if order.order_id != order_id:
			queue_ids.append(str(order.order_id))
	for slot in range(3):
		var ticket: Control = view.get_node("Game/Queue" + str(slot + 1))
		var has_order := slot < queue_ids.size()
		ticket.visible = has_order
		view.queue_buttons[slot].disabled = not has_order or not session.can_interact()
		view.queue_buttons[slot].tooltip_text = _t("Switch to ") + queue_ids[slot] if has_order else _t("No waiting order")
		ticket.get_node("Heading").text = _t("Order %s") % ("%02d" % int(queue_ids[slot].get_slice("-", 1))) if has_order else ""
		var items: Array = []
		if has_order:
			# The wrap icon already represents the duck wrap; reserve the five rows for wrap + sides.
			for item in session.manager.get_order(queue_ids[slot]).ingredients:
				if item.id != "duck_meat":
					items.append(item)
		for row_index in range(5):
			var row: Control = ticket.get_node("Items/Row" + str(row_index + 1))
			row.visible = row_index < items.size()
			if not row.visible:
				continue
			var ingredient: String = items[row_index].id
			var local_id := local_id_for(ingredient)
			var icon_path := "Game/OrderTicket/OrderWrapIcon" if ingredient == "wrapper" else "Game/OrderTicket/Icon" + local_id.capitalize()
			row.get_node("Icon").texture = view.get_node(icon_path).texture
			row.get_node("Text").text = _t("Wrap × 1") if ingredient == "wrapper" else name_of(local_id)
		localize_static(ticket)


func local_id_for(shared_id: String) -> String:
	for local_id in TO_SHARED:
		if TO_SHARED[local_id] == shared_id:
			return local_id
	return ""


func apply_shared_controls() -> void:
	for index in range(INGREDIENTS.size()):
		var number := INPUT_ORDER.find(INGREDIENTS[index]) + 1
		view.ingredient_buttons[index].disabled = not session.action_available(number) or host._popup_open()
	var row_index := 0
	var visible_rows := 0
	for ingredient in INGREDIENTS:
		if ingredient in required or ingredient in added:
			visible_rows += 1
	var row_step := 55 if visible_rows == 5 else 60
	for index in range(INGREDIENTS.size()):
		var ingredient: String = INGREDIENTS[index]
		var show_row := ingredient in required or ingredient in added
		var icon: TextureRect = view.get_node("Game/OrderTicket/Icon" + ingredient.capitalize())
		view.order_rows[index].visible = show_row
		view.order_checks[index].visible = show_row
		icon.visible = show_row
		if show_row:
			view.order_rows[index].position.y = 220 + row_index * row_step
			var row_name := name_of(ingredient)
			# Preserve the original two-line ticket column beside the checkbox.
			view.order_rows[index].text = row_name.replace(" Strips", "\nStrips").replace("Bean Sauce", "Bean\nSauce") if language == "en" else row_name
			icon.position.y = 208 + row_index * row_step
			if ingredient != "duck":
				view.order_checks[index].position.y = 218 + row_index * row_step
			view.order_rows[index].self_modulate = Color("9f2816") if ingredient not in required else Color.WHITE
			row_index += 1
		if correction_buttons.has(ingredient):
			correction_buttons[ingredient].disabled = not session.can_interact() or session.current_food().get("stage") != "preparing" or ingredient not in added
	view.roll_button.disabled = not session.action_available(0) or host._popup_open()
	view.submit_button.disabled = not session.can_interact() or session.current_food().get("stage") != "ready"
	var can_correct: bool = session.can_interact() and session.current_food().get("stage") == "preparing"
	view.undo_button.disabled = not can_correct or added.size() <= (1 if "duck" in added else 0)
	for local_id in view.side_ingredient_buttons:
		view.side_ingredient_buttons[local_id].disabled = not session.action_available(INPUT_ORDER.find(local_id) + 1)
	for index in range(view.gesture_card_buttons.size()):
		view.gesture_card_buttons[index].disabled = not session.action_available(1 if index == 0 else 0)
	var stage: String = session.current_food().get("stage", "waiting")
	var status: String = _t("Paused · press Esc to resume") if paused else (_t("Waiting for accepted, sliced duck") if stage == "waiting" or stage.is_empty() else session.message)
	if stage == "ready" and not paused:
		status = _t("Wrap ready · complete this order")
	var order: Dictionary = session.manager.get_order(order_id)
	if not paused:
		if order.get("status") == "pending":
			status = _t("Accept this ticket at Order Station first")
		elif stage == "waiting":
			status = _t("Go to Roasting Station · roast, take out, then slice")
		elif stage == "roasting":
			status = _t("Duck is in the oven · return to Roasting Station")
		elif stage == "taken_out" or stage == "slicing":
			status = _t("Finish slicing at Roasting Station before adding duck")
		elif stage == "preparing":
			status = preparation_hint()
	view.feedback.text = status
	view.feedback.tooltip_text = status
	view.submit_button.tooltip_text = _t("Serve this wrap") if stage == "ready" else _t("Roll the wrap before serving")
	view.roll_button.tooltip_text = _t("Make a fist or press Space") if session.action_available(0) else _t("Add sliced duck before rolling")
	if session.action_available(0) and preparation_hint() != _t("Recipe matched · make a fist or press Space to roll"):
		view.roll_button.tooltip_text = _t("Roll now · missing or extra ingredients affect your score")
	view.gesture_card_buttons[0].tooltip_text = _t("Add sliced duck · show 1 finger or press 1")
	view.gesture_card_buttons[1].tooltip_text = view.roll_button.tooltip_text
	for index in range(INGREDIENTS.size()):
		var ingredient: String = INGREDIENTS[index]
		view.ingredient_buttons[index].tooltip_text = name_of(ingredient) + (_t(" · already added") if ingredient in added else (_t(" · roast and slice the duck first") if stage != "preparing" else _t(" · click to add")))
	var matched := 0
	for ingredient in added:
		if ingredient in required and ingredient != "duck":
			matched += 1
	view.get_node("Gestures/Card2/Status").text = _t("%d / %d required sides") % [matched, required.size() - (1 if "duck" in required else 0)]
	view.camera_button.text = _t("Stop Camera") if host.receiver.camera_pid > 0 else _t("Start Camera")
	view.camera_button.tooltip_text = host.receiver.status
	view.get_node("Top/Pause").tooltip_text = _t("Resume (Esc)") if paused else _t("Pause (Esc)")
	view.get_node("Gestures/Card1/Status").text = _t("Done") if "duck" in added else (_t("Ready · Show 1") if session.action_available(1) else _t("Roast and slice first"))
	view.get_node("Gestures/Card3/Hint").visible = false
	view.get_node("Gestures/Card3/Status").visible = true
	view.get_node("Gestures/Card3/Status").text = _t("Ready to serve") if rolled else (_t("Rolling…") if stage == "wrapping" else _t("Make a fist to roll"))


func preparation_hint() -> String:
	var missing: Array[String] = []
	var extra: Array[String] = []
	for ingredient in required:
		if ingredient not in added:
			missing.append(name_of(ingredient))
	for ingredient in added:
		if ingredient not in required:
			extra.append(name_of(ingredient))
	if not extra.is_empty():
		return _t("Extra: ") + ", ".join(extra) + _t(" · click its ticket row to remove")
	if not missing.is_empty():
		return _t("Next: ") + ", ".join(missing)
	return _t("Recipe matched · make a fist or press Space to roll")


func refresh_times() -> void:
	if not is_instance_valid(_patience):
		return
	var order: Dictionary = session.manager.get_order(order_id)
	_patience.text = _t("Patience %ds · %s") % [ceili(order.get("remaining_seconds", 0)), _t(str(order.get("status", "no order")))]
