extends SceneTree



const AbsenceGrid = preload("res://src/core/absence_grid.gd")
const Ledger = preload("res://src/core/ledger.gd")
const ToolState = preload("res://src/player/tool_state.gd")
const EntityPath = preload("res://src/entity/entity_path.gd")
const AudioDirector = preload("res://src/audio/audio_director.gd")
const Tuning = preload("res://src/core/tuning.gd")
const SaveState = preload("res://src/core/save_state.gd")
const ExitRule = preload("res://src/core/exit_rule.gd")
const EntityPace = preload("res://src/core/entity_pace.gd")
const TouchScheme = preload("res://src/ui/touch_scheme.gd")
const Subtitles = preload("res://src/ui/subtitles.gd")

var _failures: int = 0
var _checks: int = 0


func _initialize() -> void :

	_run("sanity", func(): _assert_true(2 + 2 == 4, "2+2"))
	_run("erasing the wall joins two absent cells", _test_erase_connects)
	_run("restoring the wall separates them again", _test_restore_disconnects)
	_run("volume accumulates once per piece", _test_volume_accumulates)
	_run("erase twice is a no-op", _test_erase_twice)
	_run("restore of a present piece is refused", _test_restore_present)
	_run("bridge only from level 3", _test_bridge_level)
	_run("same order gives the same result", _test_determinism)
	_run("save round-trip keeps the grid", _test_roundtrip)
	_run("a closed barrier blocks the step", _test_barrier)

	_run("erase reserves its cost up front", _test_erase_reserves)
	_run("a refused erase debits nothing", _test_erase_refused)
	_run("cancelling refunds and leaves the grid alone", _test_cancel_refunds)
	_run("completing an erase debits once", _test_complete_debits_once)
	_run("restore costs one and a half times", _test_restore_cost)
	_run("restore is refused when the tank is short", _test_restore_refused)
	_run("the lamp drains only while lit", _test_lamp_drain)
	_run("the tank never goes negative", _test_tank_floor)

	_run("thresholds climb one step at a time", _test_thresholds)
	_run("restoring does not undo the level", _test_level_latches)
	_run("the entity may bridge from the second threshold", _test_bridge_unlock)

	_run("path walks only through absent cells", _test_path_only_absence)
	_run("no path through a solid wall", _test_no_path_through_wall)
	_run("bridging needs the bridge allowance", _test_path_bridge)
	_run("the same grid gives the same path", _test_path_deterministic)
	_run("it finds a cell touching the player", _test_nearest_touching)

	_run("silence falls with distance and stops at the radius", _test_silence_curve)
	_run("maintenance silences on schedule only", _test_maintenance)
	_run("room tone is silent during maintenance", _test_room_tone_layers)
	_run("pressure only exists up close", _test_pressure)

	_run("a saved run reads back the same", _test_save_roundtrip)
	_run("clearing a run leaves nothing to resume", _test_save_clear)
	_run("settings survive a restart", _test_settings_roundtrip)
	_run("the audio numbers live in tuning.json", _test_audio_tuning_keys)
	_run("pressure rises only up close", _test_pressure_curve)
	_run("maintenance silence is not danger", _test_maintenance_silence)

	_run("the door stays shut with everything still in place", _test_door_shut)
	_run("the door opens only at the last threshold", _test_door_opens)
	_run("the pace rises with absence and stops at the cap", _test_pace)

	_run("the stick has a dead zone and clamps at its radius", _test_stick)
	_run("each part of the screen owns its own pixels", _test_zones)
	_run("a drag turns the view, a tap does not", _test_look_from_drag)
	_run("the button size setting scales both targets", _test_button_scale)
	_run("a lit cell stops the entity entering it", _test_lit_blocks_entity)

	_run("the subtitle says how close and which side", _test_subtitle_bands)
	_run("the subtitle names a scheduled silence as maintenance", _test_subtitle_maintenance)
	print("RESULT checks=%d failures=%d" % [_checks, _failures])
	quit(1 if _failures > 0 else 0)




func _test_erase_connects() -> void :
	var g: = _two_rooms()
	g.erase("a")
	g.erase("b")
	_assert_false(g.connected(Vector3i(0, 0, 0), Vector3i(2, 0, 0)), "before the wall: separate")
	g.erase("wall")
	_assert_true(g.connected(Vector3i(0, 0, 0), Vector3i(2, 0, 0)), "after the wall: joined")


func _test_restore_disconnects() -> void :
	var g: = _two_rooms()
	for id in ["a", "b", "wall"]:
		g.erase(id)
	g.restore("wall")
	_assert_false(g.connected(Vector3i(0, 0, 0), Vector3i(2, 0, 0)), "restored: separate again")


func _test_volume_accumulates() -> void :
	var g: = _two_rooms()
	_assert_int(g.total_absence(), 0, "empty at start")
	g.erase("wall")
	_assert_int(g.total_absence(), 4, "wall adds 4")
	g.erase("slab")
	_assert_int(g.total_absence(), 6, "slab adds 2")
	g.restore("wall")
	_assert_int(g.total_absence(), 2, "restore takes 4 back")


func _test_erase_twice() -> void :
	var g: = _two_rooms()
	_assert_true(g.erase("wall"), "first erase accepted")
	_assert_false(g.erase("wall"), "second erase refused")
	_assert_int(g.total_absence(), 4, "volume counted once")


func _test_restore_present() -> void :
	var g: = _two_rooms()
	_assert_false(g.restore("wall"), "restore refused when present")


func _test_bridge_level() -> void :
	var g: = AbsenceGrid.new()
	g.add_piece("a", [Vector3i(0, 0, 0)], 1)
	g.add_piece("b", [Vector3i(2, 0, 0)], 1)
	g.erase("a")
	g.erase("b")
	_assert_false(g.connected(Vector3i(0, 0, 0), Vector3i(2, 0, 0), 2), "level 2 cannot jump")
	_assert_true(g.connected(Vector3i(0, 0, 0), Vector3i(2, 0, 0), 3), "level 3 jumps one cell")


func _test_determinism() -> void :
	var a: = _two_rooms()
	var b: = _two_rooms()
	for id in ["a", "wall", "b", "slab", "wall"]:
		a.erase(id)
		b.erase(id)
	_assert_int(a.total_absence(), b.total_absence(), "same total")
	_assert_true(a.absent_cells() == b.absent_cells(), "same cell list")
	_assert_true(a.reachable_from(Vector3i(0, 0, 0), 3) == b.reachable_from(Vector3i(0, 0, 0), 3), "same reachable set")


func _test_roundtrip() -> void :
	var g: = _two_rooms()
	for id in ["a", "b", "wall", "slab"]:
		g.erase(id)
	var saved: Dictionary = g.to_dict()
	var h: = _two_rooms()
	h.from_dict(saved)
	_assert_int(h.total_absence(), g.total_absence(), "total survives save")
	_assert_true(h.is_absent(Vector3i(1, 0, 0)), "cell survives save")
	_assert_true(h.connected(Vector3i(0, 0, 0), Vector3i(2, 0, 0)), "topology survives save")




func _test_barrier() -> void :

	var g: = AbsenceGrid.new()
	g.add_piece("a", [Vector3i(0, 0, 0)], 1)
	g.add_piece("b", [Vector3i(1, 0, 0)], 1)
	g.add_piece("door", [], 3, "load", [[Vector3i(0, 0, 0), Vector3i(1, 0, 0)]])
	g.erase("a")
	g.erase("b")
	_assert_false(g.connected(Vector3i(0, 0, 0), Vector3i(1, 0, 0)), "blocked while the barrier stands")
	_assert_int(g.total_absence(), 2, "the barrier has not paid volume yet")
	g.erase("door")
	_assert_true(g.connected(Vector3i(0, 0, 0), Vector3i(1, 0, 0)), "open after erasing the barrier")
	_assert_int(g.total_absence(), 5, "barrier adds its volume")
	g.restore("door")
	_assert_false(g.connected(Vector3i(0, 0, 0), Vector3i(1, 0, 0)), "blocked again after restore")

func _test_erase_reserves() -> void :
	var g: = _two_rooms()
	var t: = ToolState.new()
	var start: = t.tank
	_assert_true(t.begin_erase(g, "wall", 12), "erase begins")
	_assert_float(t.tank, start - 12.0, "cost reserved immediately")


func _test_erase_refused() -> void :
	var g: = _two_rooms()
	var t: = ToolState.new()
	t.tank = 5.0
	_assert_false(t.begin_erase(g, "wall", 12), "cannot afford")
	_assert_float(t.tank, 5.0, "nothing debited")
	_assert_false(g.is_erased("wall"), "grid untouched")


func _test_cancel_refunds() -> void :
	var g: = _two_rooms()
	var t: = ToolState.new()
	var start: = t.tank
	t.begin_erase(g, "wall", 12)
	t.tick(0.5)
	t.cancel()
	_assert_float(t.tank, start, "refunded in full")
	_assert_false(g.is_erased("wall"), "grid untouched")
	_assert_true(t.holding_id == "", "hold released")


func _test_complete_debits_once() -> void :
	var g: = _two_rooms()
	var t: = ToolState.new()
	var start: = t.tank
	t.begin_erase(g, "wall", 12)
	var state: = t.tick(2.0)
	_assert_true(state == "done", "hold completes")
	var ok: = t.complete_erase(g)
	_assert_true(ok, "erase applied")
	_assert_float(t.tank, start - 12.0, "debited once, not twice")
	_assert_true(g.is_erased("wall"), "grid updated")


func _test_restore_cost() -> void :
	var g: = _two_rooms()
	var t: = ToolState.new()
	g.erase("wall")
	var start: = t.tank
	_assert_true(t.restore(g, "wall", 12), "restore applied")
	_assert_float(t.tank, start - 18.0, "12 x 1.5 = 18")


func _test_restore_refused() -> void :
	var g: = _two_rooms()
	var t: = ToolState.new()
	t.tank = 10.0
	g.erase("wall")
	_assert_false(t.restore(g, "wall", 12), "cannot afford 18")
	_assert_true(g.is_erased("wall"), "wall stays erased")


func _test_lamp_drain() -> void :
	var t: = ToolState.new()
	var start: = t.tank
	t.set_lamp(true)
	t.tick_lamp(2.0)
	_assert_float(t.tank, start - 3.0, "1.5 per second for 2 s")
	t.set_lamp(false)
	t.tick_lamp(2.0)
	_assert_float(t.tank, start - 3.0, "no drain while off")


func _test_tank_floor() -> void :
	var t: = ToolState.new()
	t.tank = 1.0
	t.set_lamp(true)
	t.tick_lamp(10.0)
	_assert_float(t.tank, 0.0, "clamped at zero")
	_assert_false(t.lamp_on, "lamp dies with the tank")




func _test_thresholds() -> void :
	var t: Array = Tuning.ints("thresholds")
	var l: = Ledger.new()
	_assert_int(l.add(int(t[0])), 1, "the first threshold reaches level 1")
	_assert_int(l.add(1), 1, "one unit over is still level 1")
	_assert_int(l.add(int(t[1]) - int(t[0]) - 1), 2, "the second threshold reaches level 2")
	_assert_int(l.add(int(t[2]) - int(t[1])), 3, "the third threshold reaches level 3")


func _test_level_latches() -> void :
	var t: Array = Tuning.ints("thresholds")
	var l: = Ledger.new()
	l.add(int(t[1]))
	l.remove(int(t[1]))
	_assert_int(l.total, 0, "total came back down")
	_assert_int(l.level, 2, "level stayed where it climbed")


func _test_bridge_unlock() -> void :
	var t: Array = Tuning.ints("thresholds")
	var l: = Ledger.new()
	_assert_false(l.can_bridge(), "no bridge at level 0")
	l.add(int(t[0]))
	_assert_false(l.can_bridge(), "no bridge at level 1")
	l.add(int(t[1]) - int(t[0]))
	_assert_true(l.can_bridge(), "bridge at level 2")




func _test_path_only_absence() -> void :
	var g: = _two_rooms()
	for id in ["a", "b", "wall"]:
		g.erase(id)
	var path: = EntityPath.find_path(g, Vector3i(0, 0, 0), Vector3i(2, 0, 0))
	_assert_int(path.size(), 2, "two steps through the wall cell")
	for c in path:
		_assert_true(g.is_absent(c), "step %s is absent" % str(c))


func _test_no_path_through_wall() -> void :
	var g: = _two_rooms()
	g.erase("a")
	g.erase("b")
	_assert_int(EntityPath.find_path(g, Vector3i(0, 0, 0), Vector3i(2, 0, 0)).size(), 0, "no path while the wall stands")


func _test_path_bridge() -> void :
	var g: = AbsenceGrid.new()
	g.add_piece("a", [Vector3i(0, 0, 0)], 1)
	g.add_piece("b", [Vector3i(2, 0, 0)], 1)
	g.erase("a")
	g.erase("b")
	_assert_int(EntityPath.find_path(g, Vector3i(0, 0, 0), Vector3i(2, 0, 0), 0).size(), 0, "no path without bridging")
	_assert_int(EntityPath.find_path(g, Vector3i(0, 0, 0), Vector3i(2, 0, 0), 1).size(), 1, "one hop with bridging")


func _test_path_deterministic() -> void :
	var a: = _two_rooms()
	var b: = _two_rooms()
	for id in ["a", "b", "wall", "slab"]:
		a.erase(id)
		b.erase(id)
	_assert_true(
		EntityPath.find_path(a, Vector3i(0, 0, 0), Vector3i(2, 0, 0), 1) == EntityPath.find_path(b, Vector3i(0, 0, 0), Vector3i(2, 0, 0), 1), 
		"same path twice"
	)


func _test_nearest_touching() -> void :
	var g: = _two_rooms()
	g.erase("a")
	g.erase("wall")
	var cell: = EntityPath.nearest_cell_touching(g, Vector3i(0, 0, 0), Vector3i(1, 0, 1), 0)
	_assert_true(cell == Vector3i(1, 0, 0), "picks the wall cell touching the player")




func _test_silence_curve() -> void :
	_assert_float(AudioDirector.silence_drop_db(0.0, 12.0), -12.0, "on top of you")
	_assert_float(AudioDirector.silence_drop_db(6.0, 12.0), -6.0, "halfway")
	_assert_float(AudioDirector.silence_drop_db(12.0, 12.0), 0.0, "at the radius")
	_assert_float(AudioDirector.silence_drop_db(30.0, 12.0), 0.0, "beyond the radius")


func _test_maintenance() -> void :
	_assert_false(AudioDirector.in_maintenance(89.0, 90.0, 3.0), "before the window")
	_assert_true(AudioDirector.in_maintenance(90.0, 90.0, 3.0), "first frame of the window")
	_assert_true(AudioDirector.in_maintenance(92.9, 90.0, 3.0), "still inside")
	_assert_false(AudioDirector.in_maintenance(93.0, 90.0, 3.0), "after the window")
	_assert_true(AudioDirector.in_maintenance(180.5, 90.0, 3.0), "it repeats")


func _test_room_tone_layers() -> void :
	_assert_float(AudioDirector.room_tone_db(10.0, 0.0), -12.0, "close, no maintenance")
	_assert_float(AudioDirector.room_tone_db(90.5, 0.0), -60.0, "maintenance wins")
	_assert_float(AudioDirector.room_tone_db(10.0, 40.0), 0.0, "far away is untouched")


func _test_pressure() -> void :
	_assert_true(AudioDirector.pressure_db(1.0) > AudioDirector.pressure_db(8.0), "closer is louder")
	_assert_float(AudioDirector.pressure_db(20.0), -60.0, "silent beyond the radius")


func _two_rooms() -> AbsenceGrid:


	var g: = AbsenceGrid.new()
	g.add_piece("a", [Vector3i(0, 0, 0)], 1, "light")
	g.add_piece("b", [Vector3i(2, 0, 0)], 1, "light")
	g.add_piece("wall", [Vector3i(1, 0, 0)], 4, "load")
	g.add_piece("slab", [Vector3i(0, 0, 1)], 2, "light")
	return g




func _run(name: String, fn: Callable) -> void :
	var before: = _failures
	fn.call()
	if _failures == before:
		print("PASS  %s" % name)
	else:
		print("FAIL  %s" % name)


func _assert_true(cond: bool, what: String) -> void :
	_checks += 1
	if not cond:
		_failures += 1
		print("      expected true: " + what)


func _assert_false(cond: bool, what: String) -> void :
	_checks += 1
	if cond:
		_failures += 1
		print("      expected false: " + what)


func _assert_int(got: int, want: int, what: String) -> void :
	_checks += 1
	if got != want:
		_failures += 1
		print("      %s: got %d want %d" % [what, got, want])


func _assert_float(got: float, want: float, what: String) -> void :
	_checks += 1
	if abs(got - want) > 0.001:
		_failures += 1
		print("      %s: got %.3f want %.3f" % [what, got, want])


func _test_save_roundtrip() -> void :
	SaveState.clear_run()
	var data: = {"v": 1, "erased": ["slab", "wall"], "tank": 41.5, "lamp": true, "pos": [1.0, 2.0, 3.0], "elapsed": 12.25}
	_assert_true(SaveState.save(data), "save accepted")
	var back: Dictionary = SaveState.load_run()
	_assert_int(back.get("erased", []).size(), 2, "erased count")
	_assert_float(float(back.get("tank", 0.0)), 41.5, "tank")
	_assert_true(bool(back.get("lamp", false)), "lamp")
	_assert_float(float(back.get("elapsed", 0.0)), 12.25, "elapsed")
	SaveState.clear_run()


func _test_save_clear() -> void :
	SaveState.save({"v": 1})
	_assert_true(SaveState.has_run(), "a run exists")
	SaveState.clear_run()
	_assert_false(SaveState.has_run(), "cleared")
	_assert_true(SaveState.load_run().is_empty(), "nothing to resume")


func _test_settings_roundtrip() -> void :
	SaveState.save_settings({"master_db": -6.0, "sens_mult": 1.4})
	var s: Dictionary = SaveState.load_settings()
	_assert_float(float(s.get("master_db", 0.0)), -6.0, "master volume")
	_assert_float(float(s.get("sens_mult", 1.0)), 1.4, "sensitivity")
	SaveState.save_settings({"master_db": 0.0, "sens_mult": 1.0})


func _test_audio_tuning_keys() -> void :
	_assert_float(Tuning.num("silence_drop_max_db", -999.0), 12.0, "max drop in tuning")
	_assert_float(Tuning.num("silent_db", -999.0), -60.0, "silent floor in tuning")
	_assert_float(Tuning.num("pressure_near_db", -999.0), -34.0, "pressure floor in tuning")
	_assert_float(Tuning.num("pressure_span_db", -999.0), 30.0, "pressure span in tuning")


func _test_pressure_curve() -> void :
	var silent: float = Tuning.num("silent_db", -60.0)
	_assert_float(AudioDirector.pressure_db(0.0), -4.0, "pressure at contact")
	_assert_float(AudioDirector.pressure_db(999.0), silent, "no pressure far away")
	_assert_true(AudioDirector.pressure_db(3.0) > AudioDirector.pressure_db(9.0), "closer is louder")


func _test_maintenance_silence() -> void :
	var silent: float = Tuning.num("silent_db", -60.0)
	_assert_true(AudioDirector.in_maintenance(0.5), "inside the scheduled silence")
	_assert_false(AudioDirector.in_maintenance(30.0), "outside it")
	_assert_float(AudioDirector.room_tone_db(0.5, 100.0), silent, "silence during maintenance")
	_assert_float(AudioDirector.room_tone_db(30.0, 0.0), -12.0, "tone drops to the floor at contact")


func _test_door_shut() -> void :

	var l: = Ledger.new()
	_assert_int(l.total, 0, "nothing erased yet")
	_assert_false(ExitRule.opens(l.level), "door shut at level 0")
	var need: int = ExitRule.levels_needed()
	_assert_int(need, 3, "three thresholds, three levels to earn")


func _test_door_opens() -> void :
	var l: = Ledger.new()
	var t: Array = Tuning.ints("thresholds")
	l.add(int(t[0]))
	_assert_false(ExitRule.opens(l.level), "still shut at level 1")
	l.add(int(t[1]) - int(t[0]))
	_assert_false(ExitRule.opens(l.level), "still shut at level 2")
	l.add(int(t[2]) - int(t[1]))
	_assert_true(ExitRule.opens(l.level), "open at the last threshold")


func _test_pace() -> void :
	var base: float = Tuning.num("entity_speed", 1.2)
	var per: float = Tuning.num("entity_speed_per_absence", 0.02)
	var cap: float = Tuning.num("entity_speed_cap", 2.0)
	var walk: float = Tuning.num("player_speed", 3.2)
	_assert_float(EntityPace.speed(0), base, "no absence, base speed")
	_assert_float(EntityPace.speed(10), base + per * 10.0, "ten units of absence")
	_assert_float(EntityPace.speed(100000), cap, "the cap holds")
	_assert_true(cap < walk, "the cap sits below the player's walk")


func _test_stick() -> void :
	var origin: = Vector2(100, 400)
	_assert_true(TouchScheme.stick_vector(origin, origin + Vector2(3, 0), 130.0, 14.0) == Vector2.ZERO, "inside the dead zone is nothing")
	var half: Vector2 = TouchScheme.stick_vector(origin, origin + Vector2(70, 0), 130.0, 14.0)
	_assert_true(half.x > 0.3 and half.x < 0.6, "half a radius is about half a push")
	var full: Vector2 = TouchScheme.stick_vector(origin, origin + Vector2(400, 0), 130.0, 14.0)
	_assert_float(full.length(), 1.0, "past the radius clamps to one")
	var up: Vector2 = TouchScheme.stick_vector(origin, origin + Vector2(0, -130), 130.0, 14.0)
	_assert_true(up.y < -0.5, "pushing up is forward")


func _test_zones() -> void :
	var vp: = Vector2(1280, 720)
	var r: = TouchScheme.button_radius(1.0)
	_assert_true(TouchScheme.zone_of(Vector2(150, 590), vp, r) == "stick", "lower left is the stick")
	_assert_true(TouchScheme.zone_of(Vector2(800, 220), vp, r) == "look", "upper right is look")
	_assert_true(TouchScheme.zone_of(TouchScheme.button_center(vp, "erase", r), vp, r) == "erase", "erase target")
	_assert_true(TouchScheme.zone_of(TouchScheme.button_center(vp, "restore", r), vp, r) == "restore", "restore target")
	var gap: float = TouchScheme.button_center(vp, "restore", r).distance_to(TouchScheme.button_center(vp, "erase", r))
	_assert_true(gap > r * 2.0, "the two targets cannot be hit by the same thumb at once")


func _test_look_from_drag() -> void :
	var turn: Vector2 = TouchScheme.look_from_drag(Vector2(50, 0), 0.004)
	_assert_true(turn.x < 0.0, "dragging right turns right")
	_assert_float(TouchScheme.look_from_drag(Vector2.ZERO, 0.004).length(), 0.0, "a tap turns nothing")


func _test_button_scale() -> void :
	var small: = TouchScheme.button_radius(0.7)
	var big: = TouchScheme.button_radius(1.6)
	_assert_true(small < TouchScheme.button_radius(1.0), "smaller setting, smaller target")
	_assert_true(big > TouchScheme.button_radius(1.0), "bigger setting, bigger target")
	_assert_float(TouchScheme.button_radius(9.0), TouchScheme.button_radius(1.6), "the setting is clamped")


func _test_lit_blocks_entity() -> void :
	var g: = AbsenceGrid.new()
	g.add_piece("hatch", [Vector3i(4, 0, 0)], 4, "load")
	g.seed_absence([
		Vector3i(0, 0, 0), Vector3i(1, 0, 0), Vector3i(2, 0, 0), Vector3i(3, 0, 0), 
		Vector3i(5, 0, 0), Vector3i(6, 0, 0), 
	])
	var from: = Vector3i(0, 0, 0)
	var to: = Vector3i(6, 0, 0)
	_assert_true(EntityPath.find_path(g, from, to, 1).size() > 0, "a route exists with nothing lit")
	g.set_lit([Vector3i(5, 0, 0)])
	_assert_true(g.is_lit(Vector3i(5, 0, 0)), "the lamp holds a cell")
	_assert_true(EntityPath.find_path(g, from, to, 1).is_empty(), "the entity will not step into a lit cell")
	g.clear_lit()
	_assert_false(g.is_lit(Vector3i(5, 0, 0)), "the lamp can let go")
	_assert_true(EntityPath.find_path(g, from, to, 1).size() > 0, "and the route comes back")


func _test_subtitle_bands() -> void :
	var near: float = Tuning.num("subtitle_near_m", 8.0)
	var close: float = Tuning.num("subtitle_close_m", 3.0)
	var contact: float = Tuning.num("subtitle_contact_m", 1.2)
	_assert_true(Subtitles.cue_for(near + 5.0, "ahead of you", false, false) == "", "out of range says nothing")
	_assert_true(Subtitles.cue_for(near - 0.5, "ahead of you", false, false).find("range") >= 0, "in range")
	_assert_true(Subtitles.cue_for(close - 0.5, "ahead of you", false, false).find("near") >= 0, "close")
	_assert_true(Subtitles.cue_for(contact - 0.1, "ahead of you", false, false).find("adjacent") >= 0, "contact")
	_assert_true(Subtitles.cue_for(close - 0.5, Subtitles.direction_word(0.0), false, false).find("ahead") >= 0, "ahead")
	_assert_true(Subtitles.cue_for(close - 0.5, Subtitles.direction_word(PI), false, false).find("behind") >= 0, "behind")
	_assert_true(Subtitles.cue_for(close - 0.5, Subtitles.direction_word(PI * 0.5), false, false).find("right") >= 0, "right")
	_assert_true(Subtitles.cue_for(close - 0.5, Subtitles.direction_word( - PI * 0.5), false, false).find("left") >= 0, "left")


func _test_subtitle_maintenance() -> void :
	var m: String = Subtitles.cue_for(1.0, "ahead of you", false, true)
	_assert_true(m.find("maintenance") >= 0, "a scheduled silence is named as maintenance")
	_assert_true(m.find("Entity") < 0, "and is not blamed on the thing")
	var b: String = Subtitles.cue_for(1.0, "ahead of you", true, false)
	_assert_true(b.find("Jump") >= 0, "the bridge announces itself")
