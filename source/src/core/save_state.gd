extends RefCounted



const SAVE_PATH: = "user://save_r3.json"
const SETTINGS_PATH: = "user://settings_r3.json"


static func write_to(path: String, data: Dictionary) -> bool:
	var f: = FileAccess.open(path, FileAccess.WRITE)
	if f == null:
		return false
	f.store_string(JSON.stringify(data))
	f.close()
	return true


static func read_from(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var f: = FileAccess.open(path, FileAccess.READ)
	if f == null:
		return {}
	var text: = f.get_as_text()
	f.close()
	var parsed = JSON.parse_string(text)
	if parsed is Dictionary:
		return parsed
	return {}


static func save(data: Dictionary) -> bool:
	return write_to(SAVE_PATH, data)


static func load_run() -> Dictionary:
	return read_from(SAVE_PATH)


static func has_run() -> bool:
	return FileAccess.file_exists(SAVE_PATH)


static func clear_run() -> void :
	if FileAccess.file_exists(SAVE_PATH):
		DirAccess.remove_absolute(SAVE_PATH)


static func save_settings(data: Dictionary) -> bool:
	return write_to(SETTINGS_PATH, data)


static func load_settings() -> Dictionary:
	return read_from(SETTINGS_PATH)
