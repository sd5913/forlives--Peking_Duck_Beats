extends TextureRect
## Reusable guest component. One instance renders one entry from guest_library.json.
## Add a new library row + cutout PNG to introduce a character; this scene needs no edit.

var profile: Dictionary = {}
var guest_id: String = ""


func configure(data: Dictionary, rect: Rect2, alpha: float = 1.0) -> void:
	profile = data.duplicate(true)
	guest_id = str(profile.get("id", ""))
	var cutout: String = str(profile.get("cutout", ""))
	texture = load(cutout) as Texture2D if cutout != "" and ResourceLoader.exists(cutout) else null
	expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	position = rect.position
	size = rect.size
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
