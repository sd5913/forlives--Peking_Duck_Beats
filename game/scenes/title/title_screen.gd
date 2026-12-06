extends Control
## 封面页：HeCover 铺满 -> 底部开始按钮 -> 游玩指引弹窗 ->「我知道了」进入点单台。

signal start_requested
signal guide_acknowledged

const DESIGN_SIZE := Vector2(1440, 900)
const UI_FONT = preload("res://assets/fonts/bree_serif_regular.ttf")
const GAME_SCENE := "res://scenes/shift/shift_game.tscn"
## Scoring profiles live with the rest of the shift balance so both screens
## agree on the default without duplicating numbers here.
const RULES_PATH := "res://data/shift_rules.json"
## Cover with the baked title stripped, so both languages can be drawn as labels.
const COVER_PATH := "res://assets/ui/title/HeCover_clean.png"
const CHINESE_COVER_PATH := "res://assets/ui/title/NewCover_blank.png"
const FALLBACK_COVER := "res://assets/ui/order_counter/source/order_counter_background.png"
## Dark-red plaque supplied by the user, with the baked "Start Game" removed.
const START_PLATE := "res://assets/ui/title/start_game_button.png"
const CHINESE_START_PLATE := "res://assets/ui/title/start_game_plate_blank.png"
## 1440x900 design canvas. The plate is 1722x396 (~4.35:1), centred on the sign
## board where the original baked plaque sat (it replaces the tagline band).
const START_PLATE_RECT := Rect2(200, 500, 380, 88)
## Bilingual title on the sign board, where the original English lettering sat.
const TITLE_RECT := Rect2(150, 232, 500, 158)
## Serif tagline between the title and the plaque, matching the cover's lettering.
const TAGLINE_RECT := Rect2(150, 420, 500, 52)
## How far the centred guide panel is nudged up, in design pixels. 0 keeps it
## dead centre; raise it if the panel should sit above the true centre.
const GUIDE_LIFT := 0.0
## Share of the window the guide panel may occupy before it is shrunk to fit.
const GUIDE_MARGIN := 0.94
const CREAM := Color("fff1d4")
const FRAME_PAPER := "res://assets/ui/cooking_station/navigation_paper_frame.png"
const PANEL_PARCHMENT := "res://assets/ui/cooking_station/parchment_panel.png"
const INK := Color("542c14")
const PAPER := Color("ffedc0")

var language := "en"
## Chosen score balance. Handed to the shift scene through scene meta so the
## cover stays independent of the gameplay rules file.
var scoring_mode := "relaxed"
var _rules: Dictionary = {}
var _font := SystemFont.new()
var _serif := SystemFont.new()
var _canvas: Control
var _cover_picture: TextureRect
var _ui: Control
var _start_button: Button
var _guide: Control
var _guide_panel: PanelContainer
var _guide_holder: CenterContainer


func _ready() -> void:
	_rules = JSON.parse_string(FileAccess.get_file_as_string(RULES_PATH)) if ResourceLoader.exists(RULES_PATH) else {}
	if not _rules is Dictionary:
		_rules = {}
	scoring_mode = str(_rules.get("scoring", {}).get("default_mode", "relaxed"))
	_font.font_names = PackedStringArray(["Arial Unicode MS", "Noto Sans CJK SC", "Microsoft YaHei", "Arial"])
	_font.allow_system_fallback = OS.get_name() != "macOS"
	_serif.font_names = PackedStringArray(["Georgia", "Times New Roman", "Noto Serif CJK SC", "Microsoft YaHei", "Serif"])
	_serif.allow_system_fallback = OS.get_name() != "macOS"
	_canvas = Control.new()
	_canvas.size = DESIGN_SIZE
	add_child(_canvas)
	resized.connect(_fit)
	_cover_picture = _picture(_canvas, _resolve_cover(), Rect2(0, 0, DESIGN_SIZE.x, DESIGN_SIZE.y), false)
	var shade := ColorRect.new()
	shade.color = Color(0.06, 0.03, 0.01, 0.10)
	shade.size = DESIGN_SIZE
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_canvas.add_child(shade)
	_build()
	_fit()


func _resolve_cover() -> Texture2D:
	var cover := CHINESE_COVER_PATH if language == "zh" else COVER_PATH
	var path := cover if ResourceLoader.exists(cover) else FALLBACK_COVER
	if not ResourceLoader.exists(path):
		return null
	return load(path) as Texture2D


func _fit() -> void:
	if not is_instance_valid(_canvas):
		return
	var factor := minf(size.x / DESIGN_SIZE.x, size.y / DESIGN_SIZE.y)
	_canvas.scale = Vector2.ONE * factor
	_canvas.position = (size - DESIGN_SIZE * factor) / 2.0


func _build() -> void:
	if is_instance_valid(_ui):
		_canvas.remove_child(_ui)
		_ui.queue_free()
	_ui = Control.new()
	_ui.size = DESIGN_SIZE
	_canvas.add_child(_ui)
	# English-only cover: the baked HeCover art carries the title and tagline.
	# No language switch is exposed anywhere in the game.
	if language == "zh":
		_cover_title(_ui)
		_tagline(_ui)
	# Start control reuses the wood plaque cut out of the cover art, sitting exactly
	# on top of the baked one so there is no double image. Clicking keeps the flow.
	_start_button = _start_plate_button(_ui, START_PLATE_RECT, _on_start)


func _on_start() -> void:
	start_requested.emit()
	_show_guide()


func _show_guide() -> void:
	if is_instance_valid(_guide):
		remove_child(_guide)
		_guide.queue_free()
	# The overlay lives in window coordinates, not on the 1440x900 design canvas:
	# the canvas is letterboxed on any other aspect ratio, so an overlay parented
	# to it would leave the bars undimmed and could never be centred on the window.
	_guide = Control.new()
	_guide.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_guide)
	_guide.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var scrim := ColorRect.new()
	scrim.color = Color(0.05, 0.02, 0.01, 0.62)
	scrim.mouse_filter = Control.MOUSE_FILTER_STOP
	_guide.add_child(scrim)
	scrim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(840, 508)
	panel.add_theme_stylebox_override("panel", _style(PANEL_PARCHMENT))
	# The engine centres the panel inside this holder and re-centres it by itself
	# whenever the text changes its height. Only the scale is ours to compute.
	var holder := CenterContainer.new()
	_guide.add_child(holder)
	holder.add_child(panel)
	var margin := MarginContainer.new()
	for side in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 34)
	panel.add_child(margin)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 14)
	margin.add_child(box)
	box.add_child(_text(_t("玩法指引", "How to play"), 34, INK))
	for line in _guide_lines():
		box.add_child(_text(line, 21, INK))
	box.add_child(_scoring_row())
	var ack := _text_button(_t("我知道了", "Got it"), 24, _on_guide_ack)
	ack.custom_minimum_size = Vector2(260, 62)
	box.add_child(ack)
	_guide_panel = panel
	_guide_holder = holder
	panel.resized.connect(_layout_guide)
	if not resized.is_connected(_layout_guide):
		resized.connect(_layout_guide)
	_layout_guide()


## Keep the panel centred on the window at any size or aspect ratio. The holder
## spans the window and centres the panel by itself; scaling the holder about the
## window centre keeps that centre fixed, so both axes stay centred. The scale
## matches the cover, and shrinks further if the panel would not fit.
func _layout_guide() -> void:
	if not is_instance_valid(_guide_panel) or not is_instance_valid(_guide_holder):
		return
	var wanted := _guide_panel.get_combined_minimum_size().max(_guide_panel.size)
	var factor := minf(size.x / DESIGN_SIZE.x, size.y / DESIGN_SIZE.y)
	var fit := minf((size.x * GUIDE_MARGIN) / wanted.x, (size.y * GUIDE_MARGIN) / wanted.y)
	var scale_factor := minf(factor, fit)
	_guide_holder.size = size
	_guide_holder.scale = Vector2.ONE * scale_factor
	_guide_holder.position = (size - size * scale_factor) * 0.5 - Vector2(0, GUIDE_LIFT * scale_factor)


## Difficulty selector for the score balance only. Guests, recipes and rhythm
## charts stay identical, so Relaxed and Classic results are comparable.
func _scoring_row() -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	var caption := _text(_t("评分模式", "Scoring"), 20, INK)
	caption.custom_minimum_size = Vector2(150, 0)
	caption.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	row.add_child(caption)
	for mode in _scoring_modes():
		var selected: bool = mode == scoring_mode
		var button := _text_button(("● " if selected else "○ ") + _scoring_label(mode), 20 if selected else 19, func(): _pick_scoring_mode(mode))
		button.custom_minimum_size = Vector2(170, 48)
		# Both stay dark ink so the parchment plate keeps contrast; the marker and
		# the slightly larger face carry the selection.
		button.add_theme_color_override("font_color", INK if selected else Color("6b4a2f"))
		row.add_child(button)
	var hint := _text(_scoring_hint(scoring_mode), 16, Color("6b4a2f"))
	hint.custom_minimum_size = Vector2(0, 24)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 6)
	column.add_child(row)
	column.add_child(hint)
	return column


func _scoring_modes() -> Array[String]:
	var names: Array[String] = []
	for key in _rules.get("scoring", {}).get("modes", {}).keys():
		names.append(str(key))
	return names


func _scoring_profile(mode: String) -> Dictionary:
	return _rules.get("scoring", {}).get("modes", {}).get(mode, {})


func _scoring_label(mode: String) -> String:
	var label = _scoring_profile(mode).get("label", {})
	if label is Dictionary and not label.is_empty():
		return str(label.get("zh" if language == "zh" else "en", mode.capitalize()))
	return mode.capitalize()


func _scoring_hint(mode: String) -> String:
	var hint = _scoring_profile(mode).get("hint", {})
	if hint is Dictionary and not hint.is_empty():
		return str(hint.get("zh" if language == "zh" else "en", ""))
	return ""


func _pick_scoring_mode(mode: String) -> void:
	if mode == scoring_mode:
		return
	scoring_mode = mode
	# Only the guide panel depends on the choice, so rebuild it in place.
	_show_guide()


func _guide_lines() -> Array[String]:
	if language == "zh":
		return [
			"01  接单：顾客走到柜台前说出诉求，点鼠标读完对话。",
			"02  核对：左侧小票列出配料与忌口，看清再接单。",
			"03  烤炉：任一只手按提示从右往左挥动翻鸭；随后向下切，每只三刀，共三盘，自动送盘。",
			"04  料理：捏住、下放、松开放料，画圈抹酱，放过多余配料；卷制时双手向内折再下推。键盘 1–5／空格仍可使用。",
			"05  交付：完成后交付；三站评分取平均。",
			"暂停：右上角按钮或 Esc 才会暂停，切走窗口不会暂停。",
		]
	return [
		"01  Orders: the guest walks up and speaks. Click to read on.",
		"02  Check the ticket on the left: ingredients and exclusions.",
		"03  Roast: either hand swipes right to left on cue. Then chop: 3 cuts per duck; 3 plates send automatically.",
		"04  Cook: pinch for duck; 1 Hawthorn, 2 Scallion, 3 Cucumber; keep spreading along the sauce HOLD note; curl both hands’ fingers on ROLL. Keys: D / 1–3 / S / Space.",
		"05  Serve: deliver the wrap; the three station scores are averaged.",
		"Pause: only the top-right button or Esc pauses. Switching windows does not pause.",
	]


func _on_guide_ack() -> void:
	guide_acknowledged.emit()
	# English-only build: no language meta is handed to the game.
	get_tree().set_meta("mk_guest_intro", true)
	get_tree().set_meta("mk_scoring_mode", scoring_mode)
	get_tree().change_scene_to_file(GAME_SCENE)


## Kept as a no-op so external callers stay valid; the build is English-only.
func _toggle_language() -> void:
	language = "en"
	if is_instance_valid(_cover_picture):
		_cover_picture.texture = _resolve_cover()
	_build()
	if is_instance_valid(_guide):
		_show_guide()


func _t(zh: String, en: String) -> String:
	return zh if language == "zh" else en


func _text(content: String, font_size: int, color: Color) -> Label:
	var label := Label.new()
	label.text = content
	label.add_theme_font_override("font", UI_FONT if language == "en" else _font)
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return label


func _text_button(content: String, font_size: int, callback: Callable) -> Button:
	var button := Button.new()
	button.text = content
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	button.add_theme_font_override("font", UI_FONT if language == "en" else _font)
	button.add_theme_font_size_override("font_size", font_size)
	button.add_theme_color_override("font_color", INK)
	button.add_theme_color_override("font_hover_color", INK)
	button.add_theme_color_override("font_pressed_color", INK)
	for state in ["normal", "hover", "pressed", "disabled"]:
		button.add_theme_stylebox_override(state, _style(FRAME_PAPER))
	button.pressed.connect(callback)
	return button


func _at_button(parent: Control, content: String, rect: Rect2, callback: Callable, primary: bool = false) -> Button:
	var button := _text_button(content, 22 if not primary else 28, callback)
	button.position = rect.position
	button.size = rect.size
	parent.add_child(button)
	return button


## Localised sign-board title drawn where the baked English used to be.
func _cover_title(parent: Control) -> void:
	var label := Label.new()
	label.text = _t("北京烤鸭卷", "Peking Duck\nRolls")
	label.position = TITLE_RECT.position
	label.size = TITLE_RECT.size
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.add_theme_font_override("font", _serif)
	label.add_theme_font_size_override("font_size", 56)
	label.add_theme_color_override("font_color", INK)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(label)


## Serif tagline under the title, in the same dark brown as the cover lettering.
func _tagline(parent: Control) -> void:
	var label := Label.new()
	label.text = _t("烤鸭现烤，卷起即享！", "Roast the duck, wrap it up, and serve!")
	label.position = TAGLINE_RECT.position
	label.size = TAGLINE_RECT.size
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.add_theme_font_override("font", _serif)
	label.add_theme_font_size_override("font_size", 22)
	label.add_theme_color_override("font_color", INK)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(label)


## Transparent button whose face is the extracted Start Game plaque. Disabled
## styleboxes keep the artwork untouched; a light hover tint gives feedback.
func _start_plate_button(parent: Control, rect: Rect2, callback: Callable) -> Button:
	var button := Button.new()
	button.position = rect.position
	button.size = rect.size
	button.flat = true
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	for state in ["normal", "hover", "pressed", "disabled"]:
		button.add_theme_stylebox_override(state, StyleBoxEmpty.new())
	var plate_path := CHINESE_START_PLATE if language == "zh" else START_PLATE
	if ResourceLoader.exists(plate_path):
		var plate := TextureRect.new()
		plate.texture = load(plate_path) as Texture2D
		plate.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		plate.stretch_mode = TextureRect.STRETCH_SCALE
		plate.position = Vector2.ZERO
		plate.size = rect.size
		plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
		button.add_child(plate)
	# Caption is a live label, so the same wood plaque serves both languages.
	var caption := Label.new()
	caption.text = _t("开始营业", "Start Game")
	caption.position = Vector2.ZERO
	caption.size = rect.size
	caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	caption.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	caption.add_theme_font_override("font", _serif)
	caption.add_theme_font_size_override("font_size", 26)
	caption.add_theme_color_override("font_color", CREAM)
	caption.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if language == "zh":
		button.add_child(caption)
	else:
		caption.free()
	button.pressed.connect(callback)
	parent.add_child(button)
	return button


func _style(texture_path: String) -> StyleBoxTexture:
	var style := StyleBoxTexture.new()
	style.texture = load(texture_path) as Texture2D
	for side in [SIDE_LEFT, SIDE_TOP, SIDE_RIGHT, SIDE_BOTTOM]:
		style.set_texture_margin(side, 18)
		style.set_content_margin(side, 10)
	return style


func _picture(parent: Control, texture: Texture2D, rect: Rect2, preserve: bool) -> TextureRect:
	if texture == null:
		return null
	var picture := TextureRect.new()
	picture.position = rect.position
	picture.size = rect.size
	picture.texture = texture
	picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED if preserve else TextureRect.STRETCH_SCALE
	picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(picture)
	return picture
