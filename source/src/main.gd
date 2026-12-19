extends Node3D



const AbsenceGrid = preload("res://src/core/absence_grid.gd")
const Ledger = preload("res://src/core/ledger.gd")
const ToolState = preload("res://src/player/tool_state.gd")
const EntityPath = preload("res://src/entity/entity_path.gd")
const Tuning = preload("res://src/core/tuning.gd")
const AudioDirector = preload("res://src/audio/audio_director.gd")
const SaveState = preload("res://src/core/save_state.gd")
const ExitRule = preload("res://src/core/exit_rule.gd")
const EntityPace = preload("res://src/core/entity_pace.gd")
const TouchScheme = preload("res://src/ui/touch_scheme.gd")
const TouchControls = preload("res://src/ui/touch_controls.gd")
const Subtitles = preload("res://src/ui/subtitles.gd")
const RoomDef = preload("res://src/core/room_def.gd")

const CELL: = 2.5

var grid
var ledger
var tool
var player: CharacterBody3D
var camera: Camera3D
var lamp: SpotLight3D
var entity: Node3D
var entity_cell: = Vector3i(2, 0, 2)
var hud: Dictionary = {}
var pieces: Dictionary = {}
var erase_stack: Array = []
var focus_id: = ""
var message: = ""
var message_timer: = 0.0
var entity_step: = 0.0
var entity_target: = Vector3i(9999, 9999, 9999)
var elapsed: = 0.0
var finished: = false
var last_level: = 0
var audio: Dictionary = {}
var audio_panel: = false
var settings_panel: = false
var blink_timer: = 0.0
var touch: CanvasLayer = null
var button_scale: = 1.0
var lit_cell: = Vector3i(9999, 9999, 9999)
var subtitles: CanvasLayer = null
var subtitles_on: = true
var rooms: Array = []
var room_index: = 0
var room: Dictionary = {}
var room_nodes: Array = []
var master_db: = 0.0
var sens_mult: = 1.0
var saved_note: = ""
var _shot_frames: = -1
var _demo: = false
var _demo_frames: = 0
var _demo_done: = false
var _erase_save: = false
var _resume_check: = false
var _bridge_check: = false
var _blinks: = 0


func _ready() -> void :
	_setup_input()
	_build_environment()
	grid = AbsenceGrid.new()
	ledger = Ledger.new()
	tool = ToolState.new()
	rooms = RoomDef.load_all()
	room_index = 0
	room = rooms[0] if rooms.size() > 0 else {}
	_build_room()
	_build_player()
	_build_entity()
	_build_hud()
	_build_touch()
	_build_subtitles()
	_build_audio()
	_load_settings()
	_apply_volume()
	Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)
	if "--shot" in OS.get_cmdline_user_args():
		_shot_frames = 60
	if "--demo" in OS.get_cmdline_user_args():
		_demo = true
	_bridge_check = "--bridge-check" in OS.get_cmdline_user_args()
	if _bridge_check:
		_apply_saved_erase("hatch_c")
		_apply_saved_erase("gate_near")
		player.global_position = Vector3(13.75, 0.9, 1.25)
		print("BRIDGECHECK level=%d bridge=%d total=%d speed=%.2f" % [ledger.level, ledger.bridge_cells(), ledger.total, EntityPace.speed(ledger.total)])
	_erase_save = "--erase-save" in OS.get_cmdline_user_args()
	_resume_check = "--resume-check" in OS.get_cmdline_user_args()
	if not _demo and _shot_frames < 0 and not _erase_save and not ("--smoke" in OS.get_cmdline_user_args()):
		_load_game()
	if _resume_check:
		print("RESUMECHECK erased=%s total=%d tank=%d" % [str(grid.is_erased("hatch_a")), ledger.total, int(round(tool.tank))])
		get_tree().quit(0 if (grid.is_erased("hatch_a") and ledger.total == 2) else 1)
		return


func _setup_input() -> void :
	_add_key("move_forward", KEY_W)
	_add_key("move_back", KEY_S)
	_add_key("move_left", KEY_A)
	_add_key("move_right", KEY_D)
	_add_key("lamp", KEY_F)
	_add_key("slow", KEY_SHIFT)
	_add_key("restore", KEY_R)
	_add_mouse("erase", MOUSE_BUTTON_LEFT)
	_add_mouse("restore_mouse", MOUSE_BUTTON_RIGHT)
	_add_key("release_mouse", KEY_ESCAPE)
	_add_key("audio_levels", KEY_M)
	_add_key("settings", KEY_TAB)
	_add_key("save_game", KEY_F5)
	_add_key("load_game", KEY_F9)
	_add_key("new_run", KEY_F10)
	_add_key("vol_down", KEY_BRACKETLEFT)
	_add_key("vol_up", KEY_BRACKETRIGHT)
	_add_key("sens_down", KEY_COMMA)
	_add_key("sens_up", KEY_PERIOD)
	_add_key("button_down", KEY_MINUS)
	_add_key("button_up", KEY_EQUAL)
	_add_key("subtitles", KEY_V)


func _add_key(action: String, code: Key) -> void :
	if not InputMap.has_action(action):
		InputMap.add_action(action)
	var ev: = InputEventKey.new()
	ev.physical_keycode = code
	InputMap.action_add_event(action, ev)


func _add_mouse(action: String, button: MouseButton) -> void :
	if not InputMap.has_action(action):
		InputMap.add_action(action)
	var ev: = InputEventMouseButton.new()
	ev.button_index = button
	InputMap.action_add_event(action, ev)




func _build_environment() -> void :
	var env: = Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.04, 0.04, 0.045)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.55, 0.56, 0.6)
	env.ambient_light_energy = 0.3
	env.fog_enabled = true
	env.fog_light_color = Color(0.05, 0.05, 0.055)
	env.fog_density = 0.012
	var we: = WorldEnvironment.new()
	we.environment = env
	add_child(we)
	var sun: = DirectionalLight3D.new()
	sun.light_energy = 0.35
	sun.light_color = Color(0.85, 0.86, 0.9)
	sun.rotation_degrees = Vector3(-58, -34, 0)
	sun.shadow_enabled = false
	add_child(sun)


func _concrete(color: Color) -> StandardMaterial3D:
	var m: = StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = 0.92
	return m


func _box(pos: Vector3, size: Vector3, color: Color, solid: bool = true) -> Node3D:
	var root: = Node3D.new()
	root.position = pos
	var mesh: = MeshInstance3D.new()
	var bm: = BoxMesh.new()
	bm.size = size
	mesh.mesh = bm
	mesh.material_override = _concrete(color)
	root.add_child(mesh)
	if solid:
		var body: = StaticBody3D.new()
		var cs: = CollisionShape3D.new()
		var shape: = BoxShape3D.new()
		shape.size = size
		cs.shape = shape
		body.add_child(cs)
		root.add_child(body)
	add_child(root)
	return root



func _piece(id: String, pos: Vector3, size: Vector3, color: Color, cost: int, volume: int) -> void :
	var root: = Node3D.new()
	root.position = pos
	var mesh: = MeshInstance3D.new()
	var bm: = BoxMesh.new()
	bm.size = size
	mesh.mesh = bm
	mesh.material_override = _concrete(color)
	root.add_child(mesh)
	var body: = StaticBody3D.new()
	body.set_meta("piece_id", id)
	var cs: = CollisionShape3D.new()
	var shape: = BoxShape3D.new()
	shape.size = size
	cs.shape = shape
	body.add_child(cs)
	root.add_child(body)
	add_child(root)
	pieces[id] = {"node": root, "mesh": mesh, "body": body, "cost": cost, "volume": volume}


func _build_room() -> void :
	var floor_col: = Color(0.32, 0.31, 0.29)
	var wall_col: = Color(0.42, 0.41, 0.38)
	var ceil_col: = Color(0.24, 0.24, 0.23)


	_box(Vector3(8.75, -0.1, 1.25), Vector3(17.5, 0.2, 2.5), floor_col)
	_box(Vector3(8.75, 3.1, 1.25), Vector3(17.5, 0.2, 2.5), ceil_col)
	_box(Vector3(8.75, 1.5, -0.1), Vector3(17.5, 3.0, 0.2), wall_col)

	_box(Vector3(2.5, 1.5, 2.6), Vector3(5.0, 3.0, 0.2), wall_col)
	_box(Vector3(10.0, 1.5, 2.6), Vector3(5.0, 3.0, 0.2), wall_col)

	for alcove_x in [6.25, 16.25]:
		_box(Vector3(alcove_x, -0.1, 3.75), Vector3(2.5, 0.2, 2.5), floor_col)
		_box(Vector3(alcove_x, 3.1, 3.75), Vector3(2.5, 0.2, 2.5), ceil_col)
		_box(Vector3(alcove_x - 1.35, 1.5, 3.75), Vector3(0.2, 3.0, 2.5), wall_col)
		_box(Vector3(alcove_x + 1.35, 1.5, 3.75), Vector3(0.2, 3.0, 2.5), wall_col)

	_box(Vector3(11.25, -0.1, 6.25), Vector3(12.5, 0.2, 2.5), floor_col)
	_box(Vector3(11.25, 3.1, 6.25), Vector3(12.5, 0.2, 2.5), ceil_col)
	_box(Vector3(4.85, 1.5, 6.25), Vector3(0.2, 3.0, 2.5), wall_col)
	_box(Vector3(17.65, 1.5, 6.25), Vector3(0.2, 3.0, 2.5), wall_col)
	_box(Vector3(11.25, 1.5, 7.6), Vector3(12.5, 3.0, 0.2), wall_col)

	_box(Vector3(13.75, 1.5, 0.12), Vector3(1.9, 2.4, 0.14), Color(0.09, 0.09, 0.1))


	_piece("gate_near", Vector3(6.25, 1.5, 3.75), Vector3(2.4, 3.0, 0.25), Color(0.5, 0.49, 0.45), 12, 4)
	_piece("gate_far", Vector3(16.25, 1.5, 3.75), Vector3(2.4, 3.0, 0.25), Color(0.5, 0.49, 0.45), 12, 4)

	_piece("hatch_a", Vector3(6.25, 0.07, 1.25), Vector3(2.2, 0.14, 2.2), Color(0.26, 0.25, 0.23), 5, 2)
	_piece("hatch_b", Vector3(8.75, 0.07, 1.25), Vector3(2.2, 0.14, 2.2), Color(0.26, 0.25, 0.23), 5, 2)
	_piece("hatch_c", Vector3(11.25, 0.07, 1.25), Vector3(2.2, 0.14, 2.2), Color(0.26, 0.25, 0.23), 5, 2)
	_piece("hatch_d", Vector3(16.25, 0.07, 1.25), Vector3(2.2, 0.14, 2.2), Color(0.26, 0.25, 0.23), 5, 2)

	grid.add_piece("gate_near", [Vector3i(2, 0, 1)], 4, "load")
	grid.add_piece("gate_far", [Vector3i(6, 0, 1)], 4, "load")
	grid.add_piece("hatch_a", [Vector3i(2, 0, 0)], 2, "light")
	grid.add_piece("hatch_b", [Vector3i(3, 0, 0)], 2, "light")
	grid.add_piece("hatch_c", [Vector3i(4, 0, 0)], 2, "light")
	grid.add_piece("hatch_d", [Vector3i(6, 0, 0)], 2, "light")

	grid.seed_absence([
		Vector3i(2, 0, 2), Vector3i(3, 0, 2), Vector3i(4, 0, 2), 
		Vector3i(5, 0, 2), Vector3i(6, 0, 2), 
	])


func _build_room_from_table(def: Dictionary) -> void :
	var floor_col: = Color(0.32, 0.31, 0.29)
	var wall_col: = Color(0.42, 0.41, 0.38)
	var ceil_col: = Color(0.24, 0.24, 0.23)
	var max_x: = 1
	var max_z: = 1
	for p in def.get("pieces", []):
		for c in p.get("cells", []):
			max_x = max(max_x, int(c[0]))
			max_z = max(max_z, int(c[2]))
	for c in def.get("seed_absence", []):
		max_x = max(max_x, int(c[0]))
		max_z = max(max_z, int(c[2]))
	max_x = max(max_x, RoomDef.exit_cell(def).x)
	max_z = max(max_z, RoomDef.entity_home(def).z)
	var w: float = (max_x + 1) * CELL
	var d: float = (max_z + 1) * CELL
	var cx: float = w * 0.5
	var cz: float = d * 0.5
	room_nodes.append(_box(Vector3(cx, -0.1, cz), Vector3(w, 0.2, d), floor_col))
	room_nodes.append(_box(Vector3(cx, 3.1, cz), Vector3(w, 0.2, d), ceil_col))
	room_nodes.append(_box(Vector3(cx, 1.5, -0.1), Vector3(w, 3.0, 0.2), wall_col))
	room_nodes.append(_box(Vector3(cx, 1.5, d + 0.1), Vector3(w, 3.0, 0.2), wall_col))
	room_nodes.append(_box(Vector3(-0.1, 1.5, cz), Vector3(0.2, 3.0, d), wall_col))
	room_nodes.append(_box(Vector3(w + 0.1, 1.5, cz), Vector3(0.2, 3.0, d), wall_col))
	var exit_pos: = _cell_center(RoomDef.exit_cell(def))
	room_nodes.append(_box(Vector3(exit_pos.x, 1.5, exit_pos.z), Vector3(1.9, 2.4, 0.14), Color(0.09, 0.09, 0.1)))
	for p in def.get("pieces", []):
		var cells: Array = p.get("cells", [])
		if cells.is_empty():
			continue
		var center: = _cell_center(Vector3i(int(cells[0][0]), int(cells[0][1]), int(cells[0][2])))
		var kind: = str(p.get("kind", "light"))
		var size: = Vector3(2.2, 0.14, 2.2) if kind == "light" else Vector3(2.4, 3.0, 0.25)
		var y: float = 0.07 if kind == "light" else 1.5
		var pid: = str(p.get("id", ""))
		_piece(pid, Vector3(center.x, y, center.z), size, 
			Color(0.5, 0.49, 0.45) if kind != "light" else Color(0.26, 0.25, 0.23), 
			int(p.get("cost", 5)), int(p.get("volume", 2)))
		if pieces.has(pid):
			room_nodes.append(pieces[pid]["node"])
	for p in def.get("pieces", []):
		var cells: Array = []
		for c in p.get("cells", []):
			cells.append(Vector3i(int(c[0]), int(c[1]), int(c[2])))
		if cells.is_empty():
			continue
		grid.add_piece(str(p.get("id", "")), cells, int(p.get("volume", 1)), str(p.get("kind", "light")))
	for c in def.get("seed_absence", []):
		grid.seed_absence([Vector3i(int(c[0]), int(c[1]), int(c[2]))])
	var start: = _cell_center(RoomDef.start_cell(def))
	player.global_position = Vector3(start.x, 0.9, start.z)
	var home: = _cell_center(RoomDef.entity_home(def))
	entity.global_position = home
	entity_cell = RoomDef.entity_home(def)
	entity_target = Vector3i(9999, 9999, 9999)


func _load_next_room() -> bool:
	if rooms.is_empty():
		return false
	if room_index + 1 >= rooms.size():
		return false
	room_index += 1
	room = rooms[room_index]
	for n in room_nodes:
		if n != null:
			n.queue_free()
	room_nodes.clear()
	for id in pieces.keys():
		var p: Dictionary = pieces[id]
		if p.has("node") and p["node"] != null:
			p["node"].queue_free()
	pieces.clear()
	erase_stack.clear()
	grid = AbsenceGrid.new()
	ledger = Ledger.new()
	tool = ToolState.new()
	last_level = 0
	finished = false
	elapsed = 0.0
	blink_timer = 0.0
	lit_cell = Vector3i(9999, 9999, 9999)
	_build_room_from_table(room)
	_flash("ROOM %s: %s" % [str(room.get("id", "")), str(room.get("name", ""))])
	message_timer = 4.0
	_save_game("")
	return true


func _build_player() -> void :
	player = CharacterBody3D.new()
	player.position = Vector3(1.6, 0.9, 1.25)
	player.rotation.y = - PI * 0.5
	var cs: = CollisionShape3D.new()
	var cap: = CapsuleShape3D.new()
	cap.radius = 0.35
	cap.height = 1.7
	cs.shape = cap
	player.add_child(cs)
	camera = Camera3D.new()
	camera.position = Vector3(0, 0.65, 0)
	camera.fov = 78
	player.add_child(camera)
	lamp = SpotLight3D.new()
	lamp.position = Vector3(0.1, 0.6, 0)
	lamp.spot_range = 14.0
	lamp.spot_angle = 42.0
	lamp.light_energy = 4.0
	lamp.light_color = Color(1.0, 0.97, 0.9)
	lamp.visible = true
	player.add_child(lamp)
	add_child(player)


func _build_entity() -> void :
	entity = Node3D.new()
	entity.position = _cell_center(entity_cell)
	var m: = StandardMaterial3D.new()
	m.albedo_color = Color(0.02, 0.02, 0.02)
	m.emission_enabled = true
	m.emission = Color(0.06, 0.06, 0.07)
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED

	var s: = 0.9
	var t: = 0.06
	var edges: = [
		[Vector3(0, s, s), Vector3(2 * s, t, t)], [Vector3(0, s, - s), Vector3(2 * s, t, t)], 
		[Vector3(0, - s, s), Vector3(2 * s, t, t)], [Vector3(0, - s, - s), Vector3(2 * s, t, t)], 
		[Vector3(s, 0, s), Vector3(t, 2 * s, t)], [Vector3( - s, 0, s), Vector3(t, 2 * s, t)], 
		[Vector3(s, 0, - s), Vector3(t, 2 * s, t)], [Vector3( - s, 0, - s), Vector3(t, 2 * s, t)], 
		[Vector3(s, s, 0), Vector3(t, t, 2 * s)], [Vector3( - s, s, 0), Vector3(t, t, 2 * s)], 
		[Vector3(s, - s, 0), Vector3(t, t, 2 * s)], [Vector3( - s, - s, 0), Vector3(t, t, 2 * s)], 
	]
	for e in edges:
		var mi: = MeshInstance3D.new()
		var bm: = BoxMesh.new()
		bm.size = e[1]
		mi.mesh = bm
		mi.position = e[0]
		mi.material_override = m
		entity.add_child(mi)
	add_child(entity)


func _build_audio() -> void :
	audio["tone"] = _player("res://assets/audio/room_tone.wav", true)
	audio["hiss"] = _player("res://assets/audio/erase_hiss.wav", false)
	audio["thud"] = _player("res://assets/audio/restore_thud.wav", false)
	audio["pressure"] = _player("res://assets/audio/entity_pressure.wav", true)
	if audio["tone"] != null:
		audio["tone"].volume_db = 0.0
		audio["tone"].play()
	if audio["pressure"] != null:
		audio["pressure"].volume_db = -60.0
		audio["pressure"].play()


func _player(path: String, loop: bool) -> AudioStreamPlayer:
	if not ResourceLoader.exists(path):
		push_warning("missing audio: " + path)
		return null
	var stream = load(path)
	if loop and stream is AudioStreamWAV:
		stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
		stream.loop_begin = 0
		stream.loop_end = int(stream.get_length() * stream.mix_rate)
	var p: = AudioStreamPlayer.new()
	p.stream = stream
	p.bus = "Master"
	add_child(p)
	return p


func _update_lit() -> void :
	if not tool.lamp_on:
		if lit_cell.x < 9000:
			lit_cell = Vector3i(9999, 9999, 9999)
			grid.clear_lit()
		return
	var space: = get_world_3d().direct_space_state
	var from: Vector3 = camera.global_position
	var reach: float = Tuning.num("erase_range_m", 6.0)
	var to: Vector3 = from - camera.global_transform.basis.z * reach
	var q: = PhysicsRayQueryParameters3D.create(from, to)
	var hit: Dictionary = space.intersect_ray(q)
	var target: Vector3i = lit_cell
	if hit.is_empty():
		target = _world_to_cell(to)
	else:
		var point: Vector3 = hit.get("position", to)
		target = _world_to_cell(point - (to - from).normalized() * 0.3)
	if target != lit_cell:
		lit_cell = target
		grid.set_lit([target])


func _update_audio() -> void :
	var dist: = entity.global_position.distance_to(player.global_position)
	if audio.get("tone") != null:
		audio["tone"].volume_db = Tuning.num("silent_db", -60.0) if blink_timer > 0.0 else AudioDirector.room_tone_db(elapsed, dist)
	if audio.get("pressure") != null:
		audio["pressure"].volume_db = AudioDirector.pressure_db(dist)


func _build_hud() -> void :
	var layer: = CanvasLayer.new()
	add_child(layer)
	var font: = _load_font()
	var root: = Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	layer.add_child(root)
	hud["tank"] = _label(root, font, 18, Color(0.91, 0.89, 0.84))
	hud["absence"] = _label(root, font, 18, Color(0.91, 0.89, 0.84))
	hud["level"] = _label(root, font, 18, Color(0.71, 0.27, 0.18))
	hud["prompt"] = _label(root, font, 20, Color(0.91, 0.89, 0.84))
	hud["message"] = _label(root, font, 26, Color(0.71, 0.27, 0.18))
	var rx: = get_viewport().get_visible_rect().size.x
	hud["audio"] = _label(root, font, 15, Color(0.78, 0.76, 0.7))
	hud["audio"].position = Vector2(rx - 340, 200)
	hud["audio"].visible = false
	hud["settings"] = _label(root, font, 15, Color(0.78, 0.76, 0.7))
	hud["settings"].position = Vector2(24, 200)
	hud["settings"].visible = false
	hud["hint"] = _label(root, font, 14, Color(0.62, 0.6, 0.55))
	hud["hint"].position = Vector2(24, 24)
	hud["hint"].text = "Click to look (or arrow keys) · WASD move · left click erase · right click restore · L lamp · M audio levels · Tab settings"
	hud["tank"].position = Vector2(rx - 240, 24)
	hud["absence"].position = Vector2(rx - 240, 54)
	hud["level"].position = Vector2(rx - 240, 84)
	hud["prompt"].position = Vector2(rx - 700, 130)
	var vp: = get_viewport().get_visible_rect().size
	hud["message"].position = Vector2(vp.x * 0.5 - 220, vp.y * 0.5 - 60)
	var cross: = ColorRect.new()
	cross.color = Color(0.91, 0.89, 0.84, 0.55)
	cross.size = Vector2(4, 4)
	cross.position = Vector2(vp.x * 0.5 - 2, vp.y * 0.5 - 2)
	root.add_child(cross)


func _load_font() -> Font:
	var f: = FontFile.new()
	var path: = "res://assets/NotoSansArabic-Regular.ttf"
	if ResourceLoader.exists(path):
		var res: = load(path)
		if res is Font:
			return res
	if f.load_dynamic_font(path) == OK:
		return f
	return null


func _label(parent: Control, font: Font, size: int, color: Color) -> Label:
	var l: = Label.new()
	# The bundled Noto Sans Arabic has no Latin glyphs, so the HUD uses the
	# engine's built-in font, which covers the English text used here.
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.8))
	l.add_theme_constant_override("shadow_offset_x", 1)
	l.add_theme_constant_override("shadow_offset_y", 1)
	parent.add_child(l)
	return l




func _unhandled_input(event: InputEvent) -> void :
	# Browsers refuse pointer lock without a user gesture, so the mouse is
	# captured on the first click instead of only at startup.
	if event is InputEventMouseButton and event.pressed and Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
		Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)
		return
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		var sens: float = Tuning.num("mouse_sensitivity", 0.0035) * sens_mult
		player.rotate_y( - event.relative.x * sens)
		camera.rotate_x( - event.relative.y * sens)
		camera.rotation.x = clamp(camera.rotation.x, -1.4, 1.4)
	if event.is_action_pressed("release_mouse"):
		Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
	if event.is_action_pressed("lamp"):
		tool.set_lamp( not tool.lamp_on)
		lamp.visible = tool.lamp_on
	if event.is_action_pressed("settings"):
		settings_panel = not settings_panel
		if hud.has("settings"):
			hud["settings"].visible = settings_panel
	if event.is_action_pressed("save_game"):
		_save_game("Session saved")
	if event.is_action_pressed("load_game"):
		_load_game()
	if event.is_action_pressed("new_run"):
		_start_new_run()
	if event.is_action_pressed("vol_down") or event.is_action_pressed("vol_up"):
		master_db = clamp(master_db + (3.0 if event.is_action_pressed("vol_up") else -3.0), -40.0, 6.0)
		_apply_volume()
		_save_settings()
		_flash("Volume: %d dB" % int(master_db))
		message_timer = 2.0
	if event.is_action_pressed("subtitles"):
		subtitles_on = not subtitles_on
		if subtitles != null:
			subtitles.enabled = subtitles_on
			subtitles.set_cue("")
		_save_settings()
		_flash("Captions: %s" % ("on" if subtitles_on else "off"))
		message_timer = 2.0
	if event.is_action_pressed("button_down") or event.is_action_pressed("button_up"):
		button_scale = clamp(button_scale + (0.1 if event.is_action_pressed("button_up") else -0.1), 0.7, 1.6)
		if touch != null:
			touch.button_scale = button_scale
		_save_settings()
		_flash("Touch buttons: %d%%" % int(round(button_scale * 100.0)))
		message_timer = 2.0
	if event.is_action_pressed("sens_down") or event.is_action_pressed("sens_up"):
		sens_mult = clamp(sens_mult + (0.1 if event.is_action_pressed("sens_up") else -0.1), 0.3, 3.0)
		_save_settings()
		_flash("Sensitivity: %d%%" % int(round(sens_mult * 100.0)))
		message_timer = 2.0
	if event.is_action_pressed("audio_levels"):
		audio_panel = not audio_panel
		if hud.has("audio"):
			hud["audio"].visible = audio_panel


func _process(delta: float) -> void :
	# Arrow keys turn the view, so the game stays playable when a browser
	# refuses pointer lock (and for players who prefer the keyboard).
	var turn: = 0.0
	if Input.is_physical_key_pressed(KEY_LEFT):
		turn += 1.0
	if Input.is_physical_key_pressed(KEY_RIGHT):
		turn -= 1.0
	if turn != 0.0:
		player.rotate_y(turn * 1.8 * delta)
	var pitch: = 0.0
	if Input.is_physical_key_pressed(KEY_UP):
		pitch += 1.0
	if Input.is_physical_key_pressed(KEY_DOWN):
		pitch -= 1.0
	if pitch != 0.0:
		camera.rotation.x = clamp(camera.rotation.x + pitch * 1.2 * delta, -1.4, 1.4)
	if _bridge_check:
		_demo_frames += 1
		if blink_timer > 0.0:
			_blinks += 1
		if _demo_frames == 240:
			print("BRIDGECHECK blinks=%d entity_cell=%s visible=%s" % [_blinks, str(entity_cell), str(entity.visible)])
			get_tree().quit(0 if _blinks > 0 else 1)
	if _erase_save:
		_demo_frames += 1
		if _demo_frames == 5:
			SaveState.clear_run()
			_demo_erase()
			_save_game("")
			print("SAVECHECK wrote erased=%s total=%d tank=%d" % [str(grid.is_erased("hatch_a")), ledger.total, int(round(tool.tank))])
			get_tree().quit(0)
	if _demo:
		_demo_frames += 1
		if _demo_frames == 30:
			_demo_erase()
		if _demo_frames == 40:
			audio_panel = true
			if hud.has("audio"):
				hud["audio"].visible = true
		if _demo_frames == 44:
			settings_panel = true
			audio_panel = false
			if hud.has("settings"):
				hud["settings"].visible = true
			if hud.has("audio"):
				hud["audio"].visible = false
		if _demo_frames == 70:
			_demo_check()
	if _shot_frames > 0:
		_shot_frames -= 1
		if _shot_frames == 0:
			var img: = get_viewport().get_texture().get_image()
			img.save_png("user://shot.png")
			print("SHOT saved user://shot.png %dx%d" % [img.get_width(), img.get_height()])
			get_tree().quit(0)


func _demo_erase() -> void :
	var cost: int = pieces["hatch_a"]["cost"]
	var started: bool = tool.begin_erase(grid, "hatch_a", cost)
	tool.tick(2.0)
	var applied: bool = tool.complete_erase(grid)
	if applied:
		_apply_erase("hatch_a")
	print("DEMO erase started=%s applied=%s" % [str(started), str(applied)])


func _demo_check() -> void :
	var visible: bool = pieces["hatch_a"]["node"].visible
	var erased: bool = grid.is_erased("hatch_a")
	var total: int = ledger.total
	var ok: = ( not visible) and erased and total == 2
	var img: = get_viewport().get_texture().get_image()
	img.save_png("user://shot_after_erase.png")
	print("DEMO visible=%s erased=%s ledger=%d -> %s" % [str(visible), str(erased), total, "PASS" if ok else "FAIL"])
	get_tree().quit(0 if ok else 1)


func _physics_process(delta: float) -> void :
	elapsed += delta
	_move_player(delta)
	_update_focus()
	_update_tool(delta)
	_update_entity(delta)
	_update_lit()
	_update_subtitles()
	_apply_touch_look()
	_update_audio()
	_update_hud(delta)
	_check_ending()


func _move_player(delta: float) -> void :
	var speed: = Tuning.num("player_speed", 3.2)
	if Input.is_action_pressed("slow"):
		speed = Tuning.num("player_slow_speed", 1.4)
	var dir: = Vector3.ZERO
	if touch != null and touch.move_vec.length() > 0.01:
		var tv: Vector2 = touch.move_vec
		dir += player.transform.basis.z * tv.y
		dir += player.transform.basis.x * tv.x
	if Input.is_action_pressed("move_forward"):
		dir -= player.transform.basis.z
	if Input.is_action_pressed("move_back"):
		dir += player.transform.basis.z
	if Input.is_action_pressed("move_left"):
		dir -= player.transform.basis.x
	if Input.is_action_pressed("move_right"):
		dir += player.transform.basis.x
	dir.y = 0
	if dir.length() > 0.01:
		dir = dir.normalized()
	player.velocity.x = dir.x * speed
	player.velocity.z = dir.z * speed
	player.velocity.y -= Tuning.num("gravity", 18.0) * delta
	player.move_and_slide()
	if player.position.y < -3.0:
		player.position = Vector3(1.2, 0.9, 1.25)


func _apply_touch_look() -> void :
	if touch == null:
		return
	var delta: Vector2 = touch.look_delta
	if delta.length() <= 0.0:
		return
	touch.look_delta = Vector2.ZERO
	var sens: float = Tuning.num("mouse_sensitivity", 0.0035) * sens_mult
	var turn: Vector2 = TouchScheme.look_from_drag(delta, sens)
	player.rotate_y(turn.x)
	camera.rotate_x(turn.y)
	camera.rotation.x = clamp(camera.rotation.x, -1.4, 1.4)


func _build_subtitles() -> void :
	subtitles = Subtitles.new()
	add_child(subtitles)
	subtitles.enabled = subtitles_on


func _update_subtitles() -> void :
	if subtitles == null:
		return
	if not subtitles_on:
		if subtitles.current_cue() != "":
			subtitles.set_cue("")
		return
	var to_entity: Vector3 = entity.global_position - player.global_position
	var dist: float = to_entity.length()
	var forward: Vector3 = - player.global_transform.basis.z
	var angle: float = atan2(to_entity.x * forward.z - to_entity.z * forward.x, to_entity.x * forward.x + to_entity.z * forward.z)
	var maintenance: bool = AudioDirector.in_maintenance(elapsed)
	var cue: String = Subtitles.cue_for(dist, Subtitles.direction_word(angle), blink_timer > 0.0, maintenance)
	subtitles.set_cue(cue)


func _build_touch() -> void :
	touch = TouchControls.new()
	add_child(touch)
	touch.button_scale = button_scale


func _update_focus() -> void :
	focus_id = ""
	var space: = get_world_3d().direct_space_state
	var from: = camera.global_position
	var to: = from - camera.global_transform.basis.z * Tuning.num("erase_range_m", 6.0)
	var q: = PhysicsRayQueryParameters3D.create(from, to)
	var hit: = space.intersect_ray(q)
	if hit.is_empty():
		return
	var body = hit.get("collider")
	if body == null or not body.has_meta("piece_id"):
		return
	var id: String = body.get_meta("piece_id")
	if grid.is_erased(id):
		return
	focus_id = id


func _update_tool(delta: float) -> void :
	tool.tick_lamp(delta)
	if tool.lamp_on and tool.tank <= 0.0:
		lamp.visible = true

	var erasing: bool = Input.is_action_pressed("erase") or (touch != null and touch.erase_held)
	if erasing and focus_id != "" and tool.holding_id == "":
		var cost: int = pieces[focus_id]["cost"]
		if not tool.begin_erase(grid, focus_id, cost):
			_flash("Not enough ink")

	if tool.holding_id != "":
		var state: String = tool.tick(delta)
		if state == "done":
			var id: String = tool.holding_id
			if tool.complete_erase(grid):
				_apply_erase(id)
		elif state == "":
			pass

	if not erasing and tool.holding_id != "":
		tool.cancel()

	if Input.is_action_just_pressed("restore_mouse") or Input.is_action_just_pressed("restore") or (touch != null and touch.consume_restore()):
		_restore_last()


func _apply_erase(id: String) -> void :
	var p: Dictionary = pieces[id]
	ledger.add(int(p["volume"]))
	if ledger.level > last_level:
		last_level = ledger.level
		match last_level:
			1: _flash("Level 1: it crosses one gap")
			2: _flash("Level 2: it crosses two gaps side by side")
			3: _flash("Level 3: the facility has begun erasing itself")
		message_timer = 3.0
	p["node"].visible = false
	var body: StaticBody3D = p["body"]
	body.process_mode = Node.PROCESS_MODE_DISABLED
	body.collision_layer = 0
	body.collision_mask = 0
	erase_stack.append(id)
	if audio.get("hiss") != null:
		audio["hiss"].play()
	_flash("Erased: %s  |  Absence %d" % [_piece_name(id), ledger.total])
	_save_game("")
	message_timer = 2.0


func _restore_last() -> void :
	if erase_stack.is_empty():
		_flash("Nothing to restore")
		return
	var id: String = erase_stack[-1]
	var cost: int = pieces[id]["cost"]
	if not tool.restore(grid, id, cost):
		_flash("Restore needs %d ink" % int(ceil(cost * Tuning.num("restore_mult", 1.5))))
		return
	erase_stack.pop_back()
	if audio.get("thud") != null:
		audio["thud"].play()
	var p: Dictionary = pieces[id]
	p["node"].visible = true
	var body: StaticBody3D = p["body"]
	body.process_mode = Node.PROCESS_MODE_INHERIT
	body.collision_layer = 1
	body.collision_mask = 1
	ledger.remove(int(p["volume"]))
	_flash("Restored: %s" % _piece_name(id))


func _piece_name(id: String) -> String:
	match id:
		"gate_near": return "West gate"
		"gate_far": return "East gate"
		"hatch_a": return "Floor hatch 1"
		"hatch_b": return "Floor hatch 2"
		"hatch_c": return "Floor hatch 3"
		"hatch_d": return "Floor hatch 4"
	return id


func _check_ending() -> void :
	if finished:
		return
	if player.global_position.distance_to(Vector3(13.75, 1.0, 0.7)) < 1.7:
		if not ExitRule.opens(ledger.level):
			_flash("The door opens only at level %d: its price is everything you erased" % ExitRule.levels_needed())
			message_timer = 3.0
			return
		_finish()


func _finish() -> void :
	if _load_next_room():
		return
	_save_game("")
	finished = true
	tool.tank = 0.0
	lamp.visible = false
	message_timer = 9999.0
	message = "The door consumed what was left. Total absence you made: %d" % ledger.total
	hud["prompt"].text = "Room over. Esc to exit, then F5 to replay"


func _update_entity(delta: float) -> void :
	if finished:
		return
	entity_step -= delta
	var bridge: = 1 if ledger.can_bridge() else 0
	var player_cell: = _world_to_cell(player.global_position)
	if entity_step <= 0.0:
		entity_step = 0.35
		entity_target = EntityPath.nearest_cell_touching(grid, entity_cell, player_cell, bridge)
	var goal: = _cell_center(entity_target if entity_target.x < 9000 else entity_cell)
	if blink_timer > 0.0:
		blink_timer -= delta
		entity.visible = false
		if blink_timer <= 0.0:
			entity_cell = entity_target if entity_target.x < 9000 else entity_cell
			entity.global_position = goal
			entity.visible = true
		return
	var hop: int = absi(entity_target.x - entity_cell.x) + absi(entity_target.z - entity_cell.z)
	if bridge >= 1 and hop >= 2 and entity_target.x < 9000:


		blink_timer = Tuning.num("bridge_blink_s", 0.18)
		entity.visible = false
		return
	entity.global_position = entity.global_position.move_toward(goal, EntityPace.speed(ledger.total) * delta)
	if entity.global_position.distance_to(goal) < 0.05:
		entity_cell = entity_target if entity_target.x < 9000 else entity_cell
	if _world_to_cell(entity.global_position) == player_cell and entity.global_position.distance_to(player.global_position) < 1.2:
		_caught()


func _caught() -> void :
	_flash("Erased. You are back at the start, and the absence remains.")
	message_timer = 3.0
	player.position = Vector3(1.2, 0.9, 1.25)
	entity.global_position = _cell_center(Vector3i(3, 0, 2))
	entity_cell = Vector3i(3, 0, 2)


func _world_to_cell(p: Vector3) -> Vector3i:
	return Vector3i(floor(p.x / CELL), 0, floor(p.z / CELL))


func _cell_center(c: Vector3i) -> Vector3:
	return Vector3(c.x * CELL + CELL * 0.5, 1.5, c.z * CELL + CELL * 0.5)


func _save_game(note: String) -> void :
	if _demo or _shot_frames >= 0:
		return
	var pos: Vector3 = player.global_position if player != null else Vector3.ZERO
	var data: = {
		"v": 1, 
		"erased": erase_stack.duplicate(), 
		"tank": tool.tank, 
		"lamp": tool.lamp_on, 
		"pos": [pos.x, pos.y, pos.z], 
		"elapsed": elapsed, 
		"room": room_index, 
	}
	if SaveState.save(data):
		saved_note = "%d pieces, tank %d" % [erase_stack.size(), int(round(tool.tank))]
		if note != "":
			_flash(note)
			message_timer = 2.0


func _load_game() -> void :
	var data: Dictionary = SaveState.load_run()
	if data.is_empty():
		_flash("No save yet")
		message_timer = 2.0
		return
	var saved_room: int = int(data.get("room", 0))
	if saved_room > 0 and saved_room < rooms.size() and saved_room != room_index:
		room_index = saved_room
		room = rooms[room_index]
		for id in pieces.keys():
			var old_piece: Dictionary = pieces[id]
			if old_piece.has("node") and old_piece["node"] != null:
				old_piece["node"].queue_free()
		pieces.clear()
		erase_stack.clear()
		grid = AbsenceGrid.new()
		ledger = Ledger.new()
		tool = ToolState.new()
		last_level = 0
		finished = false
		lit_cell = Vector3i(9999, 9999, 9999)
		_build_room_from_table(room)
	for id in data.get("erased", []):
		var key: = str(id)
		if pieces.has(key) and not grid.is_erased(key):
			_apply_saved_erase(key)
	tool.tank = float(data.get("tank", tool.tank))
	tool.set_lamp(bool(data.get("lamp", false)))
	lamp.visible = tool.lamp_on
	var pos: Array = data.get("pos", [])
	if pos.size() == 3:
		player.global_position = Vector3(float(pos[0]), float(pos[1]), float(pos[2]))
	elapsed = float(data.get("elapsed", 0.0))
	last_level = ledger.level
	saved_note = "%d pieces, tank %d" % [erase_stack.size(), int(round(tool.tank))]
	_flash("Session resumed: %d pieces" % erase_stack.size())
	message_timer = 2.5


func _apply_saved_erase(id: String) -> void :
	var p: Dictionary = pieces[id]
	grid.erase(id)
	ledger.add(int(p["volume"]))
	p["node"].visible = false
	var body: StaticBody3D = p["body"]
	body.process_mode = Node.PROCESS_MODE_DISABLED
	body.collision_layer = 0
	body.collision_mask = 0
	erase_stack.append(id)


func _start_new_run() -> void :
	SaveState.clear_run()
	_flash("Fresh start: restart the game")
	message_timer = 3.0


func _apply_volume() -> void :
	AudioServer.set_bus_volume_db(0, master_db)


func _save_settings() -> void :
	SaveState.save_settings({"master_db": master_db, "sens_mult": sens_mult, "button_scale": button_scale, "subtitles_on": subtitles_on})


func _load_settings() -> void :
	var s: Dictionary = SaveState.load_settings()
	master_db = clamp(float(s.get("master_db", 0.0)), -40.0, 6.0)
	sens_mult = clamp(float(s.get("sens_mult", 1.0)), 0.3, 3.0)
	button_scale = clamp(float(s.get("button_scale", 1.0)), 0.7, 1.6)
	subtitles_on = bool(s.get("subtitles_on", true))


func _notification(what: int) -> void :
	if what == NOTIFICATION_WM_CLOSE_REQUEST and not _demo:
		_save_game("")


func _flash(text: String) -> void :
	message = text
	message_timer = 2.0


func _update_hud(delta: float) -> void :
	hud["tank"].text = "TANK: %d" % int(round(tool.tank))
	hud["absence"].text = "ABSENCE: %d" % ledger.total
	hud["level"].text = "LEVEL: %d" % ledger.level
	if focus_id != "":
		hud["prompt"].text = "Hold to erase: %s (%d)" % [_piece_name(focus_id), pieces[focus_id]["cost"]]
	elif not erase_stack.is_empty():
		hud["prompt"].text = "Right click to restore: %s" % _piece_name(erase_stack[-1])
	else:
		hud["prompt"].text = "WASD to move · F for lamp · right click to restore"
	message_timer -= delta
	hud["message"].text = message if message_timer > 0.0 else ""
	if settings_panel and hud.has("settings"):
		hud["settings"].text = "Tab: settings\n%d dB  master volume   [ and ]\n%d%%  look sensitivity   , and .\n%d%%  touch button size   - and =\nCaptions: %s   V\nAutosave: every level, and on exit\nLast save: %s\nF10  fresh start" % [int(master_db), int(round(sens_mult * 100.0)), int(round(button_scale * 100.0)), ("on" if subtitles_on else "off"), saved_note if saved_note != "" else "none"]
	if audio_panel and hud.has("audio"):
		var dist: = entity.global_position.distance_to(player.global_position)
		var tone: float = audio["tone"].volume_db if audio.get("tone") != null else 0.0
		var press: float = audio["pressure"].volume_db if audio.get("pressure") != null else -60.0
		hud["audio"].text = "M: audio levels\n%d dB  room tone\n%d dB  entity pressure (%d m away)\nErase hiss: the moment of erasure\nRestore thud: the moment of restoration" % [int(tone), int(press), int(dist)]
