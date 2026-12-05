extends Node
## One host owns arrivals, clocks, food and results. UI and device adapters submit intents.
signal changed
signal feedback(message: String)

const Manager = preload("res://scenes/orders/order_manager.gd")
const RULES_PATH := "res://data/shift_rules.json"
const GUEST_LIBRARY_PATH := "res://data/guest_library.json"
const RhythmRound = preload("res://scenes/rhythm/rhythm_round.gd")
const RoastRound = preload("res://scenes/rhythm/roast_round.gd")
var roast_rhythm_enabled := false
var roast_rounds: Dictionary = {}
var roast_stock: Array[Dictionary] = []
var rhythm_enabled := false
var rhythm_rounds: Dictionary = {}
## English templates mapped to their Chinese counterparts. Templates keep %s
## placeholders so the substituted values can be localised separately.
const MESSAGE_ZH := {
	"Read the guest's request, then accept the order.": "查看顾客诉求，然后接单。",
	"A new shift: guests arrive one at a time. Clear a ticket for the next.": "新的一轮营业：顾客依次到店，完成一单才会来下一位。",
	"A guest is walking in.": "顾客正在走进店里。",
	"Order accepted. The ticket is on the rail.": "已接单，小票已放到左侧。",
	"This ticket cannot be accepted again.": "这张小票不能重复接单。",
	"Order accepted. Go to Roast to begin.": "已接单，前往烤炉台开始制作。",
	"Action unavailable. Check acceptance, the current station and the ticket's progress.": "操作不可用，请检查接单状态、当前工作区和小票进度。",
	"Duck placed in the oven. Take it out at 12–18 seconds.": "烤鸭已放入炉中，12–18 秒出炉。",
	"Duck removed: %s. Use action 3 to slice it.": "烤鸭出炉：%s。按 3 片鸭。",
	"Slicing duck…": "正在片鸭…",
	"Rolling the wrap. Ingredients are now locked.": "正在卷饼，配料已锁定。",
	"Added %s.": "已加入%s。",
	"Only side ingredients can be removed, before rolling.": "卷饼前只能移除配菜。",
	"Ingredient removed. You can add it again.": "已移除配菜，可以重新添加。",
	"Finish a valid wrap before serving.": "请先完成合格的饼卷再交付。",
	"This ticket is no longer available.": "这张小票已不可交付。",
	"Order served. Showing the three station scores.": "订单已交付，正在展示三站评分。",
	"%s expired. Its oven slot, duck and wrap were cleared.": "%s 已超时，炉位、烤鸭和饼卷已清空。",
	"Unknown scoring mode.": "未知的评分模式。",
	"Scoring set to %s.": "评分模式已切换为%s。",
}
var rules: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(RULES_PATH))
var guest_library: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(GUEST_LIBRARY_PATH))
var manager := Manager.new()
var food: Dictionary = {}
var results: Array[Dictionary] = []
var station := "order"
var paused := false
## Set when the roasting station hands a finished duck to the cooking station, so
## the next view of that station starts the rhythm round by itself. A manual visit
## clears it and the player gets the dashed Start Game prompt instead.
var auto_start_requested := false
## Set once the player has finished turning the first duck of any batch. The
## ghost-hand sweep only teaches that first turn; a player who has already done
## it must not be shown the tutorial again on every later guest.
var slap_demo_seen := false
## Same rule for the chopping board: the ghost knife hand teaches the first
## plate, then the rings alone carry the rhythm.
var chop_demo_seen := false
var rating: Dictionary = {}
var rating_elapsed := 0.0
var summary_visible := false
var arrivals_elapsed := 0.0
var created_count := 0
## Bumped by every restart; the UI uses it to drop anything that belonged to the
## previous shift (an expiry modal, for example).
var shift_id := 0
var difficulty := 1
## Score balancing profile read from data/shift_rules.json -> scoring.modes.
## "relaxed" (the default) gives a generous clock, a softer burn penalty and
## blends rhythm accuracy with the recipe instead of capping it; "classic" keeps
## the original strict formula (linear clock, burnt = 0, min() lock) as a
## separate harder scoring mode. Only scoring changes - guests and rhythm charts
## stay identical, so both modes are directly comparable.
var scoring_mode := "relaxed"
## Orders follow guests: only an appearing guest creates a ticket. Scheduled
## arrivals are disabled by default; raising difficulty enables later guests.
var auto_arrivals := false
var arrived_guest_ids: Array[String] = []
## Guest arrival performance. Directly opening the shift keeps "off".
## waiting(2s, invisible) -> fading_in(1.8s) -> gazing(1s) -> speaking(click lines)
## -> await_confirm(Confirm Order) -> accepted_wait(2s) -> fading_out(0.8s)
## -> plaque_hide_wait(1s, accept plaque lingers) -> done.
const INTRO_WAIT_SECONDS := 2.0
const INTRO_FADE_IN_SECONDS := 1.8
const INTRO_GAZE_SECONDS := 1.0
const INTRO_CONFIRM_DELAY_SECONDS := 2.0
const INTRO_FADE_OUT_SECONDS := 0.8
## The right-side accept plaque stays for one second after the reminder retracts.
const INTRO_PLAQUE_HIDE_DELAY_SECONDS := 1.0
var guest_intro_stage := "off"
var guest_intro_line := 0
var guest_stage_elapsed := 0.0
var guest_alpha := 0.0
## 0 = reminder resting at the speech spot; 1 = fully retracted into the ticket clock.
var intro_reminder_progress := 0.0
var guest_intro_order_id := ""
var guest_intro_lines: Array[Dictionary] = []
var language := "en"
var message_template := "Read the guest's request, then accept the order."
var message_args: Array = []
var message := "Read the guest's request, then accept the order."


func _intro_stage_next(next: String) -> void:
	guest_intro_stage = next
	guest_stage_elapsed = 0.0
	changed.emit()


func _ready() -> void:
	manager.name = "OrderManager"
	manager.max_active_orders = int(rules.max_orders)
	manager.max_visible_orders = int(rules.max_orders)
	manager.allow_multiple_pending = true
	# Preserve the original catalog for standalone scenes; adapt a private copy to this flow.
	var recipes: Array = []
	for recipe in manager.catalog.recipes:
		if recipe.id == "sweet":
			continue # Melon/sugar have no input in the five-ingredient team flow.
		var copy: Dictionary = recipe.duplicate(true)
		copy.patience_seconds = float(rules.patience_seconds)
		for item in copy.ingredients:
			item.quantity = 1
		if copy.id == "classic":
			# Match the cooking station's first ticket: all five side ingredients.
			copy.ingredients.append({"id": "hawthorn", "quantity": 1})
		if copy.id == "no_scallion":
			copy.note = {"en": "Cucumber and sauce, no scallion, please.", "zh": "要黄瓜和甜面酱，不要葱。"}
		recipes.append(copy)
	manager.catalog.recipes = recipes
	manager.catalog.ingredients.hawthorn = {"en": "Hawthorn strips", "zh": "山楂条", "icon": "hawthorn"}
	add_child(manager)
	manager.order_expired.connect(_expire)
	# The rules file owns the default balance so the profiles can be tuned
	# without touching code. Unknown values fall back to relaxed.
	var configured := str(rules.get("scoring", {}).get("default_mode", "relaxed"))
	if rules.get("scoring", {}).get("modes", {}).has(configured):
		scoring_mode = configured
	restart()


func restart() -> void:
	shift_id += 1
	roast_rounds.clear()
	roast_stock.clear()
	rhythm_rounds.clear()
	food.clear()
	results.clear()
	rating.clear()
	auto_start_requested = false
	slap_demo_seen = false
	chop_demo_seen = false
	rating_elapsed = 0.0
	arrivals_elapsed = 0.0
	created_count = 0
	summary_visible = false
	paused = false
	guest_intro_stage = "off"
	guest_intro_line = 0
	guest_stage_elapsed = 0.0
	guest_alpha = 0.0
	intro_reminder_progress = 0.0
	guest_intro_order_id = ""
	guest_intro_lines.clear()
	station = "order"
	difficulty = 1
	arrived_guest_ids.clear()
	manager.reset_orders()
	# Tickets follow guests. No guest = no ticket; the scheduled timer stays off
	# until difficulty raises and later library entries are enabled.
	_arrive(_next_guest())
	_notify("A new shift: guests arrive one at a time. Clear a ticket for the next.")


## Pick the first enabled library guest whose difficulty is unlocked and who has
## not arrived yet. Empty result means no guest is currently eligible.
func guest_by_id(gid: String) -> Dictionary:
	return _guest_by_id(gid)


func _guest_by_id(gid: String) -> Dictionary:
	for entry in guest_library.get("guests", []):
		if entry is Dictionary and str((entry as Dictionary).get("id", "")) == gid:
			return entry as Dictionary
	return {}


func _next_guest() -> Dictionary:
	var guests: Array = guest_library.get("guests", [])
	for entry in guests:
		if not entry is Dictionary:
			continue
		var guest: Dictionary = entry
		if not bool(guest.get("enabled", false)):
			continue
		if int(guest.get("difficulty", 1)) > difficulty:
			continue
		var gid: String = str(guest.get("id", ""))
		if gid.is_empty() or arrived_guest_ids.has(gid):
			continue
		return guest
	# Repeat an eligible known guest after the roster, keeping every ticket identifiable.
	var eligible: Array[Dictionary] = []
	for entry in guest_library.get("guests", []):
		if entry is Dictionary and bool(entry.get("enabled", false)) and int(entry.get("difficulty", 1)) <= difficulty:
			eligible.append(entry)
	return eligible[created_count % eligible.size()] if not eligible.is_empty() else {}


## A ticket exists only when a real guest walks in. The guest travels with the
## order (id / cutout / name), so the queue is always bound to a character.
func _arrive(guest: Dictionary = {}) -> bool:
	if created_count >= int(rules.shift_orders):
		return false
	var previous := manager.selected_order_id
	# A real library guest carries its cutout; an empty guest falls back to the
	# catalog customer (used by difficulty/timed mode once the roster is spent).
	var order: Dictionary
	if guest.is_empty():
		order = manager.create_order()
	else:
		order = manager.create_order(str(guest.get("recipe_id", "")), guest)
	if order.is_empty():
		return false
	created_count += 1
	if not guest.is_empty():
		arrived_guest_ids.append(str(guest.get("id", "")))
	food[order.order_id] = {"stage": "waiting", "roast_seconds": 0.0, "quality": "", "ingredients": [], "animation_seconds": 0.0}
	if not previous.is_empty():
		manager.select_order(previous)
	return true


## Difficulty gate for later characters; call to advance the roster and spawn
## the next guest only when a slot is free.
func raise_difficulty(value: int) -> bool:
	difficulty = maxi(difficulty, value)
	changed.emit()
	return true


func spawn_next_guest() -> bool:
	if manager.get_visible_orders().size() >= maxi(1, int(rules.max_orders)):
		return false
	return _arrive(_next_guest())


func begin_guest_intro(language: String = "en") -> void:
	"""Start the arrival performance for the already-created first order."""
	if guest_intro_stage != "off":
		return
	guest_intro_order_id = manager.selected_order_id
	var order := manager.get_order(guest_intro_order_id)
	if order.is_empty():
		return
	# Dialogue comes from the guest component bound to this ticket. Nothing is
	# hardcoded per character: a new library entry speaks its own lines.
	var guest: Dictionary = order.get("guest_profile", _guest_by_id(str(order.get("guest_id", ""))))
	var scripted: Array = guest.get("lines", []) if not guest.is_empty() else []
	guest_intro_lines = []
	for line in scripted:
		if line is Dictionary:
			guest_intro_lines.append((line as Dictionary).duplicate(true))
	if guest_intro_lines.is_empty():
		var request: String = order.special_request.get(language, order.special_request.get("en", ""))
		guest_intro_lines = [{"en": request, "zh": request}]
	guest_intro_line = 0
	guest_stage_elapsed = 0.0
	guest_alpha = 0.0
	_intro_stage_next("waiting")
	_notify("A guest is walking in.")


## Drives the timed stages before/after dialogue. Returns true on a stage change.
func advance_intro(delta: float) -> bool:
	if delta <= 0.0 or paused:
		return false
	guest_stage_elapsed += delta
	match guest_intro_stage:
		"waiting":
			if guest_stage_elapsed >= INTRO_WAIT_SECONDS:
				guest_alpha = 0.0
				_intro_stage_next("fading_in")
				return true
		"fading_in":
			guest_alpha = clampf(guest_stage_elapsed / INTRO_FADE_IN_SECONDS, 0.0, 1.0)
			if guest_stage_elapsed >= INTRO_FADE_IN_SECONDS:
				guest_alpha = 1.0
				_intro_stage_next("gazing")
				return true
			changed.emit()
		"gazing":
			if guest_stage_elapsed >= INTRO_GAZE_SECONDS:
				_intro_stage_next("speaking")
				return true
		"accepted_wait":
			if guest_stage_elapsed >= INTRO_CONFIRM_DELAY_SECONDS:
				_intro_stage_next("fading_out")
				return true
		"fading_out":
			guest_alpha = 1.0 - clampf(guest_stage_elapsed / INTRO_FADE_OUT_SECONDS, 0.0, 1.0)
			# The reminder retracts into the ticket clock over the same window.
			intro_reminder_progress = 1.0 - guest_alpha
			if guest_stage_elapsed >= INTRO_FADE_OUT_SECONDS:
				guest_alpha = 0.0
				intro_reminder_progress = 1.0
				_intro_stage_next("plaque_hide_wait")
				return true
			changed.emit()
		"plaque_hide_wait":
			# Guest and reminder are already gone; keep the accept plaque up for 1s.
			guest_alpha = 0.0
			intro_reminder_progress = 1.0
			if guest_stage_elapsed >= INTRO_PLAQUE_HIDE_DELAY_SECONDS:
				_intro_stage_next("done")
				return true
			return false
		_:
			guest_stage_elapsed -= delta
			return false
	return false


func advance_guest_line() -> bool:
	"""Advance dialogue, stopping on the last line. Returns true at that stop."""
	if guest_intro_stage != "speaking":
		return false
	if guest_intro_line < guest_intro_lines.size() - 1:
		guest_intro_line += 1
		changed.emit()
		return false
	# Last line stays on screen; the Confirm Order button takes over.
	_intro_stage_next("await_confirm")
	return true


func confirm_guest_order() -> bool:
	"""Accept the order, drop the button, reveal the ticket, then fade the guest out."""
	if guest_intro_stage != "await_confirm":
		return false
	if not accept_current():
		return false
	guest_intro_line = guest_intro_lines.size() - 1
	_intro_stage_next("accepted_wait")
	_notify("Order accepted. The ticket is on the rail.")
	return true


func advance_time(delta: float) -> void:
	if delta <= 0.0 or paused or summary_visible:
		return
	if guest_intro_stage in ["waiting", "fading_in", "gazing", "speaking", "await_confirm", "accepted_wait", "fading_out", "plaque_hide_wait"]:
		return # Patience starts only after the whole arrival performance settles.
	if not rating.is_empty():
		rating_elapsed += delta
		changed.emit()
		return # Rating freezes arrivals, patience, ovens and preparation until returning.
	if not auto_arrivals and not summary_visible and manager.get_visible_orders().is_empty() and created_count < int(rules.shift_orders):
		difficulty = maxi(difficulty, created_count + 1)
		if spawn_next_guest():
			manager.select_order(manager.get_visible_orders()[0].order_id)
			guest_intro_stage = "off"
			begin_guest_intro(language)
			return
	# Bounded steps keep automatic arrivals and animation completion consistent on slow frames.
	var remaining := delta
	while remaining > 0.00001 and not summary_visible:
		var step := minf(remaining, 0.25)
		remaining -= step
		manager.advance_time(step)
		for id in food.keys():
			var entry: Dictionary = food[id]
			if roast_rhythm_enabled and roast_rounds.has(id) and not roast_rounds[id].completed:
				continue # The audio clock owns roast/cut progress in rhythm mode.
			if entry.stage == "roasting":
				entry.roast_seconds += step
			elif entry.stage in ["slicing", "wrapping"]:
				entry.animation_seconds = maxf(0.0, float(entry.animation_seconds) - step)
				if entry.animation_seconds <= 0.00001:
					if entry.stage == "slicing":
						entry.stage = "preparing"
						manager.transition_order(id, "preparing")
					else:
						entry.stage = "ready"
						manager.transition_order(id, "ready_to_serve")
		# No clock-driven arrivals by default: a ticket exists only when a guest
		# walks in. Difficulty/timed mode opts in and keeps the roster flowing.
		if auto_arrivals:
			arrivals_elapsed += step
			if arrivals_elapsed >= float(rules.arrival_seconds) and _arrive(_next_guest()):
				arrivals_elapsed = 0.0
		_check_end()
	changed.emit()


func current_food() -> Dictionary:
	return food.get(manager.selected_order_id, {}).duplicate(true)


func select_order(id: String) -> bool:
	if not can_interact() or not manager.select_order(id):
		return false
	changed.emit()
	return true


func navigate(destination: String) -> bool:
	if not can_interact() or destination not in ["order", "roast", "prepare"]:
		return false
	# Walking in on your own feet always means "I want to look around first".
	# Only the roasting hand-off may skip the Start Game click.
	auto_start_requested = false
	station = destination
	changed.emit()
	return true


func set_paused(value: bool) -> void:
	paused = value
	changed.emit()


func can_interact() -> bool:
	return not paused and rating.is_empty() and not summary_visible


func accept_current() -> bool:
	if not can_interact() or not manager.accept_order(manager.selected_order_id):
		return _reject("This ticket cannot be accepted again.")
	_notify("Order accepted. Go to Roast to begin.")
	return true


func oven_count() -> int:
	var count := 0
	for entry in food.values():
		if entry.stage == "roasting":
			count += 1
	return count


func action_available(number: int) -> bool:
	if not can_interact():
		return false
	var order := manager.get_order(manager.selected_order_id)
	var entry := current_food()
	if order.is_empty() or entry.is_empty() or order.status == "pending":
		return false
	if station == "roast":
		return (number == 1 and entry.stage == "waiting" and oven_count() < int(rules.oven_slots)) or (number == 2 and entry.stage == "roasting") or (number == 3 and entry.stage == "taken_out")
	if station == "prepare" and entry.stage == "preparing":
		if number == 0:
			return "duck_meat" in entry.ingredients
		return number >= 1 and number <= 5 and not rules.ingredient_actions[number - 1] in entry.ingredients
	return false


func perform_action(number: int) -> bool:
	if roast_rhythm_enabled and station == "roast":
		return roast_strike(number)
	if rhythm_enabled and station == "prepare":
		return rhythm_strike(number)
	return _apply_action(number)


func roast_round():
	var id: String = manager.selected_order_id
	if not roast_rounds.has(id):
		roast_rounds[id] = RoastRound.new()
	return roast_rounds[id]


func start_roast_rhythm() -> bool:
	if not roast_rhythm_enabled or not can_interact() or station != "roast" or current_food().get("stage") != "waiting" or oven_count() >= int(rules.oven_slots):
		return false
	var id: String = manager.selected_order_id
	if not manager.transition_order(id, "roasting"):
		return false
	var round = roast_round()
	round.started = true
	food[id].stage = "roasting"
	if not roast_stock.is_empty():
		round.completed = true
		round.from_stock = true
		round.cuts = 3
		round.judgment = "Prepared plate reserved — go to Cooking Station"
		round.stage = "ready"
		_use_roast_plate(id)
		_notify("Prepared duck plate reserved for this order. Go to Cooking Station.")
	else:
		_notify("Three ducks: use 1 / 2 / 3 at each duck’s turn and take-out cues.")
	return true


func active_rhythm_round():
	if not can_interact():
		return null
	if roast_rhythm_enabled and station == "roast" and current_food().get("stage") in ["roasting", "slicing"]:
		return roast_round()
	if rhythm_enabled and station == "prepare" and current_food().get("stage") == "preparing":
		return rhythm_round()
	return null


func roast_strike(number: int) -> bool:
	if not roast_rhythm_enabled or not can_interact() or station != "roast" or current_food().get("stage") not in ["roasting", "slicing"]:
		return false
	var round = roast_round()
	if not round.strike(number):
		return false
	var id: String = manager.selected_order_id
	food[id].roast_seconds = round.time
	_sync_roast_batch(id, round)
	changed.emit()
	return true


func _sync_roast_batch(id: String, round) -> void:
	if round.stage in ["transition", "slice"]:
		food[id].stage = "slicing"
	if round.completed and food[id].stage != "preparing":
		for i in range(3):
			roast_stock.append({"score": round.plate_score(i), "quality": "burnt" if round.charred[i] else "cooked"})
		_use_roast_plate(id)
		changed.emit()


func _use_roast_plate(id: String) -> void:
	if roast_stock.is_empty() or not manager.transition_order(id, "preparing"):
		return
	var plate: Dictionary = roast_stock.pop_front()
	food[id].stage = "preparing"
	food[id].quality = plate.quality
	food[id].roast_rhythm_score = plate.score
	station = "prepare"
	# The player just finished the board; do not make them click Start Game again.
	# The legacy free-preparation flow has no Start button, so it is left alone.
	if rhythm_enabled:
		auto_start_requested = true


func rhythm_round():
	var id: String = manager.selected_order_id
	if not rhythm_rounds.has(id):
		var numbers: Array[int] = []
		for item in manager.get_order(id).get("ingredients", []):
			var number: int = rules.ingredient_actions.find(item.id) + 1
			if number > 0 and number not in numbers:
				numbers.append(number)
		var round = RhythmRound.new()
		round.configure(numbers)
		rhythm_rounds[id] = round
	return rhythm_rounds[id]


func start_rhythm() -> bool:
	if not rhythm_enabled or not can_interact() or station != "prepare" or current_food().get("stage") != "preparing":
		return false
	var round = rhythm_round()
	if round.started:
		return false
	round.started = true
	round.judgment = "Get ready — catch needed food at HIT TARGET"
	changed.emit()
	return true


func advance_rhythm(delta: float) -> void:
	if roast_rhythm_enabled and station == "roast":
		var round = active_rhythm_round()
		if round != null:
			round.advance(delta)
			_sync_roast_batch(manager.selected_order_id, round)
		return
	if rhythm_enabled and can_interact() and station == "prepare" and current_food().get("stage") == "preparing":
		var cooking = rhythm_round()
		cooking.advance(delta)
		if 5 in cooking.collected and "sweet_sauce" not in current_food().get("ingredients", []):
			_apply_action(5)


func rhythm_strike(number: int) -> bool:
	if not can_interact() or station != "prepare" or current_food().get("stage") != "preparing":
		return false
	var round = rhythm_round()
	if not round.strike(number):
		return false
	if number == 5 and not round.sauce_hold.is_empty():
		changed.emit()
		return true
	if not _apply_action(number):
		return false
	if number == 0:
		food[manager.selected_order_id].rhythm_score = round.score()
	return true


func _apply_action(number: int) -> bool:
	if not action_available(number):
		return _reject("Action unavailable. Check acceptance, the current station and the ticket's progress.")
	var id := manager.selected_order_id
	var entry: Dictionary = food[id]
	if station == "roast":
		match number:
			1:
				if not manager.transition_order(id, "roasting"):
					return false
				entry.stage = "roasting"
				_notify("Duck placed in the oven. Take it out at 12–18 seconds.")
			2:
				entry.stage = "taken_out"
				entry.quality = roast_quality(float(entry.roast_seconds))
				_notify("Duck removed: %s. Use action 3 to slice it.", [_quality_name(entry.quality)])
			3:
				entry.stage = "slicing"
				entry.animation_seconds = float(rules.slice_seconds)
				_notify("Slicing duck…")
	else:
		if number == 0:
			entry.stage = "wrapping"
			entry.animation_seconds = float(rules.wrap_seconds)
			_notify("Rolling the wrap. Ingredients are now locked.")
		else:
			entry.ingredients.append(rules.ingredient_actions[number - 1])
			_notify("Added %s.", [_ingredient_name(rules.ingredient_actions[number - 1])])
	changed.emit()
	return true


func remove_ingredient(ingredient: String) -> bool:
	if rhythm_enabled:
		return false # Catch/skip judgments are final; UI cannot undo timing penalties.
	var entry := current_food()
	if not can_interact() or station != "prepare" or entry.get("stage") != "preparing" or ingredient == "duck_meat" or ingredient not in entry.ingredients:
		return _reject("Only side ingredients can be removed, before rolling.")
	food[manager.selected_order_id].ingredients.erase(ingredient)
	_notify("Ingredient removed. You can add it again.")
	return true


func roast_quality(seconds: float) -> String:
	if seconds < float(rules.cooked_seconds):
		return "raw"
	return "cooked" if seconds < float(rules.burnt_seconds) else "burnt"


func serve_current() -> bool:
	var id := manager.selected_order_id
	if not can_interact() or food.get(id, {}).get("stage") != "ready":
		return _reject("Finish a valid wrap before serving.")
	var order := manager.get_order(id)
	if order.get("status") != "ready_to_serve":
		return _reject("This ticket is no longer available.")
	var required: Array = []
	for item in order.ingredients:
		required.append(item.id)
	var profile := scoring_profile()
	var prep_score := 0
	for ingredient in rules.ingredient_actions:
		if (ingredient in required) == (ingredient in food[id].ingredients):
			prep_score += 20
	if rhythm_enabled:
		if not food[id].has("rhythm_score"):
			return _reject("Finish the rhythm round before serving.")
		prep_score = _combine_score(prep_score, int(food[id].rhythm_score), profile.get("prep", {}), "ingredient")
	var wait_score := _wait_score(order, profile)
	var roast_block: Dictionary = profile.get("roast", {})
	# Profiles may override the heat points; classic omits them and keeps the
	# original table straight from the rules file.
	var roast_table: Dictionary = rules.roast_scores
	var override = roast_block.get("scores", null)
	if override is Dictionary:
		roast_table = override
	var roast_score := int(roast_table.get(food[id].quality, 0))
	if roast_rhythm_enabled:
		if not food[id].has("roast_rhythm_score"):
			return _reject("Finish the roast and send the sliced plate before serving.")
		roast_score = _combine_score(roast_score, int(food[id].roast_rhythm_score), roast_block, "quality")
	var total := _total_score(wait_score, roast_score, prep_score, profile)
	var result := {"order_id": id, "customer_name": order.customer_name.duplicate(true), "order": order.duplicate(true), "ingredients": food[id].ingredients.duplicate(), "quality": food[id].quality, "wait_score": wait_score, "roast_score": roast_score, "prep_score": prep_score, "total": total, "scoring_mode": scoring_mode, "reaction": "Happy" if total >= 90 else ("Satisfied" if total >= 70 else "Unhappy")}
	if not manager.transition_order(id, "served"):
		return false
	results.append(result)
	rating = result.duplicate(true)
	rating_elapsed = 0.0
	food.erase(id)
	_notify("Order served. Showing the three station scores.")
	return true


## ---------------------------------------------------------------------------
## Scoring profiles
## ---------------------------------------------------------------------------

## Names of the available profiles, in file order, so UI can rotate through them.
func scoring_modes() -> Array[String]:
	var modes: Dictionary = rules.get("scoring", {}).get("modes", {})
	var names: Array[String] = []
	for key in modes.keys():
		names.append(str(key))
	return names


## The active profile, or a named one when a mode is passed in.
func scoring_profile(mode: String = "") -> Dictionary:
	var block: Dictionary = rules.get("scoring", {})
	var modes: Dictionary = block.get("modes", {})
	var key := mode if not mode.is_empty() else scoring_mode
	var profile: Dictionary = modes.get(key, {})
	if profile.is_empty():
		profile = modes.get(str(block.get("default_mode", "relaxed")), {})
	return profile


func scoring_mode_label(mode: String = "") -> String:
	var key := mode if not mode.is_empty() else scoring_mode
	var label = scoring_profile(key).get("label", {})
	if label is Dictionary and not label.is_empty():
		return str(label.get("zh" if language == "zh" else "en", key))
	return key.capitalize()


func scoring_mode_hint(mode: String = "") -> String:
	var key := mode if not mode.is_empty() else scoring_mode
	var hint = scoring_profile(key).get("hint", {})
	if hint is Dictionary and not hint.is_empty():
		return str(hint.get("zh" if language == "zh" else "en", ""))
	return ""


func set_scoring_mode(mode: String) -> bool:
	var modes: Dictionary = rules.get("scoring", {}).get("modes", {})
	if not modes.has(mode):
		return _reject("Unknown scoring mode.")
	if mode == scoring_mode:
		return true
	scoring_mode = mode
	_notify("Scoring set to %s.", [scoring_mode_label(mode)])
	return true


## The next profile after the active one, so a single button can rotate modes.
func next_scoring_mode() -> String:
	var names := scoring_modes()
	if names.is_empty():
		return scoring_mode
	var index := names.find(scoring_mode)
	return names[(index + 1) % names.size()]


## Left-over patience is turned into points. classic folds the clock linearly
## (all of it counts), relaxed keeps full marks until the "full_ratio" mark and
## only then slopes down, so a normal-paced cook is not punished for existing.
func _wait_score(order: Dictionary, profile: Dictionary) -> float:
	var patience := maxf(0.001, float(rules.patience_seconds))
	var remaining := float(order.get("remaining_seconds", patience))
	var wait_block = profile.get("wait", {})
	var full_ratio := float(wait_block.get("full_ratio", 0.0)) if wait_block is Dictionary else 0.0
	var span := patience * full_ratio
	if span <= 0.0:
		return clampf(remaining / patience * 100.0, 0.0, 100.0)
	return clampf(remaining / span * 100.0, 0.0, 100.0)


## classic keeps the original min() so a bad rhythm round caps the station score;
## relaxed blends the two by weight instead, so one missed note costs a fraction.
func _combine_score(base: int, timing: int, block: Dictionary, base_key: String) -> int:
	if str(block.get("combine", "min")) != "blend":
		return mini(base, timing)
	var base_weight := float(block.get(base_key + "_weight", 0.7))
	var timing_weight := float(block.get("rhythm_weight", 1.0 - base_weight))
	var blend := base * base_weight + timing * timing_weight
	return clampi(roundi(blend), 0, 100)


## Station weights default to an equal average, matching the original formula.
func _total_score(wait_score: float, roast_score: int, prep_score: int, profile: Dictionary) -> int:
	var block = profile.get("total", {})
	if not block is Dictionary or block.is_empty():
		return roundi((wait_score + roast_score + prep_score) / 3.0)
	var w_wait := float(block.get("wait", 1.0))
	var w_roast := float(block.get("roast", 1.0))
	var w_prep := float(block.get("prep", 1.0))
	var sum := w_wait + w_roast + w_prep
	if sum <= 0.0:
		return roundi((wait_score + roast_score + prep_score) / 3.0)
	return roundi((wait_score * w_wait + roast_score * w_roast + prep_score * w_prep) / sum)


func can_return() -> bool:
	return not paused and not rating.is_empty() and rating_elapsed >= float(rules.rating_seconds)


func return_to_work() -> bool:
	if not can_return():
		return false
	rating.clear()
	rating_elapsed = 0.0
	station = "order"
	_check_end()
	if not auto_arrivals and not summary_visible and manager.get_visible_orders().is_empty():
		difficulty = maxi(difficulty, created_count + 1)
		if spawn_next_guest():
			manager.select_order(manager.get_visible_orders()[0].order_id)
			guest_intro_stage = "off"
			begin_guest_intro(language)
	changed.emit()
	return true


func summary() -> Dictionary:
	var sum := 0
	for result in results:
		sum += int(result.total)
	var average := float(sum) / results.size() if not results.is_empty() else 0.0
	return {"served": results.size(), "expired": created_count - results.size() - manager.get_visible_orders().size(), "total": sum, "average": average, "success": results.size() >= int(rules.target_served) and average >= float(rules.target_average)}


func _expire(id: String) -> void:
	roast_rounds.erase(id)
	rhythm_rounds.erase(id)
	food.erase(id)
	_notify("%s expired. Its oven slot, duck and wrap were cleared.", [id])


func _check_end() -> void:
	summary_visible = created_count >= int(rules.shift_orders) and manager.get_visible_orders().is_empty() and rating.is_empty()


func set_language(value: String) -> void:
	if language == value:
		return
	language = value
	message = _localize_message()
	changed.emit()


func _localize_message() -> String:
	var template: String = MESSAGE_ZH.get(message_template, message_template) if language == "zh" else message_template
	if message_args.is_empty():
		return template
	return template % message_args


func _reject(reason: String, args: Array = []) -> bool:
	_notify(reason, args)
	return false


func _notify(text: String, args: Array = []) -> void:
	message_template = text
	message_args = args
	message = _localize_message()
	feedback.emit(message)
	changed.emit()


func _quality_name(quality: String) -> String:
	var names := {"raw": ["raw", "未熟"], "cooked": ["cooked", "适熟"], "burnt": ["burnt", "烤焦"]}
	return names.get(quality, [quality, quality])[1 if language == "zh" else 0]


func _ingredient_name(id: String) -> String:
	var entry: Dictionary = manager.catalog.ingredients.get(id, {"en": id, "zh": id})
	return str(entry.get("zh" if language == "zh" else "en", id))
