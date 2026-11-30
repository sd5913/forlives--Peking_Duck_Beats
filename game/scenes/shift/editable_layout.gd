extends RefCounted
## Keep scene-authored geometry while the shared session supplies live content.


static func take(root: Control) -> Dictionary:
	var edits := {}
	_collect(root, edits)
	for child in root.get_children():
		root.remove_child(child)
		child.free()
	return edits


static func _collect(parent: Node, edits: Dictionary) -> void:
	for child in parent.get_children():
		if child is Control and child.has_meta("layout_key"):
			var original: Rect2 = child.get_meta("layout_rect")
			var edit := {"offset": child.position - original.position, "resize": child.size - original.size, "scale": child.scale, "rotation": child.rotation}
			if child is Label and child.has_meta("layout_font_size"):
				var font_size: int = child.get_theme_font_size("font_size")
				if font_size != int(child.get_meta("layout_font_size")):
					edit.font_size = font_size
			edits[child.get_meta("layout_key")] = edit
		_collect(child, edits)


static func bind(root: Control, node: Control, rect: Rect2, edits: Dictionary, role: String) -> void:
	var parent := node.get_parent()
	var prefix: String = parent.get_meta("layout_key", "") if parent != root else ""
	var key := "%s/%s_%d_%d_%d_%d" % [prefix, role, rect.position.x, rect.position.y, rect.size.x, rect.size.y]
	node.set_meta("layout_key", key)
	node.set_meta("layout_rect", rect)
	node.name = "%s_%d_%d" % [role, rect.position.x, rect.position.y]
	if node is Label:
		node.set_meta("layout_font_size", node.get_theme_font_size("font_size"))
	if edits.has(key):
		var edit: Dictionary = edits[key]
		node.position = rect.position + edit.offset
		node.size = rect.size + edit.resize
		node.scale = edit.scale
		node.rotation = edit.rotation
		if node is Label and edit.has("font_size"):
			node.add_theme_font_size_override("font_size", edit.font_size)
	if node is Label:
		var target_size := rect.size
		if edits.has(key):
			target_size += edits[key].resize
		node.set_deferred("size", target_size)
