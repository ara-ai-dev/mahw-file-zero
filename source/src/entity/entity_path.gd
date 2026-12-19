extends RefCounted



const DIRS: Array[Vector3i] = [
	Vector3i(1, 0, 0), Vector3i(-1, 0, 0), 
	Vector3i(0, 1, 0), Vector3i(0, -1, 0), 
	Vector3i(0, 0, 1), Vector3i(0, 0, -1), 
]


static func _key(c: Vector3i) -> String:
	return "%d,%d,%d" % [c.x, c.y, c.z]


static func _step_ok(grid, cur: Vector3i, nxt: Vector3i) -> bool:

	if grid.has_method("is_lit") and grid.is_lit(nxt):
		return false
	return grid.is_absent(nxt) and grid.is_passable(cur, nxt)




static func find_path(grid, from: Vector3i, to: Vector3i, bridge_cells: int = 0) -> Array:
	if not grid.is_absent(from) or not grid.is_absent(to):
		return []
	var prev: Dictionary = {from: from}
	var queue: Array[Vector3i] = [from]
	var head: = 0
	while head < queue.size():
		var cur: Vector3i = queue[head]
		head += 1
		if cur == to:
			return _rebuild(prev, from, to)
		for d in DIRS:
			var step: Vector3i = cur + d
			if _step_ok(grid, cur, step) and not prev.has(step):
				prev[step] = cur
				queue.append(step)
			elif bridge_cells >= 1:
				var jump: Vector3i = cur + d * 2


				if grid.has_method("is_lit") and (grid.is_lit(jump) or grid.is_lit(step)):
					continue
				if not grid.is_absent(step) and grid.is_absent(jump) and not prev.has(jump):
					prev[jump] = cur
					queue.append(jump)
	return []


static func _rebuild(prev: Dictionary, from: Vector3i, to: Vector3i) -> Array:
	var path: Array = []
	var cur: Vector3i = to
	while cur != from:
		path.append(cur)
		cur = prev[cur]
	path.reverse()
	return path




static func nearest_cell_touching(grid, from: Vector3i, player_cell: Vector3i, bridge_cells: int = 0) -> Vector3i:
	var best: = Vector3i(9999, 9999, 9999)
	var best_len: = 1 << 30
	var reachable: Array = grid.reachable_from(from, 0 if bridge_cells == 0 else 3)
	for c in reachable:
		if grid.has_method("is_lit") and grid.is_lit(c):
			continue
		var touching: = false
		for d in DIRS:
			if c + d == player_cell:
				touching = true
				break
		if not touching:
			continue
		var p: = find_path(grid, from, c, bridge_cells)
		if p.is_empty() and c != from:
			continue
		if p.size() < best_len:
			best_len = p.size()
			best = c
	return best
