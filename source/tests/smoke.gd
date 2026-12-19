extends SceneTree





var frames: = 0
var node: Node = null


func _initialize() -> void :
	var ps: PackedScene = load("res://main.tscn")
	if ps == null:
		print("SMOKE FAIL: main.tscn did not load")
		quit(1)
		return
	node = ps.instantiate()
	if node == null:
		print("SMOKE FAIL: main.tscn did not instantiate")
		quit(1)
		return
	root.add_child(node)

	if not node.has_method("_update_entity") or not node.has_method("_save_game"):
		print("SMOKE FAIL: main.gd did not compile")
		quit(1)
		return
	print("SMOKE loaded main.tscn")


func _process(_delta: float) -> bool:
	frames += 1
	if frames >= 60:
		var cell: Variant = node.get("entity_cell")
		var hud: Variant = node.get("hud")
		var ok: = cell != null and hud != null
		print("SMOKE %s frames=%d entity_cell=%s" % ["OK" if ok else "FAIL", frames, str(cell)])
		quit(0 if ok else 1)
		return true
	return false
