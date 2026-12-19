extends SceneTree




var node: Node = null
var frames: = 0
var failures: = 0


func _initialize() -> void :
	var ps: PackedScene = load("res://main.tscn")
	node = ps.instantiate()
	root.add_child(node)
	if not node.has_method("_load_next_room"):
		print("FLOW FAIL: main.gd has no room transition")
		quit(1)


func _check(cond: bool, what: String) -> void :
	if cond:
		print("FLOW ok   %s" % what)
	else:
		failures += 1
		print("FLOW FAIL %s" % what)


func _process(_delta: float) -> bool:
	frames += 1
	if frames == 6:
		var room: Dictionary = node.get("room")
		_check(str(room.get("id", "")) == "R3", "the run starts in R3, got %s" % str(room.get("id", "?")))
	elif frames == 10:
		node.call("_finish")
	elif frames == 16:
		var room: Dictionary = node.get("room")
		var ledger = node.get("ledger")
		var pieces: Dictionary = node.get("pieces")
		_check(str(room.get("id", "")) == "R4", "finishing R3 loads R4, got %s" % str(room.get("id", "?")))
		_check(int(ledger.total) == 0, "the ledger starts clean in the new room, got %d" % int(ledger.total))
		_check(pieces.has("column_near"), "R4's own pieces are built")
		_check( not pieces.has("gate_near"), "R3's pieces are gone")
		var cell = node.get("entity_cell")
		_check(str(cell) == "(0, 0, 2)", "the thing is at R4's home, got %s" % str(cell))
		var grid = node.get("grid")
		_check(bool(grid.is_absent(Vector3i(0, 0, 2))), "R4's seeded absence is in the grid")
	elif frames == 22:
		node.call("_finish")
	elif frames == 28:
		var room: Dictionary = node.get("room")
		_check(str(room.get("id", "")) == "R5", "finishing R4 loads R5, got %s" % str(room.get("id", "?")))
	elif frames == 34:
		node.call("_finish")
	elif frames == 40:
		var room: Dictionary = node.get("room")
		var finished: bool = node.get("finished")
		_check(str(room.get("id", "")) == "R5", "after the last room the run stays in it")
		_check(finished, "and the run is marked finished")
		print("FLOW %s" % ("PASS" if failures == 0 else "FAIL"))
		quit(0 if failures == 0 else 1)
		return true
	return false
