extends Node
## Export-only font fallback. Desktop scenes, layouts and game state stay unchanged.
const SYMBOLS = preload("res://assets/fonts/noto_sans_symbols_2.ttf")
const MATH = preload("res://assets/fonts/noto_sans_math.ttf")
const BODY = preload("res://assets/fonts/bree_serif_regular.ttf")


func _ready() -> void:
	_add_symbols(BODY)
	_add_symbols(ThemeDB.fallback_font)
	get_tree().node_added.connect(_added)
	_patch_tree(get_tree().root)


func _add_symbols(font: Font) -> void:
	if font != null and font != SYMBOLS and font != MATH and SYMBOLS not in font.fallbacks:
		var fallbacks := font.fallbacks
		# Browsers cannot resolve desktop Georgia/Arial. Latin must fall back to
		# the existing game font before the tall symbol/math faces.
		if font is SystemFont and BODY not in fallbacks:
			fallbacks.push_front(BODY)
		fallbacks.append(SYMBOLS)
		fallbacks.append(MATH)
		font.fallbacks = fallbacks


func _added(node: Node) -> void:
	_patch_id.call_deferred(node.get_instance_id())


func _patch_id(id: int) -> void:
	var node = instance_from_id(id)
	if is_instance_valid(node):
		_patch(node)


func _patch(node: Node) -> void:
	if not is_instance_valid(node) or not node is Control:
		return
	_add_symbols(node.get_theme_font("font"))
	if node is RichTextLabel:
		for key in ["normal_font", "bold_font", "italics_font", "bold_italics_font"]:
			_add_symbols(node.get_theme_font(key))


func _patch_tree(node: Node) -> void:
	_patch(node)
	for child in node.get_children():
		_patch_tree(child)
