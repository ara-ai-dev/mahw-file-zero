extends SceneTree





var node: Node = null
var frames: = 0
var failures: = 0
var phase: = 0
var lo: = Vector3(1000000000.0, 1000000000.0, 1000000000.0)
var hi: = Vector3(-1000000000.0, -1000000000.0, -1000000000.0)
var start_pos: = Vector3.ZERO


func _initialize() -> void :
	var ps: PackedScene = load("res://main.tscn")
	if ps == null:
		print("CLIP FAIL: scene did not load")
		quit(1)
		return
	node = ps.instantiate()
	root.add_child(node)
	if not node.has_method("_update_entity"):
		print("CLIP FAIL: main.gd did not compile")
		quit(1)
		return
	Engine.max_fps = 30


func _track(p: Vector3) -> void :
	lo = Vector3(min(lo.x, p.x), min(lo.y, p.y), min(lo.z, p.z))
	hi = Vector3(max(hi.x, p.x), max(hi.y, p.y), max(hi.z, p.z))


func _report(fps: int) -> void :
	var inside: = lo.x > -0.6 and hi.x < 18.2 and lo.z > -0.6 and hi.z < 3.2 and lo.y > -0.6
	var moved: = hi.x - lo.x > 0.5 or hi.z - lo.z > 0.5
	if inside and moved:
		print("CLIP ok   %d fps: stayed inside the room, x %.2f..%.2f z %.2f..%.2f y %.2f..%.2f" % [fps, lo.x, hi.x, lo.z, hi.z, lo.y, hi.y])
	else:
		failures += 1
		print("CLIP FAIL %d fps: x %.2f..%.2f z %.2f..%.2f y %.2f..%.2f moved=%s" % [fps, lo.x, hi.x, lo.z, hi.z, lo.y, hi.y, str(moved)])


func _process(_delta: float) -> bool:
	frames += 1
	var player: Node3D = node.get("player")
	var touch: Node = node.get("touch")
	if player == null or touch == null:
		return false


	if frames > 4:
		touch.set("move_vec", Vector2(1.0, -1.0).normalized())
		_track(player.global_position)

	if frames == 5:
		start_pos = player.global_position
	if frames == 125:
		_report(30)
		phase = 1
		lo = Vector3(1000000000.0, 1000000000.0, 1000000000.0)
		hi = Vector3(-1000000000.0, -1000000000.0, -1000000000.0)
		Engine.max_fps = 60

		player.global_position = start_pos
	elif frames == 245:
		_report(60)
		touch.set("move_vec", Vector2.ZERO)
		print("CLIP %s frames=%d" % ["PASS" if failures == 0 else "FAIL", frames])
		quit(0 if failures == 0 else 1)
		return true
	return false
