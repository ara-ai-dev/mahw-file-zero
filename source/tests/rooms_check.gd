extends SceneTree




const RoomDef = preload("res://src/core/room_def.gd")
const AbsenceGrid = preload("res://src/core/absence_grid.gd")
const Ledger = preload("res://src/core/ledger.gd")
const EntityPath = preload("res://src/entity/entity_path.gd")
const EntityPace = preload("res://src/core/entity_pace.gd")
const Tuning = preload("res://src/core/tuning.gd")

const CELL_M: = 2.5

var failures: = 0


func _check(cond: bool, what: String) -> void :
	if cond:
		print("ROOM ok   %s" % what)
	else:
		failures += 1
		print("ROOM FAIL %s" % what)


func _seconds(cells: int, total: int) -> float:
	if cells <= 0:
		return -1.0
	return cells * CELL_M / EntityPace.speed(total) + 0.35


func _initialize() -> void :
	var rooms: Array = RoomDef.load_all()
	_check(rooms.size() == 3, "three rooms in the table, got %d" % rooms.size())
	for room in rooms:
		var id: = str(room.get("id", "?"))
		var probs: Array = RoomDef.problems(room)
		_check(probs.is_empty(), "%s: the table is sane%s" % [id, ("" if probs.is_empty() else " -> " + str(probs))])
		var g: AbsenceGrid = RoomDef.build_grid(room)
		var home: = RoomDef.entity_home(room)
		_check(g.is_absent(home), "%s: the entity starts inside absence" % id)
		_check(RoomDef.piece_ids(room).size() > 0, "%s: it has pieces to erase" % id)
	_room_r3(RoomDef.by_id(rooms, "R3"))
	_room_r4(RoomDef.by_id(rooms, "R4"))
	_room_r5(RoomDef.by_id(rooms, "R5"))
	print("ROOM %s" % ("PASS" if failures == 0 else "FAIL"))
	quit(0 if failures == 0 else 1)




func _room_r3(room: Dictionary) -> void :
	if room.is_empty():
		_check(false, "R3 missing")
		return
	var g: AbsenceGrid = RoomDef.build_grid(room)
	var home: = RoomDef.entity_home(room)
	var player: = RoomDef.exit_cell(room)
	var led: = Ledger.new()
	var target: Vector3i = EntityPath.nearest_cell_touching(g, home, player, led.bridge_cells())
	_check(target.x >= 9000, "R3: with nothing erased the entity cannot reach the exit cell")
	for id in ["gate_near", "hatch_c"]:
		g.erase(id)
		led.add(4 if id.begins_with("gate") else 2)
	target = EntityPath.nearest_cell_touching(g, home, player, led.bridge_cells())
	var path: Array = EntityPath.find_path(g, home, target, led.bridge_cells()) if target.x < 9000 else []
	print("ROOM R3 numbers: gate + far hatch -> %d cells / %.1f s at %.2f m/s" % [
		path.size(), _seconds(path.size(), led.total), EntityPace.speed(led.total)])
	_check(target.x < 9000, "R3: once the west gate and a floor hatch are gone it can")





func _room_r4(room: Dictionary) -> void :
	if room.is_empty():
		_check(false, "R4 missing")
		return
	var home: = RoomDef.entity_home(room)
	var short_cell: = Vector3i(1, 0, 0)
	var long_cell: = Vector3i(5, 0, 0)
	var results: Array = []
	for pair in [["column_near", "slab_near", short_cell], ["column_far", "slab_far", long_cell]]:
		var g: AbsenceGrid = RoomDef.build_grid(room)
		var led: = Ledger.new()
		for id in [pair[0], pair[1]]:
			g.erase(str(id))
			led.add(4 if str(id).begins_with("column") else 3)
		var target: Vector3i = EntityPath.nearest_cell_touching(g, home, pair[2], led.bridge_cells())
		var path: Array = EntityPath.find_path(g, home, target, led.bridge_cells()) if target.x < 9000 else []
		results.append({"cells": path.size(), "secs": _seconds(path.size(), led.total), "speed": EntityPace.speed(led.total), "total": led.total})
	print("ROOM R4 numbers: short way -> %d cells / %.1f s at %.2f m/s, long way -> %d cells / %.1f s at %.2f m/s" % [
		results[0]["cells"], results[0]["secs"], results[0]["speed"], 
		results[1]["cells"], results[1]["secs"], results[1]["speed"]])
	_check(results[0]["cells"] > 0 and results[1]["cells"] > 0, "R4: both ways expose the player")
	_check(results[0]["secs"] < results[1]["secs"], "R4: the short way exposes him sooner")



func _room_r5(room: Dictionary) -> void :
	if room.is_empty():
		_check(false, "R5 missing")
		return
	var g: AbsenceGrid = RoomDef.build_grid(room)
	var home: = RoomDef.entity_home(room)
	var exit_cell: = RoomDef.exit_cell(room)
	var west: = Vector3i(0, 0, 2)
	var east: = Vector3i(4, 0, 2)
	_check( not g.connected(west, east), "R5: the two chambers start separate")
	var led: = Ledger.new()
	for id in ["wall_west", "floor_0", "floor_1", "floor_2", "floor_3"]:
		g.erase(id)
		led.add(4 if str(id).begins_with("wall") else 2)
	var target: Vector3i = EntityPath.nearest_cell_touching(g, home, exit_cell, led.bridge_cells())
	var path: Array = EntityPath.find_path(g, home, target, led.bridge_cells()) if target.x < 9000 else []
	print("ROOM R5 numbers: route %d cells / %.1f s, chambers still separate=%s" % [
		path.size(), _seconds(path.size(), led.total), str( not g.connected(west, east))])
	_check(path.size() > 0, "R5: crossing the floor exposes the player")
	_check( not g.connected(west, east), "R5: and the two chambers still do not touch")
