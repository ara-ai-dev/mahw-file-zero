extends RefCounted





const Tuning = preload("res://src/core/tuning.gd")


static func speed(total_absence: int) -> float:
	var base: float = Tuning.num("entity_speed", 1.2)
	var per: float = Tuning.num("entity_speed_per_absence", 0.02)
	var cap: float = Tuning.num("entity_speed_cap", 2.0)
	return min(base + per * float(max(0, total_absence)), cap)
