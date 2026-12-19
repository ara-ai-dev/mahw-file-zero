extends SceneTree







const TouchScheme = preload("res://src/ui/touch_scheme.gd")

var node: Node = null
var frames: = 0
var failures: = 0
var vp: = Vector2(960, 540)

var _pos0: = Vector3.ZERO
var _rot0: = Vector3.ZERO


func _initialize() -> void :
	var ps: PackedScene = load("res://main.tscn")
	if ps == null:
		print("TOUCH FAIL: scene did not load")
		quit(1)
		return
	node = ps.instantiate()
	root.add_child(node)
	if not node.has_method("_update_entity"):
		print("TOUCH FAIL: main.gd did not compile")
		quit(1)
		return


func _check(cond: bool, what: String) -> void :
	if cond:
		print("TOUCH ok   %s" % what)
	else:
		failures += 1
		print("TOUCH FAIL %s" % what)


func _process(_delta: float) -> bool:
	frames += 1
	var player: Node3D = node.get("player")
	var camera: Camera3D = node.get("camera")
	var touch: Node = node.get("touch")
	if touch == null:
		if frames == 3:
			print("TOUCH FAIL: no touch layer")
			quit(1)
			return true
		return false
	vp = touch.call("_screen")

	if frames == 3:

		var e: = InputEventScreenTouch.new()
		e.index = 7
		e.position = Vector2(200, 400)
		e.pressed = true
		Input.parse_input_event(e)
	elif frames == 5:
		_check(int(touch.get("events_seen")) > 0, "a real touch event reaches the layer")
		touch.call("_release", 7)
		touch.call("_release", 0)
		touch.call("_release", 1)

		_pos0 = player.global_position
		_rot0 = Vector3(player.rotation.y, camera.rotation.x, 0.0)
		var origin: = Vector2(vp.x * 0.12, vp.y * 0.82)
		touch.call("_press", 0, origin)
		touch.call("_drag", 0, Vector2(vp.x * 0.3, vp.y * 0.82), Vector2(40, 0))
		_check(TouchScheme.zone_of(origin, vp, TouchScheme.button_radius(float(touch.get("button_scale")))) == "stick", "the lower left of the screen is the stick")
	elif frames == 24:
		var rot_now: = Vector3(player.rotation.y, camera.rotation.x, 0.0)
		_check(player.global_position.distance_to(_pos0) > 0.05, "a thumb on the stick moves the player")
		_check(rot_now.is_equal_approx(_rot0), "moving with the stick does not turn the view")
		touch.call("_release", 0)
		_pos0 = player.global_position
		_rot0 = Vector3(player.rotation.y, camera.rotation.x, 0.0)

		touch.call("_press", 1, Vector2(vp.x * 0.62, vp.y * 0.3))
		touch.call("_drag", 1, Vector2(vp.x * 0.7, vp.y * 0.34), Vector2(60, 20))
	elif frames == 36:
		var rot_now: = Vector3(player.rotation.y, camera.rotation.x, 0.0)
		_check( not rot_now.is_equal_approx(_rot0), "a drag on the right side turns the view")
		_check(player.global_position.distance_to(_pos0) < 0.05, "looking does not walk")
		touch.call("_release", 1)

		_rot0 = Vector3(player.rotation.y, camera.rotation.x, 0.0)
		var r: float = TouchScheme.button_radius(float(touch.get("button_scale")))
		var c: Vector2 = TouchScheme.button_center(vp, "erase", r)
		_check(TouchScheme.zone_of(c, vp, r) == "erase", "the erase target owns its own pixels")
		touch.call("_press", 2, c)
	elif frames == 38:
		_check(bool(touch.get("erase_held")), "a thumb on the erase target holds the tool")
		var rot_now: = Vector3(player.rotation.y, camera.rotation.x, 0.0)
		_check(rot_now.is_equal_approx(_rot0), "a tap on the erase target does not turn the view")
		var r: float = TouchScheme.button_radius(float(touch.get("button_scale")))
		touch.call("_release", 2)
	elif frames == 42:
		_check( not bool(touch.get("erase_held")), "lifting the thumb releases the tool")
		var r: float = TouchScheme.button_radius(float(touch.get("button_scale")))
		var rc: Vector2 = TouchScheme.button_center(vp, "restore", r)
		_check(TouchScheme.zone_of(rc, vp, r) == "restore", "the restore target owns its own pixels")
		_check(rc.distance_to(TouchScheme.button_center(vp, "erase", r)) > r * 2.0, "the two targets do not overlap")
		touch.call("_press", 3, rc)
	elif frames == 60:
		_check( not bool(touch.call("consume_restore")), "the game consumed the restore tap, not the test")
		var msg: = str(node.get("message"))
		_check(msg.find("Restored") >= 0, "the restore tap reached the game's restore path")

		var small: float = TouchScheme.button_radius(0.7)
		var big: float = TouchScheme.button_radius(1.6)
		_check(big > small * 2.0, "the button size setting scales the targets")
		print("TOUCH %s frames=%d" % ["PASS" if failures == 0 else "FAIL", frames])
		quit(0 if failures == 0 else 1)
		return true
	return false
