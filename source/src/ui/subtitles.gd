extends CanvasLayer






const Tuning = preload("res://src/core/tuning.gd")

var enabled: = true
var _label: Label = null
var _cue: = ""


func _ready() -> void :
	layer = 6
	_label = Label.new()
	_label.add_theme_font_size_override("font_size", 18)
	_label.add_theme_color_override("font_color", Color(0.91, 0.89, 0.84, 0.85))
	_label.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_label.position = Vector2(0, 64)
	_label.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_label.visible = false
	add_child(_label)


func set_cue(text: String) -> void :
	if text == _cue:
		return
	_cue = text
	if _label == null:
		return
	_label.text = text
	_label.visible = enabled and text != ""
	_label.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_label.position = Vector2( - _label.size.x * 0.5 + get_viewport().get_visible_rect().size.x * 0.5, 64)


func current_cue() -> String:
	return _cue



static func cue_for(distance: float, direction: String, blinking: bool, maintenance: bool) -> String:
	if blinking:
		return "Jump: crossed a solid cell"
	if maintenance:
		return "Scheduled silence: maintenance"
	var near: float = Tuning.num("subtitle_near_m", 8.0)
	var close: float = Tuning.num("subtitle_close_m", 3.0)
	var contact: float = Tuning.num("subtitle_contact_m", 1.2)
	if distance <= contact:
		return "Entity in the adjacent cell %s" % direction
	if distance <= close:
		return "Entity near %s" % direction
	if distance <= near:
		return "Entity in range %s" % direction
	return ""


static func direction_word(relative_angle: float) -> String:
	var a: float = wrapf(relative_angle, - PI, PI)
	if abs(a) <= PI * 0.25:
		return "ahead of you"
	if abs(a) >= PI * 0.75:
		return "behind you"
	return "on your right" if a > 0.0 else "on your left"
