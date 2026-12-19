class_name AbsenceGrid
extends RefCounted






const DIRS: Array[Vector3i] = [
	Vector3i(1, 0, 0), Vector3i(-1, 0, 0), 
	Vector3i(0, 1, 0), Vector3i(0, -1, 0), 
	Vector3i(0, 0, 1), Vector3i(0, 0, -1), 
]

var _pieces: Dictionary = {}
var _absent: Dictionary = {}
var _closed: Dictionary = {}
var _total_absence: int = 0
var _lit: Dictionary = {}


func add_piece(id: String, cells: Array, volume: int, kind: String = "light", barriers: Array = []) -> void :
	if id == "":
		push_error("piece id must not be empty")
		return
	if _pieces.has(id):
		push_error("duplicate piece id: " + id)
		return
	if cells.is_empty() and barriers.is_empty():
		push_error("piece owns neither cells nor a barrier: " + id)
		return
	_pieces[id] = {
		"cells": cells.duplicate(), 
		"barriers": barriers.duplicate(true), 
		"volume": volume, 
		"kind": kind, 
	}
	for pair in barriers:
		_closed[_pair_key(pair[0], pair[1])] = id


func has_piece(id: String) -> bool:
	return _pieces.has(id)


func is_erased(id: String) -> bool:
	if not _pieces.has(id):
		return false
	var p: Dictionary = _pieces[id]
	for c in p["cells"]:
		if not _absent.has(c):
			return false
	for pair in p["barriers"]:
		if _closed.has(_pair_key(pair[0], pair[1])):
			return false
	return true


func erase(id: String) -> bool:
	if not _pieces.has(id):
		return false
	if is_erased(id):
		return false
	var p: Dictionary = _pieces[id]
	for c in p["cells"]:
		_absent[c] = id
	for pair in p["barriers"]:
		_closed.erase(_pair_key(pair[0], pair[1]))
	_total_absence += int(p["volume"])
	return true


func restore(id: String) -> bool:
	if not _pieces.has(id):
		return false
	if not is_erased(id):
		return false
	var p: Dictionary = _pieces[id]
	for c in p["cells"]:
		_absent.erase(c)
	for pair in p["barriers"]:
		_closed[_pair_key(pair[0], pair[1])] = id
	_total_absence -= int(p["volume"])
	return true


func total_absence() -> int:
	return _total_absence




func seed_absence(cells: Array) -> void :
	for c in cells:
		_absent[c] = "seeded"


func set_lit(cells: Array) -> void :
	_lit.clear()
	for c in cells:
		_lit[c] = true


func clear_lit() -> void :
	_lit.clear()


func is_lit(cell: Vector3i) -> bool:
	return _lit.has(cell)


func is_absent(cell: Vector3i) -> bool:
	return _absent.has(cell)



func is_passable(a: Vector3i, b: Vector3i) -> bool:
	return not _closed.has(_pair_key(a, b))


func absent_cells() -> Array:
	var out: Array = _absent.keys()
	out.sort_custom( func(a, b): return _cell_key(a) < _cell_key(b))
	return out


func _cell_key(c: Vector3i) -> String:
	return "%d,%d,%d" % [c.x, c.y, c.z]


func _pair_key(a: Vector3i, b: Vector3i) -> String:
	var ka: = _cell_key(a)
	var kb: = _cell_key(b)
	return ka + "|" + kb if ka < kb else kb + "|" + ka


func _step_allowed(cur: Vector3i, nxt: Vector3i) -> bool:
	return is_absent(nxt) and is_passable(cur, nxt)




func connected(from: Vector3i, to: Vector3i, bridge_level: int = 0) -> bool:
	if not is_absent(from) or not is_absent(to):
		return false
	var seen: Dictionary = {from: true}
	var queue: Array[Vector3i] = [from]
	var head: = 0
	while head < queue.size():
		var cur: Vector3i = queue[head]
		head += 1
		if cur == to:
			return true
		for d in DIRS:
			var step: Vector3i = cur + d
			if _step_allowed(cur, step) and not seen.has(step):
				seen[step] = true
				queue.append(step)
			elif bridge_level >= 3:
				var jump: Vector3i = cur + d * 2
				if not is_absent(step) and is_absent(jump) and not seen.has(jump):
					seen[jump] = true
					queue.append(jump)
	return false



func reachable_from(origin: Vector3i, bridge_level: int = 0) -> Array:
	var out: Array = []
	if not is_absent(origin):
		return out
	var seen: Dictionary = {origin: true}
	var queue: Array[Vector3i] = [origin]
	var head: = 0
	while head < queue.size():
		var cur: Vector3i = queue[head]
		head += 1
		out.append(cur)
		for d in DIRS:
			var step: Vector3i = cur + d
			if _step_allowed(cur, step) and not seen.has(step):
				seen[step] = true
				queue.append(step)
			elif bridge_level >= 3:
				var jump: Vector3i = cur + d * 2
				if not is_absent(step) and is_absent(jump) and not seen.has(jump):
					seen[jump] = true
					queue.append(jump)
	out.sort_custom( func(a, b): return _cell_key(a) < _cell_key(b))
	return out


func to_dict() -> Dictionary:
	return {"absent": _absent.keys(), "total": _total_absence}


func from_dict(d: Dictionary) -> void :
	_absent.clear()
	_total_absence = 0
	for c in d.get("absent", []):
		_absent[c] = "restored"
	_total_absence = int(d.get("total", 0))
