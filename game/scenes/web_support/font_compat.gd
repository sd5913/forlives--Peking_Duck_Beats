extends Node
## Export-only fonts. Keep symbol fallback metrics out of ordinary Latin labels.
const SYMBOLS = preload("res://assets/fonts/noto_sans_symbols_2.ttf")
const MATH = preload("res://assets/fonts/noto_sans_math.ttf")
const BODY = preload("res://assets/fonts/bree_serif_regular.ttf")


func _ready() -> void:
	get_tree().node_added.connect(_added)
	_patch_tree(get_tree().root)


func _added(node: Node) -> void:
	_patch_id.call_deferred(node.get_instance_id())


func _patch_id(id: int) -> void:
	var node = instance_from_id(id)
	if is_instance_valid(node):
		_patch(node)


func _patch(node: Node) -> void:
	if not is_instance_valid(node) or not node is Control:
		return
	var font: Font = node.get_theme_font("font")
	# Browsers may silently resolve desktop Georgia to a different Latin face.
	if font is SystemFont:
		font = BODY
		node.add_theme_font_override("font", font)
	if node is Label or node is Button:
		for character in node.text:
			if character in "\n\r\t":
				continue
			if not font.has_char(character.unicode_at(0)):
				# Tall symbol/math faces otherwise increase every ticket line's height.
				var local_font := FontVariation.new()
				local_font.base_font = font
				local_font.fallbacks = [SYMBOLS, MATH]
				node.add_theme_font_override("font", local_font)
				break


func _patch_tree(node: Node) -> void:
	_patch(node)
	for child in node.get_children():
		_patch_tree(child)
