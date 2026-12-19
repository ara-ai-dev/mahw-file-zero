extends RefCounted





const Tuning = preload("res://src/core/tuning.gd")


static func stick_radius() -> float:
	return Tuning.num("touch_stick_radius_px", 130.0)


static func dead_zone() -> float:
	return Tuning.num("touch_dead_zone_px", 14.0)


static func button_radius(scale: float = 1.0) -> float:
	return Tuning.num("touch_button_radius_px", 96.0) * clamp(scale, 0.7, 1.6)



static func stick_vector(origin: Vector2, current: Vector2, radius: float, dead: float) -> Vector2:
	var d: Vector2 = current - origin
	var l: float = d.length()
	if radius <= 0.0 or l <= dead:
		return Vector2.ZERO
	var t: float = clamp((l - dead) / max(radius - dead, 0.001), 0.0, 1.0)
	return d.normalized() * t



static func button_center(viewport: Vector2, which: String, radius: float) -> Vector2:
	var margin: float = radius + 28.0
	if which == "erase":
		return Vector2(viewport.x - margin, viewport.y - margin)
	return Vector2(viewport.x - margin, viewport.y - margin - radius * 2.0 - radius * 0.55)


static func in_button(pos: Vector2, center: Vector2, radius: float) -> bool:
	return pos.distance_to(center) <= radius



static func zone_of(pos: Vector2, viewport: Vector2, radius: float) -> String:
	if in_button(pos, button_center(viewport, "erase", radius), radius):
		return "erase"
	if in_button(pos, button_center(viewport, "restore", radius), radius):
		return "restore"
	if pos.x < viewport.x * 0.45 and pos.y > viewport.y * 0.45:
		return "stick"
	return "look"



static func look_from_drag(relative: Vector2, sensitivity: float) -> Vector2:
	return Vector2( - relative.x * sensitivity, - relative.y * sensitivity)
