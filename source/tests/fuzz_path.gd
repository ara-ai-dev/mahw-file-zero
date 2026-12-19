extends SceneTree





const AbsenceGrid = preload("res://src/core/absence_grid.gd")
const EntityPath = preload("res://src/entity/entity_path.gd")
const Ledger = preload("res://src/core/ledger.gd")
const EntityPace = preload("res://src/core/entity_pace.gd")
const Tuning = preload("res://src/core/tuning.gd")

const RUNS: = 1000

var violations: = {}
var covered: = {
	"runs": 0, 
	"with_route": 0, 
	"without_route": 0, 
	"with_lit": 0, 
	"bridged": 0, 
	"hops_used": 0, 
	"player_inside_absence": 0, 
	"cells_total": 0, 
	"max_cells": 0, 
}


func _violation(kind: String, detail: String) -> void :
	if not violations.has(kind):
		violations[kind] = {"count": 0, "first": detail}
	violations[kind]["count"] += 1


func _initialize() -> void :
	var rng: = RandomNumberGenerator.new()
	rng.seed = 20261214
	for run in range(RUNS):
		_run_one(rng, run)
	_report()
	quit(0 if violations.is_empty() else 1)


func _run_one(rng: RandomNumberGenerator, run: int) -> void :
	var w: int = rng.randi_range(2, 7)
	var d: int = rng.randi_range(1, 3)
	var grid: = AbsenceGrid.new()

	var absent_cells: Array = []
	for x in range(w):
		for z in range(d):
			if rng.randf() < 0.45:
				absent_cells.append(Vector3i(x, 0, z))
	if absent_cells.is_empty():
		absent_cells.append(Vector3i(0, 0, 0))
	grid.seed_absence(absent_cells)

	var piece_count: int = rng.randi_range(0, 4)
	var pieces: Array = []
	for i in range(piece_count):
		var cell: = Vector3i(rng.randi_range(0, w - 1), 0, rng.randi_range(0, d - 1))
		var id: = "p%d" % i
		grid.add_piece(id, [cell], rng.randi_range(1, 8), "load")
		pieces.append(id)

	var led: = Ledger.new()

	for id in pieces:
		if rng.randf() < 0.5:
			grid.erase(id)
			led.add(4)
			if rng.randf() < 0.15:
				grid.erase(id)

	var lit: Array = []
	if rng.randf() < 0.4:
		lit.append(Vector3i(rng.randi_range(0, w - 1), 0, rng.randi_range(0, d - 1)))
		grid.set_lit(lit)
		covered["with_lit"] += 1


	var candidates: Array = grid.absent_cells()
	if candidates.is_empty():
		return
	var from: Vector3i = candidates[rng.randi_range(0, candidates.size() - 1)]
	var player: = Vector3i(rng.randi_range(0, w - 1), 0, rng.randi_range(0, d - 1))
	covered["runs"] += 1
	covered["cells_total"] += w * d
	covered["max_cells"] = max(int(covered["max_cells"]), w * d)
	if grid.is_absent(player):
		covered["player_inside_absence"] += 1
	var bridge: int = led.bridge_cells()
	if bridge > 0:
		covered["bridged"] += 1

	var target: Vector3i = EntityPath.nearest_cell_touching(grid, from, player, bridge)
	var reachable: = target.x < 9000
	if reachable:
		covered["with_route"] += 1
	else:
		covered["without_route"] += 1

	var path: Array = EntityPath.find_path(grid, from, target, bridge) if reachable else []


	if reachable:
		if target == from and path.is_empty():
			pass
		if not path.is_empty() and path[-1] != target:
			_violation("path_does_not_end_at_target", "run %d" % run)

		for c in path:
			if not grid.is_absent(c):
				_violation("path_enters_solid_cell", "run %d cell %s" % [run, str(c)])
			if grid.is_lit(c):
				_violation("path_enters_lit_cell", "run %d cell %s" % [run, str(c)])

		var touching: = false
		for dd in EntityPath.DIRS:
			if target + dd == player:
				touching = true
				break
		if not touching:
			_violation("target_does_not_touch_player", "run %d" % run)

		var prev: = from
		for c in path:
			var manhattan: int = absi(c.x - prev.x) + absi(c.y - prev.y) + absi(c.z - prev.z)
			if manhattan == 1:
				pass
			elif manhattan == 2 and bridge >= 1:
				var mid: = Vector3i((c.x + prev.x) / 2, (c.y + prev.y) / 2, (c.z + prev.z) / 2)
				if grid.is_absent(mid):
					_violation("hop_over_empty_cell", "run %d" % run)
				if grid.is_lit(mid):
					_violation("hop_over_lit_cell", "run %d" % run)
				covered["hops_used"] += 1
			else:
				_violation("illegal_step", "run %d manhattan %d bridge %d" % [run, manhattan, bridge])
			prev = c

		var again: Vector3i = EntityPath.nearest_cell_touching(grid, from, player, bridge)
		if again != target:
			_violation("target_not_deterministic", "run %d" % run)
		var path2: Array = EntityPath.find_path(grid, from, target, bridge)
		if path2.size() != path.size():
			_violation("path_not_deterministic", "run %d" % run)


	if reachable and grid.is_lit(target):
		_violation("target_is_lit", "run %d" % run)


	var level_before: int = led.level
	led.remove(1000)
	if led.level < level_before:
		_violation("ledger_level_fell", "run %d" % run)
	if EntityPace.speed(led.total) > Tuning.num("entity_speed_cap", 2.0) + 0.0001:
		_violation("pace_over_cap", "run %d" % run)


func _report() -> void :
	print("FUZZ runs=%d scenarios_used=%d" % [RUNS, covered["runs"]])
	print("FUZZ coverage: routes %d, no-route %d, with lamp %d, bridging on %d, hops taken %d, player standing inside absence %d, cells per grid %d..%d" % [
		covered["with_route"], covered["without_route"], covered["with_lit"], covered["bridged"], 
		covered["hops_used"], covered["player_inside_absence"], 
		int(covered["cells_total"]) / max(1, int(covered["runs"])), covered["max_cells"]])
	if violations.is_empty():
		print("FUZZ PASS: no invariant broken in %d scenarios" % covered["runs"])
	else:
		for kind in violations:
			print("FUZZ FAIL %s x%d, first at %s" % [kind, violations[kind]["count"], violations[kind]["first"]])
