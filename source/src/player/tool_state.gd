extends RefCounted



const Tuning = preload("res://src/core/tuning.gd")

var tank: float = 0.0
var lamp_on: bool = false
var holding_id: String = ""
var hold_time: float = 0.0

var _reserved: float = 0.0
var _hold_needed: float = 1.2
var _restore_mult: float = 1.5
var _lamp_drain: float = 1.5


func _init() -> void :
	tank = Tuning.num("tank_max", 100.0)
	_hold_needed = Tuning.num("erase_hold_s", 1.2)
	_restore_mult = Tuning.num("restore_mult", 1.5)
	_lamp_drain = Tuning.num("lamp_drain_per_s", 1.5)


func cost_of(cost: int) -> float:
	return float(cost)


func restore_cost_of(cost: int) -> float:
	return ceil(float(cost) * _restore_mult)


func can_afford(amount: float) -> bool:
	return tank >= amount




func begin_erase(grid, id: String, cost: int) -> bool:
	if holding_id != "":
		return false
	if not grid.has_piece(id) or grid.is_erased(id):
		return false
	if not can_afford(cost_of(cost)):
		return false
	_reserved = cost_of(cost)
	tank -= _reserved
	holding_id = id
	hold_time = 0.0
	return true



func tick(delta: float) -> String:
	if holding_id == "":
		return ""
	hold_time += delta
	if hold_time >= _hold_needed:
		return "done"
	return "holding"



func complete_erase(grid) -> bool:
	if holding_id == "":
		return false
	var id: = holding_id
	holding_id = ""
	_reserved = 0.0
	return grid.erase(id)



func cancel() -> void :
	if holding_id == "":
		return
	tank += _reserved
	holding_id = ""
	_reserved = 0.0
	hold_time = 0.0


func restore(grid, id: String, cost: int) -> bool:
	var price: = restore_cost_of(cost)
	if not can_afford(price):
		return false
	if not grid.restore(id):
		return false
	tank -= price
	return true


func set_lamp(on: bool) -> void :
	lamp_on = on and tank > 0.0


func tick_lamp(delta: float) -> void :
	if not lamp_on:
		return
	tank = max(0.0, tank - _lamp_drain * delta)
	if tank <= 0.0:
		lamp_on = false


func refill() -> void :
	tank = Tuning.num("tank_max", 100.0)
