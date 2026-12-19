extends RefCounted


const PATH: = "res://data/tuning.json"

static var _data: Dictionary = {}
static var _loaded: = false


static func all() -> Dictionary:
	if not _loaded:
		var f: = FileAccess.open(PATH, FileAccess.READ)
		if f == null:
			push_error("tuning.json missing at " + PATH)
			_data = {}
		else:
			var parsed = JSON.parse_string(f.get_as_text())
			_data = parsed if typeof(parsed) == TYPE_DICTIONARY else {}
			_loaded = true
	return _data


static func num(key: String, fallback: float = 0.0) -> float:
	var d: = all()
	if not d.has(key):
		push_error("tuning key missing: " + key)
		return fallback
	return float(d[key])


static func ints(key: String) -> Array:
	var d: = all()
	if not d.has(key):
		push_error("tuning key missing: " + key)
		return []
	return d[key]
