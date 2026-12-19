extends CanvasLayer




const TouchScheme = preload("res://src/ui/touch_scheme.gd")

var move_vec: = Vector2.ZERO
var look_delta: = Vector2.ZERO
var erase_held: = false
var button_scale: = 1.0
var events_seen: = 0

var _restore_pending: = false
var _stick_id: = -1
var _look_id: = -1
var _stick_origin: = Vector2.ZERO
var _stick_current: = Vector2.ZERO
var _erase_id: = -1
var _restore_id: = -1
var _vp: = Vector2(960, 540)
var _ring: Control


func _ready() -> void :
	layer = 5
	_vp = _screen()
	_ring = Control.new()
	_ring.set_anchors_preset(Control.PRESET_FULL_RECT)
	_ring.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ring.draw.connect(_on_draw)
	add_child(_ring)


func radius() -> float:
	return TouchScheme.button_radius(button_scale)


func consume_restore() -> bool:
	var was: = _restore_pending
	_restore_pending = false
	return was


func _screen() -> Vector2:


	var s: Vector2 = get_viewport().get_visible_rect().size
	if s.x < 1.0 or s.y < 1.0:
		s = Vector2(
			float(ProjectSettings.get_setting("display/window/size/viewport_width", 960)), 
			float(ProjectSettings.get_setting("display/window/size/viewport_height", 540)))
	return s


func _input(event: InputEvent) -> void :
	_vp = _screen()
	if event is InputEventScreenTouch or event is InputEventScreenDrag:
		events_seen += 1
	if event is InputEventScreenTouch:
		var t: InputEventScreenTouch = event
		if t.pressed:
			_press(t.index, t.position)
		else:
			_release(t.index)
	elif event is InputEventScreenDrag:
		var d: InputEventScreenDrag = event
		_drag(d.index, d.position, d.relative)
	_ring.queue_redraw()


func _press(id: int, pos: Vector2) -> void :
	var zone: = TouchScheme.zone_of(pos, _vp, radius())
	match zone:
		"erase":
			_erase_id = id
			erase_held = true
		"restore":
			_restore_id = id
			_restore_pending = true
		"stick":
			if _stick_id == -1:
				_stick_id = id
				_stick_origin = pos
				_stick_current = pos
				move_vec = Vector2.ZERO
		_:
			if _look_id == -1:
				_look_id = id


func _drag(id: int, pos: Vector2, relative: Vector2) -> void :
	if id == _stick_id:
		_stick_current = pos
		move_vec = TouchScheme.stick_vector(_stick_origin, _stick_current, TouchScheme.stick_radius(), TouchScheme.dead_zone())
	elif id == _look_id:

		look_delta += relative
	elif id == _erase_id:

		if not TouchScheme.in_button(pos, TouchScheme.button_center(_vp, "erase", radius()), radius() * 1.25):
			_erase_id = -1
			erase_held = false


func _release(id: int) -> void :
	if id == _stick_id:
		_stick_id = -1
		move_vec = Vector2.ZERO
	elif id == _look_id:
		_look_id = -1
	elif id == _erase_id:
		_erase_id = -1
		erase_held = false
	elif id == _restore_id:
		_restore_id = -1


func _on_draw() -> void :
	if _ring == null:
		return
	var r: = radius()
	var ink: = Color(0.91, 0.89, 0.84, 0.16)
	var hot: = Color(0.71, 0.27, 0.18, 0.34)

	for which in ["erase", "restore"]:
		var c: = TouchScheme.button_center(_vp, which, r)
		var col: = hot if (which == "erase" and erase_held) else ink
		_ring.draw_arc(c, r, 0.0, TAU, 48, col, 3.0, true)
		_ring.draw_arc(c, r * 0.45, 0.0, TAU, 32, col, 2.0, true)

	if _stick_id != -1:
		var sr: = TouchScheme.stick_radius()
		_ring.draw_arc(_stick_origin, sr, 0.0, TAU, 48, ink, 2.0, true)
		_ring.draw_circle(_stick_current, 22.0, Color(0.91, 0.89, 0.84, 0.22))
