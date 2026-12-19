extends SceneTree





const AbsenceGrid = preload("res://src/core/absence_grid.gd")
const Ledger = preload("res://src/core/ledger.gd")
const EntityPath = preload("res://src/entity/entity_path.gd")
const Tuning = preload("res://src/core/tuning.gd")
const EntityPace = preload("res://src/core/entity_pace.gd")

const PIECES: = ["slab", "wall", "column"]
const CELL_M: = 2.5

var home: = Vector3i(2, 0, 2)
var player_cell: = Vector3i(5, 0, 0)


func _build_grid() -> AbsenceGrid:
	var g: = AbsenceGrid.new()

	g.seed_absence([
		Vector3i(2, 0, 2), Vector3i(3, 0, 2), Vector3i(4, 0, 2), 
		Vector3i(5, 0, 2), Vector3i(6, 0, 2), 
	])

	g.add_piece("gate_far", [Vector3i(6, 0, 1)], 4, "load")
	g.add_piece("gate_near", [Vector3i(2, 0, 1)], 4, "load")
	g.add_piece("slab_a", [Vector3i(2, 0, 0)], 2, "light")
	g.add_piece("slab_b", [Vector3i(3, 0, 0)], 2, "light")
	g.add_piece("slab_c", [Vector3i(4, 0, 0)], 2, "light")
	g.add_piece("slab_d", [Vector3i(6, 0, 0)], 2, "light")
	return g


func _initialize() -> void :
	var speed: float = Tuning.num("entity_speed", 1.2)
	var reaction: = 0.35
	print("player cell %s, entity home %s, cell %.1f m, entity %.2f m/s" % [str(player_cell), str(home), CELL_M, speed])
	print("thresholds %s" % str(Tuning.ints("thresholds")))
	print("")
	print("history                        tot lv br  reach cell  m/s    secs  path")
	print("---------------------------------------------------------------------")
	var histories: = [
		{"name": "nothing erased", "pieces": []}, 
		{"name": "far gate only", "pieces": ["gate_far"]}, 
		{"name": "few: far gate + far slab", "pieces": ["gate_far", "slab_d"]}, 
		{"name": "many: near gate + 3 slabs", "pieces": ["gate_near", "slab_a", "slab_b", "slab_c"]}, 
		{"name": "everything", "pieces": ["gate_near", "gate_far", "slab_a", "slab_b", "slab_c", "slab_d"]}, 
	]
	for h in histories:
		var g: = _build_grid()
		var led: = Ledger.new()
		for id in h["pieces"]:
			g.erase(id)
			led.add(_volume_of(id))
		var bridge: int = led.bridge_cells()
		var target: Vector3i = EntityPath.nearest_cell_touching(g, home, player_cell, bridge)
		var reachable: = target.x < 9000
		var path: Array = EntityPath.find_path(g, home, target, bridge) if reachable else []
		var cells: = path.size()
		var spd: float = EntityPace.speed(led.total)
		var secs: = (cells * CELL_M / spd) + reaction if cells > 0 else -1.0
		print("%-30s %3d %2d %2d  %-3s %3d %5.2f %7.1f  %s" % [
			h["name"], led.total, led.level, bridge, 
			("yes" if reachable else "no"), cells, spd, secs, 
			(str(path) if cells > 0 else "-")])
	_ledger_section()




func _ledger_section() -> void :
	var speed: float = Tuning.num("entity_speed", 1.2)
	print("")
	print("same absence network, only the ledger level changes (a 9-cell corridor with one solid cell at x=4):")
	var g: = AbsenceGrid.new()
	g.add_piece("hatch", [Vector3i(4, 0, 0)], 4, "load")
	g.seed_absence([
		Vector3i(0, 0, 0), Vector3i(1, 0, 0), Vector3i(2, 0, 0), Vector3i(3, 0, 0), 
		Vector3i(5, 0, 0), Vector3i(6, 0, 0), Vector3i(7, 0, 0), Vector3i(8, 0, 0), 
	])
	var from: = Vector3i(0, 0, 0)
	var to: = Vector3i(8, 0, 0)
	for bridge in [0, 1]:
		var path: Array = EntityPath.find_path(g, from, to, bridge)
		if path.is_empty():
			print("  ledger bridge %d -> no route at all" % bridge)
		else:
			var secs: = (path.size() * CELL_M / speed) + 0.35
			print("  ledger bridge %d -> %d cells, %.1f s, hops over the solid cell: %s" % [bridge, path.size(), secs, str(path)])

	g.erase("hatch")
	for bridge in [0, 1]:
		var path: Array = EntityPath.find_path(g, from, to, bridge)
		var secs: = (path.size() * CELL_M / speed) + 0.35
		print("  hatch erased, bridge %d -> %d cells, %.1f s" % [bridge, path.size(), secs])
	quit(0)


func _volume_of(id: String) -> int:
	match id:
		"gate_far": return 4
		"gate_near": return 4
		"slab_a", "slab_b", "slab_c", "slab_d": return 2
	return 0
