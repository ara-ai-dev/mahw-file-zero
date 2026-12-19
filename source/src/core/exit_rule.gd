extends RefCounted





const Tuning = preload("res://src/core/tuning.gd")


static func levels_needed() -> int:
	return Tuning.ints("thresholds").size()


static func opens(level: int) -> bool:
	var need: = levels_needed()
	if need <= 0:
		return true
	return level >= need
