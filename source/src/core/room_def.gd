extends RefCounted




const AbsenceGrid = preload("res://src/core/absence_grid.gd")
const Ledger = preload("res://src/core/ledger.gd")
const Tuning = preload("res://src/core/tuning.gd")

const PATH: = "res://data/rooms.json"


static func load_all() -> Array:
	var f: = FileAccess.open(PATH, FileAccess.READ)
	if f == null:
		return []
	var text: = f.get_as_text()
	f.close()
	var parsed = JSON.parse_string(text)
	if not (parsed is Dictionary):
		return []
	return parsed.get("rooms", [])


static func by_id(rooms: Array, id: String) -> Dictionary:
	for r in rooms:
		if str(r.get("id", "")) == id:
			return r
	return {}



static func problems(room: Dictionary) -> Array:
	var out: Array = []
	var id: = str(room.get("id", ""))
	if id == "":
		out.append("a room without an id")
	var seen: = {}
	var total: = 0
	for p in room.get("pieces", []):
		var pid: = str(p.get("id", ""))
		if pid == "":
			out.append("%s: a piece without an id" % id)
		if seen.has(pid):
			out.append("%s: duplicate piece id %s" % [id, pid])
		seen[pid] = true
		var cells: Array = p.get("cells", [])
		if cells.is_empty():
			out.append("%s: piece %s owns no cells" % [id, pid])
		if int(p.get("volume", 0)) <= 0:
			out.append("%s: piece %s has no volume" % [id, pid])
		total += int(p.get("volume", 0))
	if room.get("pieces", []).is_empty():
		out.append("%s: no pieces at all" % id)
	var need: = 0
	for t in Tuning.ints("thresholds"):
		need += 1
	if total < int(Tuning.ints("thresholds")[need - 1]):
		out.append("%s: total absence %d cannot reach the last threshold %d" % [id, total, int(Tuning.ints("thresholds")[need - 1])])
	var home: Array = room.get("entity_home", [])
	if home.size() != 3:
		out.append("%s: the entity has no home cell" % id)
	elif not _cell_list(room.get("seed_absence", [])).has(_cell(home)):
		out.append("%s: the entity's home is not inside the seeded absence" % id)
	var start: Array = room.get("player_start", [])
	if start.size() != 3:
		out.append("%s: the player has no start cell" % id)
	var exit_cell: Array = room.get("exit_cell", [])
	if exit_cell.size() != 3:
		out.append("%s: the room has no exit cell" % id)
	return out


static func _cell(a: Array) -> Vector3i:
	return Vector3i(int(a[0]), int(a[1]), int(a[2]))


static func _cell_list(list: Array) -> Array:
	var out: Array = []
	for a in list:
		out.append(_cell(a))
	return out


static func build_grid(room: Dictionary) -> AbsenceGrid:
	var g: = AbsenceGrid.new()
	for a in room.get("seed_absence", []):
		g.seed_absence([_cell(a)])
	for p in room.get("pieces", []):
		var cells: Array = []
		for c in p.get("cells", []):
			cells.append(_cell(c))
		var barriers: Array = []
		for b in p.get("barriers", []):
			barriers.append([_cell(b[0]), _cell(b[1])])
		g.add_piece(str(p.get("id", "")), cells, int(p.get("volume", 1)), str(p.get("kind", "light")), barriers)
	return g


static func start_cell(room: Dictionary) -> Vector3i:
	return _cell(room.get("player_start", [0, 0, 0]))


static func exit_cell(room: Dictionary) -> Vector3i:
	return _cell(room.get("exit_cell", [0, 0, 0]))


static func entity_home(room: Dictionary) -> Vector3i:
	return _cell(room.get("entity_home", [0, 0, 0]))


static func piece_ids(room: Dictionary) -> Array:
	var out: Array = []
	for p in room.get("pieces", []):
		out.append(str(p.get("id", "")))
	return out
