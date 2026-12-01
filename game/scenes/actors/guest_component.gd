extends TextureRect
## Reusable guest component. One instance renders one entry from guest_library.json.
## Add a new library row + cutout PNG to introduce a character; this scene needs no edit.

var profile: Dictionary = {}
var guest_id: String = ""


func configure(data: Dictionary, rect: Rect2, alpha: float = 1.0) -> void:
	profile = data.duplicate(true)
	guest_id = str(profile.get("id", ""))
	texture = texture_for(profile, "order")
	expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	position = rect.position
	size = rect.size
	if texture != null and profile.has("portrait_regions"):
		var factor := minf(rect.size.x / texture.get_width(), rect.size.y / texture.get_height())
		size = texture.get_size() * factor
		position = rect.position + Vector2((rect.size.x - size.x) / 2.0, rect.size.y - size.y)
	modulate.a = clampf(alpha, 0.0, 1.0)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func set_alpha(value: float) -> void:
	modulate.a = clampf(value, 0.0, 1.0)


func display_name(language: String) -> String:
	var names: Dictionary = profile.get("name", {})
	return str(names.get(language, names.get("en", "Guest")))


func line_at(index: int, language: String) -> String:
	var lines: Array = profile.get("lines", [])
	if index < 0 or index >= lines.size():
		return ""
	var entry: Dictionary = lines[index]
	return str(entry.get(language, entry.get("en", "")))


func line_count() -> int:
	var lines: Array = profile.get("lines", [])
	return lines.size()


static func texture_for(data: Dictionary, state: String) -> Texture2D:
	var path: String = str(data.get("expressions", {}).get(state, data.get("cutout", "") if state == "order" else ""))
	if path.is_empty() or not ResourceLoader.exists(path):
		return null
	var source: Texture2D = load(path)
	var bounds: Array = data.get("portrait_regions", {}).get(state, [])
	if bounds.size() != 4:
		return source
	var atlas := AtlasTexture.new()
	atlas.atlas = source
	atlas.region = Rect2(bounds[0], bounds[1], bounds[2], bounds[3])
	return atlas
