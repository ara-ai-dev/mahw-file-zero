extends RefCounted





const Tuning = preload("res://src/core/tuning.gd")

var total: int = 0
var level: int = 0

var _thresholds: Array = []


func _init() -> void :
	_thresholds = Tuning.ints("thresholds")
	if _thresholds.is_empty():
		_thresholds = [40, 80, 120]



func add(units: int) -> int:
	total += units
	_recompute()
	return level



func remove(units: int) -> int:
	total = max(0, total - units)
	return level


func _recompute() -> void :
	var reached: = 0
	for t in _thresholds:
		if total >= int(t):
			reached += 1
	if reached > level:
		level = reached



func bridge_cells() -> int:
	return 1 if level >= 2 else 0


func can_bridge() -> bool:
	return level >= 2
