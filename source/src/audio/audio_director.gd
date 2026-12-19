extends RefCounted




const Tuning = preload("res://src/core/tuning.gd")





static func silence_drop_db(distance: float, radius: float = -1.0) -> float:
	var r: = radius if radius > 0.0 else Tuning.num("silence_radius_m", 12.0)
	if r <= 0.0:
		return 0.0
	var t: float = clamp(1.0 - distance / r, 0.0, 1.0)
	return - t * Tuning.num("silence_drop_max_db", 12.0)



static func in_maintenance(t: float, period: float = -1.0, duration: float = -1.0) -> bool:
	var p: = period if period > 0.0 else Tuning.num("maintenance_period_s", 90.0)
	var d: = duration if duration > 0.0 else Tuning.num("maintenance_silence_s", 3.0)
	if p <= 0.0:
		return false
	var phase: float = fmod(t, p)
	return phase >= 0.0 and phase < d



static func room_tone_db(t: float, distance: float) -> float:
	if in_maintenance(t):
		return Tuning.num("silent_db", -60.0)
	return silence_drop_db(distance)



static func pressure_db(distance: float) -> float:
	var r: = Tuning.num("silence_radius_m", 12.0)
	if distance >= r:
		return Tuning.num("silent_db", -60.0)
	var t: float = clamp(1.0 - distance / r, 0.0, 1.0)
	return Tuning.num("pressure_near_db", -34.0) + t * Tuning.num("pressure_span_db", 30.0)
