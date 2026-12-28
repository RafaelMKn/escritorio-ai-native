class_name OfficeWorld
extends Node3D

const FLOOR_WIDTH: float = 24.0
const FLOOR_DEPTH: float = 18.0
const FLOOR_THICKNESS: float = 0.08

const TERRACE_WIDTH: float = 29.0
const TERRACE_DEPTH: float = 23.0
const TERRACE_THICKNESS: float = 0.25

const BACK_WALL_HEIGHT: float = 3.10
const BACK_WALL_THICKNESS: float = 0.24
const BASEBOARD_HEIGHT: float = 0.30
const FRONT_CURB_HEIGHT: float = 0.12
const FRONT_CURB_THICKNESS: float = 0.16

const HALF_WALL_HEIGHT: float = 1.55
const HALF_WALL_THICKNESS: float = 0.14

const GLASS_WALL_HEIGHT: float = 2.05
const GLASS_WALL_THICKNESS: float = 0.10

const RAILING_HEIGHT: float = 1.04

const ESPRESSO_STEAM_POS: Vector3 = Vector3(1.98, 1.46, -2.35)
const DEFAULT_CAFE_BOUNDS: Rect2 = Rect2(-3.8, -8.8, 7.0, 11.4)

var _rooms: Array[Dictionary] = []
var _agents: Array[Dictionary] = []
var _desk_states: Dictionary = {}
var _highlighted_room: String = ""
var _cafe_bounds: Rect2 = DEFAULT_CAFE_BOUNDS

var _world_root: Node3D = null
var _room_highlights: Dictionary = {}
var _room_highlight_border_mats: Dictionary = {}
var _room_highlight_fill_mats: Dictionary = {}
var _desk_screen_meshes: Dictionary = {}
var _desk_glow_meshes: Dictionary = {}
var _anim_time: float = 0.0

var _steam_particles: CPUParticles3D = null

var _materials_ready: bool = false
var _mat_terrace_stone: StandardMaterial3D = null
var _mat_terrace_trim: StandardMaterial3D = null
var _mat_wood_floor: StandardMaterial3D = null
var _mat_wall_white: StandardMaterial3D = null
var _mat_wall_cap: StandardMaterial3D = null
var _mat_baseboard: StandardMaterial3D = null
var _mat_window_frame: StandardMaterial3D = null
var _mat_window_glass: StandardMaterial3D = null
var _mat_window_sill: StandardMaterial3D = null
var _mat_curb_white: StandardMaterial3D = null
var _mat_teal_acoustic: StandardMaterial3D = null
var _mat_aluminum: StandardMaterial3D = null
var _mat_frosted_glass: StandardMaterial3D = null
var _mat_glass_frame: StandardMaterial3D = null
var _mat_balcony_glass: StandardMaterial3D = null
var _mat_dark_steel: StandardMaterial3D = null
var _mat_bench_wood: StandardMaterial3D = null
var _mat_desk_charcoal: StandardMaterial3D = null
var _mat_desk_exec: StandardMaterial3D = null
var _mat_desk_mat: StandardMaterial3D = null
var _mat_silver_metal: StandardMaterial3D = null
var _mat_monitor_back: StandardMaterial3D = null
var _mat_monitor_bezel: StandardMaterial3D = null
var _mat_screen_active: StandardMaterial3D = null
var _mat_screen_waiting: StandardMaterial3D = null
var _mat_screen_error: StandardMaterial3D = null
var _mat_screen_standby: StandardMaterial3D = null
var _mat_desk_glow_active: StandardMaterial3D = null
var _mat_desk_glow_waiting: StandardMaterial3D = null
var _mat_desk_glow_error: StandardMaterial3D = null
var _mat_desk_glow_standby: StandardMaterial3D = null
var _mat_chair_black: StandardMaterial3D = null
var _mat_chair_mesh: StandardMaterial3D = null
var _mat_leather_black: StandardMaterial3D = null
var _mat_leather_sheen: StandardMaterial3D = null
var _mat_white_gloss: StandardMaterial3D = null
var _mat_chrome: StandardMaterial3D = null
var _mat_dark_plastic: StandardMaterial3D = null
var _mat_lime_green: StandardMaterial3D = null
var _mat_vending_front: StandardMaterial3D = null
var _mat_water_jug: StandardMaterial3D = null
var _mat_coffee_dark: StandardMaterial3D = null
var _mat_carafe_glass: StandardMaterial3D = null
var _mat_planter_wood: StandardMaterial3D = null
var _mat_soil: StandardMaterial3D = null
var _mat_pot_dark: StandardMaterial3D = null
var _mat_pot_rim: StandardMaterial3D = null
var _mat_stem_wood: StandardMaterial3D = null
var _mat_leaf_a: StandardMaterial3D = null
var _mat_leaf_b: StandardMaterial3D = null
var _mat_leaf_c: StandardMaterial3D = null
var _mat_scandi_rug: StandardMaterial3D = null
var _mat_tv_screen: StandardMaterial3D = null
var _mat_pizza_box: StandardMaterial3D = null
var _mat_pizza_stamp: StandardMaterial3D = null
var _mat_lamp_red: StandardMaterial3D = null
var _mat_lamp_bulb: StandardMaterial3D = null
var _mat_brass: StandardMaterial3D = null
var _mat_red_accent: StandardMaterial3D = null
var _mat_blue_accent: StandardMaterial3D = null
var _mat_steam_particle: StandardMaterial3D = null


func _ready() -> void:
	_ensure_materials()


func _process(delta: float) -> void:
	_anim_time += delta
	_update_highlight_pulse()


func setup(rooms_list: Array[Dictionary], agents_list: Array[Dictionary]) -> void:
	_ensure_materials()

	_rooms.clear()
	_cafe_bounds = DEFAULT_CAFE_BOUNDS
	for room: Dictionary in rooms_list:
		var copied_room: Dictionary = room.duplicate(true)
		_rooms.append(copied_room)
		var rid: String = str(copied_room["id"])
		if rid == "cafe" and copied_room.has("bounds"):
			_cafe_bounds = copied_room["bounds"] as Rect2

	_agents.clear()
	_desk_states.clear()
	for agent: Dictionary in agents_list:
		var copied_agent: Dictionary = agent.duplicate(true)
		_agents.append(copied_agent)
		var aid: String = str(copied_agent.get("id", ""))
		if aid != "":
			var raw_status: String = str(copied_agent.get("status", "")).strip_edges().to_lower()
			if raw_status.is_empty():
				raw_status = "working" if bool(copied_agent.get("working_now", false)) else "idle"
			_desk_states[aid] = raw_status

	_rebuild_world()
	_apply_desk_states()
	_apply_room_highlight()


func set_highlighted_room(room_id: String) -> void:
	_highlighted_room = room_id
	_apply_room_highlight()


func set_desk_states(state_map: Dictionary) -> void:
	_desk_states.clear()
	for key: Variant in state_map.keys():
		_desk_states[str(key)] = str(state_map[key]).strip_edges().to_lower()
	_apply_desk_states()


func set_active_desks(active_map: Dictionary) -> void:
	var mapped: Dictionary = {}
	for key: Variant in active_map.keys():
		mapped[str(key)] = "working" if bool(active_map[key]) else "idle"
	set_desk_states(mapped)


func get_cafe_bounds() -> Rect2:
	return _cafe_bounds


func _rebuild_world() -> void:
	if _world_root != null:
		if _world_root.get_parent() == self:
			remove_child(_world_root)
		_world_root.queue_free()
		_world_root = null

	_room_highlights.clear()
	_room_highlight_border_mats.clear()
	_room_highlight_fill_mats.clear()
	_desk_screen_meshes.clear()
	_desk_glow_meshes.clear()
	_steam_particles = null

	_world_root = Node3D.new()
	_world_root.name = "OfficeWorldRoot"
	add_child(_world_root)

	_build_outer_balcony_terrace(_world_root)
	_build_hardwood_floor(_world_root)
	_build_perimeter_walls(_world_root)
	_build_interior_dividers(_world_root)
	_build_chill_tv_corner(_world_root)
	_build_central_coffee_lounge(_world_root)
	_build_workstations(_world_root)
	_build_potted_plants(_world_root)
	_build_room_highlights(_world_root)
	_build_espresso_steam(_world_root)


# ==============================================================================
# 1. OUTER BALCONY TERRACE
# ==============================================================================
func _build_outer_balcony_terrace(parent: Node3D) -> void:
	var terrace_node: Node3D = Node3D.new()
	terrace_node.name = "OuterBalconyTerrace"
	parent.add_child(terrace_node)

	# Main architectural stone slab: 29.0 x 0.25 x 23.0 centered at y = -0.13
	_add_box(
		terrace_node,
		Vector3(TERRACE_WIDTH, TERRACE_THICKNESS, TERRACE_DEPTH),
		Vector3(0.0, -0.13, 0.0),
		_mat_terrace_stone,
		0.0,
		false
	)

	# Subtle dark architectural fascia band under front exposed slab edges
	_add_box(
		terrace_node,
		Vector3(TERRACE_WIDTH + 0.08, 0.10, 0.08),
		Vector3(0.0, -0.23, TERRACE_DEPTH * 0.5 + 0.02),
		_mat_terrace_trim,
		0.0,
		false
	)
	_add_box(
		terrace_node,
		Vector3(0.08, 0.10, TERRACE_DEPTH + 0.08),
		Vector3(TERRACE_WIDTH * 0.5 + 0.02, -0.23, 0.0),
		_mat_terrace_trim,
		0.0,
		false
	)

	# Modern glass + dark metal handrailings along front +X (x=14.3) and +Z (z=11.3)
	_add_balcony_railing(terrace_node, Vector2(14.3, -11.3), Vector2(14.3, 11.3))
	_add_balcony_railing(terrace_node, Vector2(-14.3, 11.3), Vector2(14.3, 11.3))

	# Clean corner stanchions at exposed terrace corners
	var corner_pts: Array[Vector2] = [
		Vector2(14.3, -11.3),
		Vector2(14.3, 11.3),
		Vector2(-14.3, 11.3),
	]
	for cp: Vector2 in corner_pts:
		_add_box(
			terrace_node,
			Vector3(0.09, RAILING_HEIGHT + 0.03, 0.09),
			Vector3(cp.x, (RAILING_HEIGHT + 0.03) * 0.5, cp.y),
			_mat_dark_steel,
			0.0,
			true
		)

	# Wooden outdoor benches with dark steel legs
	# Bottom-left terrace (facing inward -Z)
	_add_outdoor_bench(terrace_node, Vector3(-9.0, 0.0, 10.2), PI)
	_add_outdoor_bench(terrace_node, Vector3(-2.5, 0.0, 10.2), PI)
	# Bottom-right terrace (facing inward -X)
	_add_outdoor_bench(terrace_node, Vector3(13.2, 0.0, 4.5), -PI * 0.5)
	_add_outdoor_bench(terrace_node, Vector3(13.2, 0.0, -2.5), -PI * 0.5)


func _add_balcony_railing(parent: Node3D, start_pt: Vector2, end_pt: Vector2) -> void:
	var diff: Vector2 = end_pt - start_pt
	var length: float = diff.length()
	if length < 0.1:
		return
	var mid: Vector2 = (start_pt + end_pt) * 0.5
	var angle: float = atan2(-diff.y, diff.x)

	var rail_root: Node3D = Node3D.new()
	rail_root.position = Vector3(mid.x, 0.0, mid.y)
	rail_root.rotation.y = angle
	parent.add_child(rail_root)

	# Top dark steel handrail & slim lower channel
	_add_box(rail_root, Vector3(length, 0.055, 0.075), Vector3(0.0, RAILING_HEIGHT, 0.0), _mat_dark_steel, 0.0, true)
	_add_box(rail_root, Vector3(length, 0.04, 0.05), Vector3(0.0, 0.10, 0.0), _mat_dark_steel, 0.0, false)

	# Translucent tempered glass panel
	_add_box(
		rail_root,
		Vector3(length - 0.12, RAILING_HEIGHT - 0.16, 0.025),
		Vector3(0.0, 0.12 + (RAILING_HEIGHT - 0.16) * 0.5, 0.0),
		_mat_balcony_glass,
		0.0,
		false
	)

	# Vertical dark metal posts spaced cleanly every ~2.6m
	var panel_count: int = maxi(2, int(round(length / 2.6)))
	for i: int in range(panel_count + 1):
		var t: float = float(i) / float(panel_count)
		var lx: float = -length * 0.5 + t * length
		_add_box(
			rail_root,
			Vector3(0.055, RAILING_HEIGHT, 0.055),
			Vector3(lx, RAILING_HEIGHT * 0.5, 0.0),
			_mat_dark_steel,
			0.0,
			true
		)


func _add_outdoor_bench(parent: Node3D, pos: Vector3, rot_y: float) -> void:
	var bench: Node3D = Node3D.new()
	bench.position = pos
	bench.rotation.y = rot_y
	parent.add_child(bench)

	var bench_len: float = 2.05
	var seat_y: float = 0.44

	# Three parallel warm teak wood seat slats
	for s: int in range(3):
		var z_off: float = -0.15 + float(s) * 0.15
		_add_box(bench, Vector3(bench_len, 0.045, 0.12), Vector3(0.0, seat_y, z_off), _mat_bench_wood, 0.0, true)

	# Two backrest slats on -Z side
	for b: int in range(2):
		var y_off: float = 0.64 + float(b) * 0.145
		var slat: MeshInstance3D = _add_box(
			bench,
			Vector3(bench_len, 0.11, 0.04),
			Vector3(0.0, y_off, -0.26 - float(b) * 0.02),
			_mat_bench_wood,
			0.0,
			true
		)
		slat.rotation.x = -0.14

	# Two dark steel architectural leg frames + backrest supports
	var leg_xs: Array[float] = [-0.76, 0.76]
	for lx: float in leg_xs:
		_add_box(bench, Vector3(0.055, seat_y, 0.055), Vector3(lx, seat_y * 0.5, -0.20), _mat_dark_steel, 0.0, true)
		_add_box(bench, Vector3(0.055, seat_y, 0.055), Vector3(lx, seat_y * 0.5, 0.20), _mat_dark_steel, 0.0, true)
		_add_box(bench, Vector3(0.05, 0.045, 0.46), Vector3(lx, seat_y - 0.04, 0.0), _mat_dark_steel, 0.0, false)
		_add_box(bench, Vector3(0.05, 0.035, 0.44), Vector3(lx, 0.12, 0.0), _mat_dark_steel, 0.0, false)
		var back_strut: MeshInstance3D = _add_box(
			bench,
			Vector3(0.045, 0.44, 0.045),
			Vector3(lx, 0.63, -0.24),
			_mat_dark_steel,
			0.0,
			true
		)
		back_strut.rotation.x = -0.14


# ==============================================================================
# 2. CONTINUOUS WARM HONEY-OAK HARDWOOD PLANK FLOOR
# ==============================================================================
func _build_hardwood_floor(parent: Node3D) -> void:
	var floor_mesh: MeshInstance3D = _add_box(
		parent,
		Vector3(FLOOR_WIDTH, FLOOR_THICKNESS, FLOOR_DEPTH),
		Vector3(0.0, -0.04, 0.0),
		_mat_wood_floor,
		0.0,
		false
	)
	floor_mesh.name = "HardwoodPlankFloor"


# ==============================================================================
# 3. TALL BRIGHT BACK PERIMETER WALLS & FRONT CUTAWAY CURB
# ==============================================================================
func _build_perimeter_walls(parent: Node3D) -> void:
	var walls_node: Node3D = Node3D.new()
	walls_node.name = "PerimeterWalls"
	parent.add_child(walls_node)

	var half_w: float = FLOOR_WIDTH * 0.5
	var half_d: float = FLOOR_DEPTH * 0.5
	var wall_t: float = BACK_WALL_THICKNESS
	var wall_h: float = BACK_WALL_HEIGHT

	# Back-left wall along X = -12.0 (Z: -9..+9)
	_add_box(
		walls_node,
		Vector3(wall_t, wall_h, FLOOR_DEPTH + wall_t),
		Vector3(-half_w, wall_h * 0.5, 0.0),
		_mat_wall_white,
		0.0,
		true
	)
	# Back-right wall along Z = -9.0 (X: -12..+12)
	_add_box(
		walls_node,
		Vector3(FLOOR_WIDTH + wall_t, wall_h, wall_t),
		Vector3(0.0, wall_h * 0.5, -half_d),
		_mat_wall_white,
		0.0,
		true
	)

	# Clean architectural top coping cap on both tall back walls
	_add_box(
		walls_node,
		Vector3(wall_t + 0.05, 0.07, FLOOR_DEPTH + wall_t + 0.05),
		Vector3(-half_w, wall_h + 0.035, 0.0),
		_mat_wall_cap,
		0.0,
		false
	)
	_add_box(
		walls_node,
		Vector3(FLOOR_WIDTH + wall_t + 0.05, 0.07, wall_t + 0.05),
		Vector3(0.0, wall_h + 0.035, -half_d),
		_mat_wall_cap,
		0.0,
		false
	)

	# Light-gray concrete baseboards (height 0.30m) along interior faces
	_add_box(
		walls_node,
		Vector3(0.03, BASEBOARD_HEIGHT, FLOOR_DEPTH - 0.04),
		Vector3(-half_w + wall_t * 0.5 + 0.015, BASEBOARD_HEIGHT * 0.5, 0.0),
		_mat_baseboard,
		0.0,
		false
	)
	_add_box(
		walls_node,
		Vector3(FLOOR_WIDTH - 0.04, BASEBOARD_HEIGHT, 0.03),
		Vector3(0.0, BASEBOARD_HEIGHT * 0.5, -half_d + wall_t * 0.5 + 0.015),
		_mat_baseboard,
		0.0,
		false
	)

	# Recessed tall light-blue-gray window bays along back Z = -9.0 wall
	# (Leaving x = -1.9 solid behind the Lounge TV!)
	var back_z_win_xs: Array[float] = [-9.6, -6.2, 1.35, 5.9, 9.5]
	for wx: float in back_z_win_xs:
		_add_recessed_window(walls_node, Vector3(wx, 1.72, -half_d + wall_t * 0.5), 2.35, 1.92, 0.0)

	# Recessed tall window bays along back-left X = -12.0 wall
	var back_x_win_zs: Array[float] = [-5.4, 2.2, 6.0]
	for wz: float in back_x_win_zs:
		_add_recessed_window(walls_node, Vector3(-half_w + wall_t * 0.5, 1.72, wz), 2.35, 1.92, PI * 0.5)

	# Low subtle white perimeter curb (height 0.12m) along +X and +Z cutaway edges
	_add_box(
		walls_node,
		Vector3(FRONT_CURB_THICKNESS, FRONT_CURB_HEIGHT, FLOOR_DEPTH + FRONT_CURB_THICKNESS),
		Vector3(half_w, FRONT_CURB_HEIGHT * 0.5, 0.0),
		_mat_curb_white,
		0.0,
		false
	)
	_add_box(
		walls_node,
		Vector3(FLOOR_WIDTH + FRONT_CURB_THICKNESS, FRONT_CURB_HEIGHT, FRONT_CURB_THICKNESS),
		Vector3(0.0, FRONT_CURB_HEIGHT * 0.5, half_d),
		_mat_curb_white,
		0.0,
		false
	)


func _add_recessed_window(parent: Node3D, pos: Vector3, width: float, height: float, rot_y: float) -> void:
	var win: Node3D = Node3D.new()
	win.position = pos
	win.rotation.y = rot_y
	parent.add_child(win)

	var frame_t: float = 0.075
	# Outer light-blue-gray aluminum frame rails (recessed nicely on wall face)
	_add_box(win, Vector3(width, frame_t, 0.09), Vector3(0.0, height * 0.5, 0.015), _mat_window_frame, 0.0, false)
	_add_box(win, Vector3(width, frame_t, 0.09), Vector3(0.0, -height * 0.5, 0.015), _mat_window_frame, 0.0, false)
	_add_box(win, Vector3(frame_t, height, 0.09), Vector3(-width * 0.5 + frame_t * 0.5, 0.0, 0.015), _mat_window_frame, 0.0, false)
	_add_box(win, Vector3(frame_t, height, 0.09), Vector3(width * 0.5 - frame_t * 0.5, 0.0, 0.015), _mat_window_frame, 0.0, false)

	# Crisp central vertical mullion & upper transom bar
	_add_box(win, Vector3(0.045, height - frame_t, 0.06), Vector3(0.0, 0.0, 0.02), _mat_window_frame, 0.0, false)
	_add_box(win, Vector3(width - frame_t, 0.04, 0.06), Vector3(0.0, height * 0.24, 0.02), _mat_window_frame, 0.0, false)

	# Bright sunlit sky-tinted glass pane
	_add_box(win, Vector3(width - frame_t * 1.4, height - frame_t * 1.4, 0.02), Vector3(0.0, 0.0, -0.005), _mat_window_glass, 0.0, false)

	# Clean white interior windowsill ledge
	_add_box(win, Vector3(width + 0.08, 0.045, 0.14), Vector3(0.0, -height * 0.5 - 0.025, 0.05), _mat_window_sill, 0.0, false)


# ==============================================================================
# 4. SIGNATURE INTERIOR ARCHITECTURAL DIVIDERS
# ==============================================================================
func _build_interior_dividers(parent: Node3D) -> void:
	var div_node: Node3D = Node3D.new()
	div_node.name = "InteriorDividers"
	parent.add_child(div_node)

	# --- Teal Acoustic Half-Walls (#6ba9ba + brushed aluminum trim, H=1.55m, T=0.14m) ---
	# Between Liderança & Chill Lounge: along X = -4.2, Z = -8.8 .. -4.3
	_add_teal_half_wall(div_node, Vector2(-4.2, -8.8), Vector2(-4.2, -4.3))
	# Between Liderança & Conteúdo: along Z = -1.1, X = -11.8 .. -5.6
	_add_teal_half_wall(div_node, Vector2(-11.8, -1.1), Vector2(-5.6, -1.1))
	# Behind Vending/Coffee Hub: along Z = -4.65, X = +1.4 .. +3.1
	_add_teal_half_wall(div_node, Vector2(1.4, -4.65), Vector2(3.1, -4.65))

	# --- Frosted Glass Partition Walls with White Aluminum Grid Frames (H=2.05m, T=0.10m) ---
	# Between Lounge & Engenharia: along X = +3.25, Z = -8.7 .. -3.0 (open doorway Z = -3.0..+0.8)
	_add_frosted_glass_partition(div_node, Vector2(3.25, -8.7), Vector2(3.25, -3.0))

	# Framing Lab & Crescimento/Operações: along X = +3.25, Z = +3.5 .. +8.8
	_add_frosted_glass_partition(div_node, Vector2(3.25, 3.5), Vector2(3.25, 8.8))
	# Thin wooden planter strip with green foliage tucked right next to the glass
	_add_planter_strip(div_node, Vector3(3.52, 0.0, 6.20), 4.40, 0.28, 0.34, true)

	# Between Conteúdo & Crescimento/Operações: along X = -4.0, Z = +3.5 .. +8.8
	_add_frosted_glass_partition(div_node, Vector2(-4.0, 3.5), Vector2(-4.0, 8.8))

	# Partial front frosted-glass wall along Z = +3.45 leaving a wide 2.2m open entrance around X = -0.3
	_add_frosted_glass_partition(div_node, Vector2(-4.0, 3.45), Vector2(-1.4, 3.45))
	_add_frosted_glass_partition(div_node, Vector2(0.8, 3.45), Vector2(3.25, 3.45))


func _add_teal_half_wall(parent: Node3D, start_pt: Vector2, end_pt: Vector2) -> void:
	var diff: Vector2 = end_pt - start_pt
	var length: float = diff.length()
	if length < 0.05:
		return
	var mid: Vector2 = (start_pt + end_pt) * 0.5
	var angle: float = atan2(-diff.y, diff.x)

	var wall: Node3D = Node3D.new()
	wall.position = Vector3(mid.x, 0.0, mid.y)
	wall.rotation.y = angle
	parent.add_child(wall)

	# Main teal acoustic felt core
	_add_box(
		wall,
		Vector3(length - 0.08, HALF_WALL_HEIGHT - 0.10, HALF_WALL_THICKNESS),
		Vector3(0.0, 0.06 + (HALF_WALL_HEIGHT - 0.10) * 0.5, 0.0),
		_mat_teal_acoustic,
		0.0,
		true
	)
	# Brushed aluminum top cap & slim plinth base rail
	_add_box(
		wall,
		Vector3(length + 0.02, 0.055, HALF_WALL_THICKNESS + 0.025),
		Vector3(0.0, HALF_WALL_HEIGHT - 0.025, 0.0),
		_mat_aluminum,
		0.0,
		true
	)
	_add_box(
		wall,
		Vector3(length + 0.02, 0.065, HALF_WALL_THICKNESS + 0.015),
		Vector3(0.0, 0.0325, 0.0),
		_mat_aluminum,
		0.0,
		false
	)
	# Brushed aluminum vertical end trim caps
	_add_box(
		wall,
		Vector3(0.05, HALF_WALL_HEIGHT, HALF_WALL_THICKNESS + 0.018),
		Vector3(-length * 0.5 + 0.02, HALF_WALL_HEIGHT * 0.5, 0.0),
		_mat_aluminum,
		0.0,
		true
	)
	_add_box(
		wall,
		Vector3(0.05, HALF_WALL_HEIGHT, HALF_WALL_THICKNESS + 0.018),
		Vector3(length * 0.5 - 0.02, HALF_WALL_HEIGHT * 0.5, 0.0),
		_mat_aluminum,
		0.0,
		true
	)
	# Subtle acoustic panel seam dividers every ~1.5m
	var seg_count: int = maxi(1, int(round(length / 1.55)))
	for i: int in range(1, seg_count):
		var lx: float = -length * 0.5 + (float(i) / float(seg_count)) * length
		_add_box(
			wall,
			Vector3(0.025, HALF_WALL_HEIGHT - 0.08, HALF_WALL_THICKNESS + 0.01),
			Vector3(lx, HALF_WALL_HEIGHT * 0.5, 0.0),
			_mat_aluminum,
			0.0,
			false
		)


func _add_frosted_glass_partition(parent: Node3D, start_pt: Vector2, end_pt: Vector2) -> void:
	var diff: Vector2 = end_pt - start_pt
	var length: float = diff.length()
	if length < 0.05:
		return
	var mid: Vector2 = (start_pt + end_pt) * 0.5
	var angle: float = atan2(-diff.y, diff.x)

	var part: Node3D = Node3D.new()
	part.position = Vector3(mid.x, 0.0, mid.y)
	part.rotation.y = angle
	parent.add_child(part)

	# White aluminum top & bottom perimeter rails + slim mid-height horizontal grid bar
	_add_box(part, Vector3(length + 0.04, 0.065, GLASS_WALL_THICKNESS), Vector3(0.0, GLASS_WALL_HEIGHT - 0.0325, 0.0), _mat_glass_frame, 0.0, true)
	_add_box(part, Vector3(length + 0.04, 0.075, GLASS_WALL_THICKNESS), Vector3(0.0, 0.0375, 0.0), _mat_glass_frame, 0.0, false)
	_add_box(part, Vector3(length, 0.032, GLASS_WALL_THICKNESS * 0.72), Vector3(0.0, 1.05, 0.0), _mat_glass_frame, 0.0, false)

	# Translucent frosted glass sheet
	_add_box(
		part,
		Vector3(length - 0.08, GLASS_WALL_HEIGHT - 0.14, 0.03),
		Vector3(0.0, 0.075 + (GLASS_WALL_HEIGHT - 0.14) * 0.5, 0.0),
		_mat_frosted_glass,
		0.0,
		false
	)

	# Vertical white aluminum mullions every ~1.2m
	var bay_count: int = maxi(2, int(round(length / 1.20)))
	for i: int in range(bay_count + 1):
		var t: float = float(i) / float(bay_count)
		var lx: float = -length * 0.5 + t * length
		var post_w: float = 0.065 if (i == 0 or i == bay_count) else 0.045
		_add_box(
			part,
			Vector3(post_w, GLASS_WALL_HEIGHT, GLASS_WALL_THICKNESS * 0.92),
			Vector3(lx, GLASS_WALL_HEIGHT * 0.5, 0.0),
			_mat_glass_frame,
			0.0,
			true
		)


# ==============================================================================
# 5. CHILL & TV CORNER (X: -3.7..-0.1, Z: -8.6..-5.2)
# ==============================================================================
func _build_chill_tv_corner(parent: Node3D) -> void:
	var chill: Node3D = Node3D.new()
	chill.name = "ChillTVCorner"
	parent.add_child(chill)

	# Procedural woven geometric Scandinavian rug (2.8m x 2.3m at (-1.9, 0.01, -6.7))
	_add_box(chill, Vector3(2.80, 0.02, 2.30), Vector3(-1.90, 0.01, -6.70), _mat_scandi_rug, 0.0, false)

	# Sleek white TV media console at (-1.9, 0, -8.35)
	var console: Node3D = Node3D.new()
	console.position = Vector3(-1.90, 0.0, -8.35)
	chill.add_child(console)

	# Console tapered wooden legs
	var cleg_coords: Array[Vector2] = [
		Vector2(-0.76, -0.16), Vector2(0.76, -0.16),
		Vector2(-0.76, 0.16), Vector2(0.76, 0.16),
	]
	for lc: Vector2 in cleg_coords:
		_add_cylinder(console, 0.024, 0.016, 0.14, Vector3(lc.x, 0.07, lc.y), _mat_planter_wood, 10, true)

	# Main white lacquer cabinet body
	_add_box(console, Vector3(1.78, 0.34, 0.44), Vector3(0.0, 0.31, 0.0), _mat_white_gloss, 0.0, true)
	# Warm oak cabinet drawer accents on front (+Z)
	_add_box(console, Vector3(0.50, 0.24, 0.02), Vector3(-0.56, 0.31, 0.225), _mat_bench_wood, 0.0, false)
	_add_box(console, Vector3(0.50, 0.24, 0.02), Vector3(0.56, 0.31, 0.225), _mat_bench_wood, 0.0, false)
	# Dark center media bay recess
	_add_box(console, Vector3(0.52, 0.16, 0.03), Vector3(0.0, 0.31, 0.215), _mat_dark_plastic, 0.0, false)

	# Black game console + tiny glowing blue power bar
	_add_box(console, Vector3(0.34, 0.055, 0.24), Vector3(-0.46, 0.508, 0.04), _mat_dark_plastic, 0.0, true)
	_add_box(console, Vector3(0.14, 0.012, 0.014), Vector3(-0.46, 0.528, 0.162), _mat_blue_accent, 0.0, false)

	# Two tiny wireless controllers on right side of console
	for ctrl_i: int in range(2):
		var cx: float = 0.44 + float(ctrl_i) * 0.22
		var cz: float = 0.06 + (0.04 if ctrl_i == 1 else -0.02)
		var crot: float = 0.22 if ctrl_i == 0 else -0.28
		var ctrl_node: Node3D = Node3D.new()
		ctrl_node.position = Vector3(cx, 0.495, cz)
		ctrl_node.rotation.y = crot
		console.add_child(ctrl_node)
		_add_box(ctrl_node, Vector3(0.13, 0.028, 0.075), Vector3(0.0, 0.0, 0.0), _mat_chair_black, 0.0, false)
		_add_box(ctrl_node, Vector3(0.035, 0.024, 0.06), Vector3(-0.052, -0.002, 0.03), _mat_chair_black, 0.25, false)
		_add_box(ctrl_node, Vector3(0.035, 0.024, 0.06), Vector3(0.052, -0.002, 0.03), _mat_chair_black, -0.25, false)

	# Widescreen flat-screen TV (1.5m x 0.85m)
	_add_box(console, Vector3(0.46, 0.025, 0.22), Vector3(0.0, 0.492, -0.04), _mat_dark_steel, 0.0, false)
	_add_box(console, Vector3(0.10, 0.22, 0.05), Vector3(0.0, 0.60, -0.05), _mat_dark_steel, 0.0, true)
	_add_box(console, Vector3(1.54, 0.89, 0.055), Vector3(0.0, 1.07, -0.04), _mat_monitor_bezel, 0.0, true)
	# Bright glowing coastal racing-game TV screen facing +Z
	var tv_quad: QuadMesh = QuadMesh.new()
	tv_quad.size = Vector2(1.46, 0.81)
	var tv_screen: MeshInstance3D = MeshInstance3D.new()
	tv_screen.mesh = tv_quad
	tv_screen.material_override = _mat_tv_screen
	tv_screen.position = Vector3(0.0, 1.07, -0.009)
	tv_screen.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	console.add_child(tv_screen)

	# Low white coffee table at (-1.9, 0, -7.15) with pizza box on top
	var table: Node3D = Node3D.new()
	table.position = Vector3(-1.90, 0.0, -7.15)
	chill.add_child(table)
	_add_box(table, Vector3(1.06, 0.045, 0.56), Vector3(0.0, 0.34, 0.0), _mat_white_gloss, 0.0, true)
	var tleg_coords: Array[Vector2] = [
		Vector2(-0.44, -0.20), Vector2(0.44, -0.20),
		Vector2(-0.44, 0.20), Vector2(0.44, 0.20),
	]
	for tl: Vector2 in tleg_coords:
		_add_cylinder(table, 0.022, 0.015, 0.32, Vector3(tl.x, 0.16, tl.y), _mat_planter_wood, 10, true)

	# Cardboard pizza box slightly angled on coffee table
	var pizza: Node3D = Node3D.new()
	pizza.position = Vector3(-0.08, 0.386, 0.01)
	pizza.rotation.y = 0.18
	table.add_child(pizza)
	_add_box(pizza, Vector3(0.38, 0.046, 0.38), Vector3(0.0, 0.0, 0.0), _mat_pizza_box, 0.0, true)
	_add_cylinder(pizza, 0.085, 0.085, 0.004, Vector3(0.0, 0.025, 0.0), _mat_pizza_stamp, 14, false)
	# Two tiny soda cans beside the pizza box
	_add_cylinder(table, 0.028, 0.028, 0.095, Vector3(0.31, 0.41, -0.08), _mat_red_accent, 10, true)
	_add_cylinder(table, 0.028, 0.028, 0.095, Vector3(0.37, 0.41, 0.06), _mat_blue_accent, 10, true)

	# Two plump round beanbag chairs
	_add_beanbag(chill, Vector3(-2.55, 0.0, -6.25), Color("#d6d8dc"), 0.28)
	_add_beanbag(chill, Vector3(-1.25, 0.0, -6.15), Color("#363a42"), -0.32)

	# Red mid-century floor lamp at (-3.45, 0, -8.1)
	var lamp: Node3D = Node3D.new()
	lamp.position = Vector3(-3.45, 0.0, -8.10)
	chill.add_child(lamp)
	_add_cylinder(lamp, 0.16, 0.18, 0.04, Vector3(0.0, 0.02, 0.0), _mat_lamp_red, 16, true)
	_add_cylinder(lamp, 0.018, 0.022, 1.56, Vector3(0.0, 0.80, 0.0), _mat_brass, 12, true)
	var arm: MeshInstance3D = _add_cylinder(lamp, 0.014, 0.014, 0.36, Vector3(0.11, 1.62, 0.08), _mat_brass, 10, false)
	arm.rotation.z = -0.68
	arm.rotation.x = 0.42
	var shade: MeshInstance3D = _add_cylinder(lamp, 0.09, 0.20, 0.24, Vector3(0.22, 1.56, 0.16), _mat_lamp_red, 18, true)
	shade.rotation.z = -0.22
	shade.rotation.x = 0.18
	_add_sphere(lamp, 0.065, Vector3(0.24, 1.49, 0.18), _mat_lamp_bulb, Vector3.ONE, false)


func _add_beanbag(parent: Node3D, pos: Vector3, col: Color, rot_y: float) -> void:
	var bag: Node3D = Node3D.new()
	bag.position = pos
	bag.rotation.y = rot_y
	parent.add_child(bag)

	var mat_bag: StandardMaterial3D = _make_standard_mat(col, 0.88, 0.0)
	# Plump base cushion
	_add_sphere(bag, 0.46, Vector3(0.0, 0.23, 0.0), mat_bag, Vector3(1.06, 0.56, 1.04), true)
	# Sculpted backrest puff on +Z side (facing the TV at -Z)
	_add_sphere(bag, 0.34, Vector3(0.0, 0.43, 0.16), mat_bag, Vector3(0.95, 0.82, 0.72), true)
	# Subtle center dimple seat cushion
	var mat_inner: StandardMaterial3D = _make_standard_mat(col.darkened(0.08), 0.92, 0.0)
	_add_sphere(bag, 0.26, Vector3(0.0, 0.36, -0.05), mat_inner, Vector3(1.0, 0.26, 0.95), false)


# ==============================================================================
# 6. CENTRAL COFFEE BAR & LEATHER SOFA LOUNGE
# ==============================================================================
func _build_central_coffee_lounge(parent: Node3D) -> void:
	var lounge: Node3D = Node3D.new()
	lounge.name = "CentralCoffeeLounge"
	parent.add_child(lounge)

	# --- Lime-Green Vending Machine at (0.45, 0, -4.15) facing +Z ---
	var vend: Node3D = Node3D.new()
	vend.name = "LimeVendingMachine"
	vend.position = Vector3(0.45, 0.0, -4.15)
	lounge.add_child(vend)

	# Main lime-green body (0.95m x 1.85m x 0.72m)
	_add_box(vend, Vector3(0.95, 1.85, 0.72), Vector3(0.0, 0.925, 0.0), _mat_lime_green, 0.0, true)
	# Dark base plinth feet
	_add_box(vend, Vector3(0.89, 0.06, 0.66), Vector3(0.0, 0.03, 0.0), _mat_dark_steel, 0.0, false)
	# Crisp white front trim frame
	_add_box(vend, Vector3(0.91, 1.79, 0.03), Vector3(0.0, 0.94, 0.355), _mat_white_gloss, 0.0, false)
	# Procedural 128x192 snacks/drinks/keypad front face texture
	var vend_quad: QuadMesh = QuadMesh.new()
	vend_quad.size = Vector2(0.84, 1.70)
	var vend_face: MeshInstance3D = MeshInstance3D.new()
	vend_face.mesh = vend_quad
	vend_face.material_override = _mat_vending_front
	vend_face.position = Vector3(0.0, 0.94, 0.373)
	vend_face.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	vend.add_child(vend_face)

	# --- Commercial White/Chrome Espresso Station at (2.15, 0, -2.35) facing -X ---
	var esp: Node3D = Node3D.new()
	esp.name = "EspressoStation"
	esp.position = Vector3(2.15, 0.0, -2.35)
	esp.rotation.y = -PI * 0.5 # Local +Z points toward -X
	lounge.add_child(esp)

	# Glossy white curved-style cabinet (width 1.05m along Z, height 0.90m, depth 0.78m along X)
	_add_box(esp, Vector3(1.05, 0.88, 0.74), Vector3(0.0, 0.44, 0.0), _mat_white_gloss, 0.0, true)
	# Smooth rounded front corner pillars on cabinet
	_add_cylinder(esp, 0.055, 0.055, 0.88, Vector3(-0.50, 0.44, 0.34), _mat_white_gloss, 12, true)
	_add_cylinder(esp, 0.055, 0.055, 0.88, Vector3(0.50, 0.44, 0.34), _mat_white_gloss, 12, true)
	# Dark toe-kick base & chrome countertop
	_add_box(esp, Vector3(0.98, 0.07, 0.68), Vector3(0.0, 0.035, 0.02), _mat_dark_steel, 0.0, false)
	_add_box(esp, Vector3(1.08, 0.045, 0.78), Vector3(0.0, 0.905, 0.0), _mat_chrome, 0.0, true)

	# Stainless steel espresso machine housing on countertop
	_add_box(esp, Vector3(0.56, 0.42, 0.40), Vector3(-0.14, 1.135, -0.08), _mat_chrome, 0.0, true)
	_add_box(esp, Vector3(0.58, 0.08, 0.46), Vector3(-0.14, 1.32, -0.04), _mat_white_gloss, 0.0, true)
	# Dual espresso group heads & portafilters
	_add_cylinder(esp, 0.045, 0.045, 0.09, Vector3(-0.26, 1.21, 0.14), _mat_dark_steel, 12, false)
	_add_cylinder(esp, 0.045, 0.045, 0.09, Vector3(-0.02, 1.21, 0.14), _mat_dark_steel, 12, false)
	_add_box(esp, Vector3(0.025, 0.025, 0.14), Vector3(-0.26, 1.16, 0.21), _mat_dark_plastic, 0.0, false)
	_add_box(esp, Vector3(0.025, 0.025, 0.14), Vector3(-0.02, 1.16, 0.21), _mat_dark_plastic, 0.0, false)
	# Drip tray grate
	_add_box(esp, Vector3(0.52, 0.03, 0.18), Vector3(-0.14, 0.94, 0.16), _mat_dark_steel, 0.0, false)

	# Cup dispenser tower on left side
	_add_cylinder(esp, 0.055, 0.055, 0.34, Vector3(-0.46, 1.09, 0.08), _mat_dark_plastic, 12, true)
	_add_cylinder(esp, 0.042, 0.036, 0.08, Vector3(-0.46, 1.29, 0.08), _mat_white_gloss, 10, false)

	# Two glass coffee carafes filled with dark coffee on warming pads (right side)
	var carafe_xs: Array[float] = [0.24, 0.42]
	for cx: float in carafe_xs:
		_add_cylinder(esp, 0.075, 0.075, 0.022, Vector3(cx, 0.935, 0.06), _mat_dark_steel, 14, false)
		_add_cylinder(esp, 0.058, 0.068, 0.11, Vector3(cx, 1.00, 0.06), _mat_coffee_dark, 14, false)
		_add_cylinder(esp, 0.062, 0.072, 0.17, Vector3(cx, 1.03, 0.06), _mat_carafe_glass, 14, true)
		_add_cylinder(esp, 0.055, 0.055, 0.026, Vector3(cx, 1.125, 0.06), _mat_dark_plastic, 12, false)

	# --- Water Cooler at (2.20, 0, -0.95) facing -X ---
	var cooler: Node3D = Node3D.new()
	cooler.name = "WaterCooler"
	cooler.position = Vector3(2.20, 0.0, -0.95)
	cooler.rotation.y = -PI * 0.5
	lounge.add_child(cooler)

	# Sleek white dispenser tower
	_add_box(cooler, Vector3(0.38, 0.96, 0.38), Vector3(0.0, 0.48, 0.0), _mat_white_gloss, 0.0, true)
	# Recessed dispensing niche on +Z (facing -X in world)
	_add_box(cooler, Vector3(0.24, 0.24, 0.06), Vector3(0.0, 0.68, 0.17), _mat_dark_steel, 0.0, false)
	# Tiny red (hot) and blue (cold) spigots
	_add_box(cooler, Vector3(0.032, 0.045, 0.04), Vector3(-0.055, 0.77, 0.19), _mat_red_accent, 0.0, false)
	_add_box(cooler, Vector3(0.032, 0.045, 0.04), Vector3(0.055, 0.77, 0.19), _mat_blue_accent, 0.0, false)
	# Translucent sky-blue 20L water jug on top
	_add_cylinder(cooler, 0.075, 0.085, 0.06, Vector3(0.0, 0.99, 0.0), _mat_white_gloss, 14, false)
	_add_cylinder(cooler, 0.155, 0.155, 0.34, Vector3(0.0, 1.22, 0.0), _mat_water_jug, 18, true)
	_add_sphere(cooler, 0.155, Vector3(0.0, 1.38, 0.0), _mat_water_jug, Vector3(1.0, 0.62, 1.0), false)
	_add_sphere(cooler, 0.152, Vector3(0.0, 1.06, 0.0), _mat_water_jug, Vector3(1.0, 0.55, 1.0), false)

	# --- Two Black Leather Lounge Sofas back-to-back ---
	# Facing -Z at (-1.15, 0, -1.65)
	_add_leather_sofa(lounge, Vector3(-1.15, 0.0, -1.65), PI)
	# Facing +Z at (-1.15, 0, -0.45)
	_add_leather_sofa(lounge, Vector3(-1.15, 0.0, -0.45), 0.0)

	# --- Long Warm-Wood Planter Box with Lush Green Grass Tufts at (-1.15, 0, -2.85) ---
	_add_planter_strip(lounge, Vector3(-1.15, 0.0, -2.85), 1.85, 0.42, 0.44, false)


func _add_leather_sofa(parent: Node3D, pos: Vector3, facing_rot_y: float) -> void:
	var sofa: Node3D = Node3D.new()
	sofa.position = pos
	sofa.rotation.y = facing_rot_y
	parent.add_child(sofa)

	# Sleek low chrome legs
	var leg_pts: Array[Vector2] = [
		Vector2(-0.82, -0.28), Vector2(0.82, -0.28),
		Vector2(-0.82, 0.28), Vector2(0.82, 0.28),
	]
	for lp: Vector2 in leg_pts:
		_add_cylinder(sofa, 0.022, 0.018, 0.10, Vector3(lp.x, 0.05, lp.y), _mat_chrome, 10, false)

	# Solid leather base plinth (1.85m x 0.20m x 0.76m)
	_add_box(sofa, Vector3(1.85, 0.20, 0.76), Vector3(0.0, 0.20, 0.0), _mat_leather_black, 0.0, true)

	# Three plush seat cushions
	for i: int in range(3):
		var sx: float = -0.52 + float(i) * 0.52
		_add_box(sofa, Vector3(0.495, 0.14, 0.56), Vector3(sx, 0.36, 0.08), _mat_leather_sheen, 0.0, true)

	# Backrest frame & three tufted backrest cushions on -Z side
	_add_box(sofa, Vector3(1.85, 0.58, 0.16), Vector3(0.0, 0.49, -0.30), _mat_leather_black, 0.0, true)
	for i: int in range(3):
		var bx: float = -0.52 + float(i) * 0.52
		var bcush: MeshInstance3D = _add_box(
			sofa,
			Vector3(0.49, 0.34, 0.14),
			Vector3(bx, 0.57, -0.17),
			_mat_leather_sheen,
			0.0,
			true
		)
		bcush.rotation.x = -0.10

	# Wide architectural armrests on left & right
	_add_box(sofa, Vector3(0.16, 0.44, 0.76), Vector3(-0.845, 0.42, 0.0), _mat_leather_black, 0.0, true)
	_add_box(sofa, Vector3(0.16, 0.44, 0.76), Vector3(0.845, 0.42, 0.0), _mat_leather_black, 0.0, true)


func _add_planter_strip(parent: Node3D, pos: Vector3, length: float, width: float, height: float, along_z: bool) -> void:
	var planter: Node3D = Node3D.new()
	planter.position = pos
	if along_z:
		planter.rotation.y = -PI * 0.5
	parent.add_child(planter)

	# Warm wood outer box & recessed dark soil
	_add_box(planter, Vector3(length, height, width), Vector3(0.0, height * 0.5, 0.0), _mat_planter_wood, 0.0, true)
	_add_box(planter, Vector3(length - 0.08, 0.04, width - 0.08), Vector3(0.0, height - 0.01, 0.0), _mat_soil, 0.0, false)

	# Lush ornamental grass blades & leafy foliage tufts
	var tuft_count: int = maxi(4, int(round(length / 0.24)))
	var leaf_mats: Array[StandardMaterial3D] = [_mat_leaf_a, _mat_leaf_b, _mat_leaf_c]
	for i: int in range(tuft_count):
		var t: float = (float(i) + 0.5) / float(tuft_count)
		var lx: float = -length * 0.44 + t * (length * 0.88)
		var z_j: float = sin(float(i) * 2.13) * (width * 0.18)
		var mat_l: StandardMaterial3D = leaf_mats[i % 3]

		# Layered leafy cluster sphere + vertical grass blades
		var radius: float = 0.11 + 0.035 * absf(sin(float(i) * 1.7))
		_add_sphere(
			planter,
			radius,
			Vector3(lx, height + radius * 0.85, z_j),
			mat_l,
			Vector3(1.0, 1.25, 0.88),
			true
		)
		var blade_h: float = 0.28 + 0.14 * absf(cos(float(i) * 2.7))
		var blade: MeshInstance3D = _add_cylinder(
			planter,
			0.005,
			0.045,
			blade_h,
			Vector3(lx + 0.03 * cos(float(i)), height + blade_h * 0.46, -z_j * 0.6),
			leaf_mats[(i + 1) % 3],
			6,
			false
		)
		blade.rotation.z = sin(float(i) * 1.9) * 0.22
		blade.rotation.x = cos(float(i) * 1.3) * 0.18


# ==============================================================================
# 7. MODERN DUAL-MONITOR WORKSTATIONS (DYNAMIC PER CONNECTED AGENT)
# ==============================================================================
func _build_workstations(parent: Node3D) -> void:
	var ws_root: Node3D = Node3D.new()
	ws_root.name = "Workstations"
	parent.add_child(ws_root)

	for idx: int in range(_agents.size()):
		var agent: Dictionary = _agents[idx]
		_add_workstation(ws_root, agent, idx)


func _add_workstation(parent: Node3D, agent: Dictionary, idx: int) -> void:
	var aid: String = str(agent["id"])
	var desk_pos: Vector3 = agent["desk_pos"] as Vector3
	var accent_col: Color = agent["shirt"] as Color
	var is_exec: bool = bool(agent.get("is_exec", false))

	var ws: Node3D = Node3D.new()
	ws.name = "Desk_%s" % aid
	ws.position = Vector3(desk_pos.x, 0.0, desk_pos.z)
	parent.add_child(ws)

	# --- Tabletop & Legs ---
	var top_mat: StandardMaterial3D = _mat_desk_exec if is_exec else _mat_desk_charcoal
	var top_h: float = 0.07 if is_exec else 0.06
	_add_box(ws, Vector3(1.72, top_h, 0.84), Vector3(0.0, 0.74, 0.0), top_mat, 0.0, true)

	# Four brushed silver legs
	var leg_coords: Array[Vector2] = [
		Vector2(-0.79, -0.35), Vector2(0.79, -0.35),
		Vector2(-0.79, 0.35), Vector2(0.79, 0.35),
	]
	for lc: Vector2 in leg_coords:
		_add_box(ws, Vector3(0.048, 0.71, 0.048), Vector3(lc.x, 0.355, lc.y), _mat_silver_metal, 0.0, true)

	# Subtle silver side stretchers for architectural stiffness
	_add_box(ws, Vector3(0.032, 0.032, 0.68), Vector3(-0.79, 0.18, 0.0), _mat_silver_metal, 0.0, false)
	_add_box(ws, Vector3(0.032, 0.032, 0.68), Vector3(0.79, 0.18, 0.0), _mat_silver_metal, 0.0, false)

	# Executive side return + modesty panel for lead desk
	if is_exec:
		_add_box(ws, Vector3(0.56, 0.06, 0.92), Vector3(-1.08, 0.74, -0.34), _mat_desk_exec, 0.0, true)
		_add_box(ws, Vector3(0.048, 0.71, 0.048), Vector3(-1.31, 0.355, -0.75), _mat_silver_metal, 0.0, true)
		_add_box(ws, Vector3(0.048, 0.71, 0.048), Vector3(-1.31, 0.355, 0.07), _mat_silver_metal, 0.0, true)
		_add_box(ws, Vector3(1.52, 0.34, 0.035), Vector3(0.0, 0.54, 0.36), _mat_desk_exec, 0.0, false)

	# Subtle desk mat under keyboard & mouse
	_add_box(ws, Vector3(0.84, 0.006, 0.30), Vector3(0.02, 0.774, -0.14), _mat_desk_mat, 0.0, false)

	# Subtle screen-spill bounce glow strip on tabletop (reflects active vs standby status visibly!)
	var glow_strip: MeshInstance3D = _add_box(
		ws,
		Vector3(1.06, 0.007, 0.14),
		Vector3(0.0, 0.775, 0.09),
		_mat_desk_glow_standby,
		0.0,
		false
	)
	_desk_glow_meshes[aid] = glow_strip

	# --- Dual Widescreen Monitors along +Z front side (z=+0.22, y=1.02, x=±0.34) ---
	var screen_list: Array[MeshInstance3D] = []
	var mon_xs: Array[float] = [-0.34, 0.34]
	var mon_angles: Array[float] = [0.16, -0.16] # Angled slightly inward toward seated agent at z=-0.62
	for m: int in range(2):
		var mon: Node3D = Node3D.new()
		mon.position = Vector3(mon_xs[m], 0.77, 0.22)
		mon.rotation.y = mon_angles[m]
		ws.add_child(mon)

		# Sleek silver stand base & vertical neck
		_add_box(mon, Vector3(0.18, 0.015, 0.13), Vector3(0.0, 0.008, 0.02), _mat_silver_metal, 0.0, false)
		_add_box(mon, Vector3(0.045, 0.22, 0.032), Vector3(0.0, 0.12, 0.02), _mat_silver_metal, 0.0, true)

		# Crisp white/light-silver back housing visible to isometric camera (+Z side)
		_add_box(mon, Vector3(0.58, 0.36, 0.024), Vector3(0.0, 0.25, 0.008), _mat_monitor_back, 0.0, true)
		# Slim dark front bezel (-Z side)
		_add_box(mon, Vector3(0.575, 0.355, 0.014), Vector3(0.0, 0.25, -0.008), _mat_monitor_bezel, 0.0, false)

		# Glowing screen face oriented toward -Z (facing seated agent)
		var scr_quad: QuadMesh = QuadMesh.new()
		scr_quad.size = Vector2(0.54, 0.32)
		var scr_mesh: MeshInstance3D = MeshInstance3D.new()
		scr_mesh.mesh = scr_quad
		scr_mesh.material_override = _mat_screen_standby
		scr_mesh.position = Vector3(0.0, 0.25, -0.017)
		scr_mesh.rotation.y = PI
		scr_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mon.add_child(scr_mesh)
		screen_list.append(scr_mesh)

	_desk_screen_meshes[aid] = screen_list

	# --- Keyboard, Mouse & Tiny Desk Mug ---
	_add_box(ws, Vector3(0.38, 0.018, 0.135), Vector3(-0.04, 0.784, -0.14), _mat_dark_plastic, 0.0, false)
	_add_box(ws, Vector3(0.062, 0.022, 0.10), Vector3(0.27, 0.786, -0.14), _mat_dark_plastic, 0.0, false)

	var mug_x: float = -0.62 if (idx % 2 == 0) else 0.62
	var mug_z: float = -0.10 if (idx % 3 != 0) else 0.04
	var mug_mat: StandardMaterial3D = _make_standard_mat(accent_col.lightened(0.15), 0.32, 0.05)
	_add_cylinder(ws, 0.036, 0.033, 0.082, Vector3(mug_x, 0.812, mug_z), mug_mat, 10, true)
	_add_cylinder(ws, 0.030, 0.030, 0.01, Vector3(mug_x, 0.850, mug_z), _mat_coffee_dark, 10, false)

	# --- Ergonomic Black Mesh Swivel Chair at desk_pos + Vector3(0, 0, -0.62) ---
	var chair: Node3D = Node3D.new()
	chair.position = Vector3(0.0, 0.0, -0.62)
	ws.add_child(chair)

	# Silver 5-spoke base
	_add_cylinder(chair, 0.036, 0.036, 0.05, Vector3(0.0, 0.045, 0.0), _mat_silver_metal, 10, false)
	for sp: int in range(5):
		var ang: float = float(sp) * (TAU / 5.0)
		var dir_x: float = cos(ang)
		var dir_z: float = sin(ang)
		var spoke: MeshInstance3D = _add_box(
			chair,
			Vector3(0.27, 0.024, 0.032),
			Vector3(dir_x * 0.135, 0.045, dir_z * 0.135),
			_mat_silver_metal,
			atan2(-dir_z, dir_x),
			false
		)
		spoke.position.y = 0.045
		_add_cylinder(chair, 0.022, 0.022, 0.036, Vector3(dir_x * 0.255, 0.02, dir_z * 0.255), _mat_dark_plastic, 8, false)

	# Pneumatic cylinder stem
	_add_cylinder(chair, 0.028, 0.032, 0.38, Vector3(0.0, 0.24, 0.0), _mat_dark_steel, 10, true)
	# Cushioned black seat
	_add_box(chair, Vector3(0.48, 0.075, 0.46), Vector3(0.0, 0.455, 0.01), _mat_chair_black, 0.0, true)
	# Curved mesh backrest at z - 0.24
	var back_support: MeshInstance3D = _add_box(chair, Vector3(0.09, 0.24, 0.04), Vector3(0.0, 0.54, -0.22), _mat_dark_steel, 0.0, false)
	back_support.rotation.x = 0.14
	var backrest: MeshInstance3D = _add_box(chair, Vector3(0.45, 0.48, 0.055), Vector3(0.0, 0.77, -0.24), _mat_chair_mesh, 0.0, true)
	backrest.rotation.x = 0.12
	# Top curved headrest lip & side armrests
	_add_box(chair, Vector3(0.46, 0.04, 0.065), Vector3(0.0, 1.00, -0.265), _mat_chair_black, 0.0, false)
	for side_sign: float in [-1.0, 1.0]:
		var ax: float = side_sign * 0.255
		_add_box(chair, Vector3(0.036, 0.17, 0.04), Vector3(ax, 0.54, -0.02), _mat_dark_steel, 0.0, false)
		_add_box(chair, Vector3(0.055, 0.032, 0.28), Vector3(ax, 0.63, 0.0), _mat_chair_black, 0.0, false)


# ==============================================================================
# 8. POTTED GREENERY, ROOM HIGHLIGHTS & ESPRESSO STEAM / BELL EFFECT
# ==============================================================================
func _build_potted_plants(parent: Node3D) -> void:
	var plants_node: Node3D = Node3D.new()
	plants_node.name = "PottedPlants"
	parent.add_child(plants_node)

	var positions: Array[Vector3] = [
		Vector3(-11.2, 0.0, 8.2),
		Vector3(-4.6, 0.0, 8.2),
		Vector3(3.9, 0.0, 8.2),
		Vector3(11.3, 0.0, 8.2),
		Vector3(11.3, 0.0, -8.2),
		Vector3(-3.6, 0.0, 2.8),
		Vector3(2.6, 0.0, 2.8),
	]
	for idx: int in range(positions.size()):
		_add_potted_plant(plants_node, positions[idx], idx)


func _add_potted_plant(parent: Node3D, pos: Vector3, seed_idx: int) -> void:
	var plant: Node3D = Node3D.new()
	plant.position = pos
	plant.rotation.y = float(seed_idx) * 1.15
	parent.add_child(plant)

	# Dark ceramic tapered planter pot + rim + soil
	_add_cylinder(plant, 0.23, 0.17, 0.42, Vector3(0.0, 0.21, 0.0), _mat_pot_dark, 14, true)
	_add_cylinder(plant, 0.245, 0.235, 0.045, Vector3(0.0, 0.41, 0.0), _mat_pot_rim, 14, false)
	_add_cylinder(plant, 0.21, 0.21, 0.02, Vector3(0.0, 0.415, 0.0), _mat_soil, 12, false)

	# Wooden central stem
	var stem_h: float = 0.62 + 0.10 * float(seed_idx % 3)
	_add_cylinder(plant, 0.022, 0.036, stem_h, Vector3(0.0, 0.42 + stem_h * 0.5, 0.0), _mat_stem_wood, 8, true)

	# Layered organic green leafy spheres & subtle crown cone
	var crown_y: float = 0.42 + stem_h
	_add_sphere(plant, 0.30, Vector3(0.0, crown_y + 0.05, 0.0), _mat_leaf_a, Vector3(1.0, 1.08, 1.0), true)
	_add_sphere(plant, 0.24, Vector3(0.16, crown_y - 0.06, 0.12), _mat_leaf_b, Vector3(1.0, 0.92, 1.0), true)
	_add_sphere(plant, 0.23, Vector3(-0.17, crown_y - 0.04, 0.08), _mat_leaf_c, Vector3(0.95, 0.96, 1.0), true)
	_add_sphere(plant, 0.22, Vector3(0.02, crown_y - 0.08, -0.17), _mat_leaf_b, Vector3(1.04, 0.90, 0.95), true)
	_add_cylinder(plant, 0.04, 0.22, 0.32, Vector3(0.0, crown_y + 0.26, 0.0), _mat_leaf_c, 10, true)


func _build_room_highlights(parent: Node3D) -> void:
	var hl_root: Node3D = Node3D.new()
	hl_root.name = "RoomHighlights"
	parent.add_child(hl_root)

	for room: Dictionary in _rooms:
		var rid: String = str(room["id"])
		var bounds: Rect2 = room["bounds"] as Rect2
		var accent: Color = room["accent"] as Color

		var node: Node3D = Node3D.new()
		node.name = "Highlight_%s" % rid
		node.visible = false
		hl_root.add_child(node)

		var border_mat: StandardMaterial3D = StandardMaterial3D.new()
		border_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		border_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		border_mat.albedo_color = Color(accent.r, accent.g, accent.b, 0.68)
		border_mat.emission_enabled = true
		border_mat.emission = accent
		border_mat.emission_energy_multiplier = 0.85

		var fill_mat: StandardMaterial3D = StandardMaterial3D.new()
		fill_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		fill_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		fill_mat.albedo_color = Color(accent.r, accent.g, accent.b, 0.09)

		var cx: float = bounds.position.x + bounds.size.x * 0.5
		var cz: float = bounds.position.y + bounds.size.y * 0.5
		var bw: float = bounds.size.x
		var bd: float = bounds.size.y
		var strip_t: float = 0.13
		var strip_h: float = 0.022

		# Soft translucent tinted floor wash
		_add_box(node, Vector3(bw - 0.14, 0.008, bd - 0.14), Vector3(cx, 0.008, cz), fill_mat, 0.0, false)
		# Crisp 4-sided glowing accent border around room bounds
		_add_box(node, Vector3(bw, strip_h, strip_t), Vector3(cx, 0.016, bounds.position.y + strip_t * 0.5), border_mat, 0.0, false)
		_add_box(node, Vector3(bw, strip_h, strip_t), Vector3(cx, 0.016, bounds.end.y - strip_t * 0.5), border_mat, 0.0, false)
		_add_box(node, Vector3(strip_t, strip_h, bd - strip_t * 2.0), Vector3(bounds.position.x + strip_t * 0.5, 0.016, cz), border_mat, 0.0, false)
		_add_box(node, Vector3(strip_t, strip_h, bd - strip_t * 2.0), Vector3(bounds.end.x - strip_t * 0.5, 0.016, cz), border_mat, 0.0, false)

		_room_highlights[rid] = node
		_room_highlight_border_mats[rid] = border_mat
		_room_highlight_fill_mats[rid] = fill_mat


func _build_espresso_steam(parent: Node3D) -> void:
	var steam_quad: QuadMesh = QuadMesh.new()
	steam_quad.size = Vector2(0.24, 0.24)
	steam_quad.material = _mat_steam_particle

	var scale_curve: Curve = Curve.new()
	scale_curve.add_point(Vector2(0.0, 0.45))
	scale_curve.add_point(Vector2(0.45, 1.0))
	scale_curve.add_point(Vector2(1.0, 1.55))

	var gentle_grad: Gradient = Gradient.new()
	gentle_grad.offsets = PackedFloat32Array([0.0, 0.22, 0.72, 1.0])
	gentle_grad.colors = PackedColorArray([
		Color(1.0, 0.99, 0.96, 0.0),
		Color(1.0, 0.99, 0.96, 0.42),
		Color(0.98, 0.97, 0.95, 0.18),
		Color(1.0, 1.0, 1.0, 0.0),
	])

	_steam_particles = CPUParticles3D.new()
	_steam_particles.name = "EspressoSteam3D"
	_steam_particles.position = ESPRESSO_STEAM_POS
	_steam_particles.mesh = steam_quad
	_steam_particles.amount = 14
	_steam_particles.lifetime = 2.2
	_steam_particles.randomness = 0.35
	_steam_particles.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	_steam_particles.emission_sphere_radius = 0.10
	_steam_particles.direction = Vector3(0.05, 1.0, 0.0)
	_steam_particles.spread = 18.0
	_steam_particles.gravity = Vector3(0.04, 0.22, 0.0)
	_steam_particles.initial_velocity_min = 0.22
	_steam_particles.initial_velocity_max = 0.42
	_steam_particles.scale_amount_min = 0.65
	_steam_particles.scale_amount_max = 1.15
	_steam_particles.scale_amount_curve = scale_curve
	_steam_particles.color_ramp = gentle_grad
	_steam_particles.emitting = true
	parent.add_child(_steam_particles)


func _apply_room_highlight() -> void:
	for key: Variant in _room_highlights.keys():
		var rid: String = str(key)
		var hl_node: Node3D = _room_highlights[rid] as Node3D
		if is_instance_valid(hl_node):
			hl_node.visible = (rid == _highlighted_room and _highlighted_room != "")


func _update_highlight_pulse() -> void:
	if _highlighted_room == "" or not _room_highlight_border_mats.has(_highlighted_room):
		return
	var pulse: float = 0.5 + 0.5 * sin(_anim_time * 3.6)
	var border_mat: StandardMaterial3D = _room_highlight_border_mats[_highlighted_room] as StandardMaterial3D
	var fill_mat: StandardMaterial3D = _room_highlight_fill_mats[_highlighted_room] as StandardMaterial3D
	var bcol: Color = border_mat.albedo_color
	border_mat.albedo_color = Color(bcol.r, bcol.g, bcol.b, lerpf(0.50, 0.84, pulse))
	var fcol: Color = fill_mat.albedo_color
	fill_mat.albedo_color = Color(fcol.r, fcol.g, fcol.b, lerpf(0.06, 0.12, pulse))


func _apply_desk_states() -> void:
	for key: Variant in _desk_screen_meshes.keys():
		var aid: String = str(key)
		var state: String = str(_desk_states.get(aid, "idle")).strip_edges().to_lower()
		var target_screen_mat: StandardMaterial3D = _mat_screen_standby
		var target_glow_mat: StandardMaterial3D = _mat_desk_glow_standby
		if state == "working":
			target_screen_mat = _mat_screen_active
			target_glow_mat = _mat_desk_glow_active
		elif state == "waiting":
			target_screen_mat = _mat_screen_waiting
			target_glow_mat = _mat_desk_glow_waiting
		elif state == "error":
			target_screen_mat = _mat_screen_error
			target_glow_mat = _mat_desk_glow_error

		var screens: Array = _desk_screen_meshes[aid] as Array
		for scr_var: Variant in screens:
			var scr: MeshInstance3D = scr_var as MeshInstance3D
			if is_instance_valid(scr):
				scr.material_override = target_screen_mat
		if _desk_glow_meshes.has(aid):
			var glow: MeshInstance3D = _desk_glow_meshes[aid] as MeshInstance3D
			if is_instance_valid(glow):
				glow.material_override = target_glow_mat


# ==============================================================================
# PRIMITIVE MESH HELPERS
# ==============================================================================
func _add_box(
	parent: Node3D,
	size: Vector3,
	pos: Vector3,
	mat: Material,
	rot_y: float = 0.0,
	cast_shadow: bool = true
) -> MeshInstance3D:
	var box: BoxMesh = BoxMesh.new()
	box.size = size
	var mesh_inst: MeshInstance3D = MeshInstance3D.new()
	mesh_inst.mesh = box
	mesh_inst.material_override = mat
	mesh_inst.position = pos
	mesh_inst.rotation.y = rot_y
	mesh_inst.cast_shadow = (
		GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		if cast_shadow
		else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	)
	parent.add_child(mesh_inst)
	return mesh_inst


func _add_cylinder(
	parent: Node3D,
	top_r: float,
	bottom_r: float,
	height: float,
	pos: Vector3,
	mat: Material,
	radial_seg: int = 16,
	cast_shadow: bool = true
) -> MeshInstance3D:
	var cyl: CylinderMesh = CylinderMesh.new()
	cyl.top_radius = top_r
	cyl.bottom_radius = bottom_r
	cyl.height = height
	cyl.radial_segments = radial_seg
	var mesh_inst: MeshInstance3D = MeshInstance3D.new()
	mesh_inst.mesh = cyl
	mesh_inst.material_override = mat
	mesh_inst.position = pos
	mesh_inst.cast_shadow = (
		GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		if cast_shadow
		else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	)
	parent.add_child(mesh_inst)
	return mesh_inst


func _add_sphere(
	parent: Node3D,
	radius: float,
	pos: Vector3,
	mat: Material,
	scale_vec: Vector3 = Vector3.ONE,
	cast_shadow: bool = true
) -> MeshInstance3D:
	var sph: SphereMesh = SphereMesh.new()
	sph.radius = radius
	sph.height = radius * 2.0
	sph.radial_segments = 16
	sph.rings = 10
	var mesh_inst: MeshInstance3D = MeshInstance3D.new()
	mesh_inst.mesh = sph
	mesh_inst.material_override = mat
	mesh_inst.position = pos
	mesh_inst.scale = scale_vec
	mesh_inst.cast_shadow = (
		GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		if cast_shadow
		else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	)
	parent.add_child(mesh_inst)
	return mesh_inst


func _make_standard_mat(col: Color, rough: float = 0.65, metal: float = 0.0) -> StandardMaterial3D:
	var mat: StandardMaterial3D = StandardMaterial3D.new()
	mat.albedo_color = col
	mat.roughness = rough
	mat.metallic = metal
	return mat


# ==============================================================================
# SHARED MATERIALS & PROCEDURAL IMAGETEXTURES
# ==============================================================================
func _ensure_materials() -> void:
	if _materials_ready:
		return
	_materials_ready = true

	# Terrace architectural stone slab
	_mat_terrace_stone = StandardMaterial3D.new()
	_mat_terrace_stone.albedo_texture = _create_terrace_stone_texture()
	_mat_terrace_stone.uv1_scale = Vector3(11.0, 9.0, 1.0)
	_mat_terrace_stone.roughness = 0.84
	_mat_terrace_stone.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	_mat_terrace_trim = _make_standard_mat(Color("#7c8594"), 0.72, 0.15)

	# Continuous warm honey-oak hardwood plank floor
	_mat_wood_floor = StandardMaterial3D.new()
	_mat_wood_floor.albedo_texture = _create_hardwood_plank_texture()
	_mat_wood_floor.uv1_scale = Vector3(8.0, 6.0, 1.0)
	_mat_wood_floor.roughness = 0.58
	_mat_wood_floor.metallic_specular = 0.30
	_mat_wood_floor.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC

	# Perimeter walls, baseboards & windows
	_mat_wall_white = _make_standard_mat(Color("#d4d0c8"), 0.86, 0.0)
	_mat_wall_cap = _make_standard_mat(Color("#bfc5ce"), 0.72, 0.05)
	_mat_baseboard = _make_standard_mat(Color("#9fa7b2"), 0.78, 0.0)
	_mat_curb_white = _make_standard_mat(Color("#d5d9e0"), 0.76, 0.0)
	_mat_window_frame = _make_standard_mat(Color("#9aa6b5"), 0.48, 0.35)
	_mat_window_sill = _make_standard_mat(Color("#f4f6f9"), 0.55, 0.0)
	_mat_window_glass = StandardMaterial3D.new()
	_mat_window_glass.albedo_color = Color("#cce5f7")
	_mat_window_glass.roughness = 0.12
	_mat_window_glass.metallic = 0.10
	_mat_window_glass.emission_enabled = true
	_mat_window_glass.emission = Color("#bfe1fa")
	_mat_window_glass.emission_energy_multiplier = 0.32

	# Interior dividers: teal acoustic felt & frosted glass
	_mat_teal_acoustic = StandardMaterial3D.new()
	_mat_teal_acoustic.albedo_texture = _create_acoustic_felt_texture()
	_mat_teal_acoustic.uv1_scale = Vector3(3.0, 2.0, 1.0)
	_mat_teal_acoustic.roughness = 0.90
	_mat_teal_acoustic.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	_mat_aluminum = _make_standard_mat(Color("#cfd6de"), 0.34, 0.65)

	_mat_frosted_glass = StandardMaterial3D.new()
	_mat_frosted_glass.albedo_color = Color(0.84, 0.90, 0.96, 0.62)
	_mat_frosted_glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_mat_frosted_glass.roughness = 0.30
	_mat_frosted_glass.metallic_specular = 0.55
	_mat_glass_frame = _make_standard_mat(Color("#dde2ea"), 0.44, 0.18)

	# Balcony glass & dark metal handrailings & teak bench wood
	_mat_balcony_glass = StandardMaterial3D.new()
	_mat_balcony_glass.albedo_color = Color(0.78, 0.90, 0.98, 0.30)
	_mat_balcony_glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_mat_balcony_glass.roughness = 0.10
	_mat_balcony_glass.metallic_specular = 0.80
	_mat_dark_steel = _make_standard_mat(Color("#2d333d"), 0.42, 0.68)
	_mat_bench_wood = _make_standard_mat(Color("#b67d4b"), 0.66, 0.0)

	# Workstations, monitors & ergonomic chairs
	_mat_desk_charcoal = _make_standard_mat(Color("#2a2f38"), 0.62, 0.06)
	_mat_desk_exec = _make_standard_mat(Color("#8f6e52"), 0.50, 0.02)
	_mat_desk_mat = _make_standard_mat(Color("#1d2129"), 0.88, 0.0)
	_mat_silver_metal = _make_standard_mat(Color("#c7cdd6"), 0.30, 0.72)
	_mat_monitor_back = _make_standard_mat(Color("#eef1f5"), 0.36, 0.12)
	_mat_monitor_bezel = _make_standard_mat(Color("#1f242c"), 0.46, 0.12)
	_mat_chair_black = _make_standard_mat(Color("#22262e"), 0.72, 0.04)
	_mat_chair_mesh = _make_standard_mat(Color("#2c313b"), 0.86, 0.02)

	var active_tex: ImageTexture = _create_monitor_screen_texture("working")
	_mat_screen_active = StandardMaterial3D.new()
	_mat_screen_active.albedo_texture = active_tex
	_mat_screen_active.emission_enabled = true
	_mat_screen_active.emission_texture = active_tex
	_mat_screen_active.emission_energy_multiplier = 1.45
	_mat_screen_active.roughness = 0.18
	_mat_screen_active.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR

	var waiting_tex: ImageTexture = _create_monitor_screen_texture("waiting")
	_mat_screen_waiting = StandardMaterial3D.new()
	_mat_screen_waiting.albedo_texture = waiting_tex
	_mat_screen_waiting.emission_enabled = true
	_mat_screen_waiting.emission_texture = waiting_tex
	_mat_screen_waiting.emission_energy_multiplier = 1.25
	_mat_screen_waiting.roughness = 0.20
	_mat_screen_waiting.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR

	var error_tex: ImageTexture = _create_monitor_screen_texture("error")
	_mat_screen_error = StandardMaterial3D.new()
	_mat_screen_error.albedo_texture = error_tex
	_mat_screen_error.emission_enabled = true
	_mat_screen_error.emission_texture = error_tex
	_mat_screen_error.emission_energy_multiplier = 1.40
	_mat_screen_error.roughness = 0.20
	_mat_screen_error.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR

	var standby_tex: ImageTexture = _create_monitor_screen_texture("idle")
	_mat_screen_standby = StandardMaterial3D.new()
	_mat_screen_standby.albedo_texture = standby_tex
	_mat_screen_standby.emission_enabled = true
	_mat_screen_standby.emission_texture = standby_tex
	_mat_screen_standby.emission_energy_multiplier = 0.12
	_mat_screen_standby.roughness = 0.24
	_mat_screen_standby.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR

	_mat_desk_glow_active = StandardMaterial3D.new()
	_mat_desk_glow_active.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_mat_desk_glow_active.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_mat_desk_glow_active.albedo_color = Color(0.28, 0.86, 0.96, 0.34)
	_mat_desk_glow_active.emission_enabled = true
	_mat_desk_glow_active.emission = Color(0.26, 0.88, 0.96)
	_mat_desk_glow_active.emission_energy_multiplier = 1.25

	_mat_desk_glow_waiting = StandardMaterial3D.new()
	_mat_desk_glow_waiting.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_mat_desk_glow_waiting.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_mat_desk_glow_waiting.albedo_color = Color(0.95, 0.68, 0.20, 0.36)
	_mat_desk_glow_waiting.emission_enabled = true
	_mat_desk_glow_waiting.emission = Color(0.96, 0.68, 0.22)
	_mat_desk_glow_waiting.emission_energy_multiplier = 1.20

	_mat_desk_glow_error = StandardMaterial3D.new()
	_mat_desk_glow_error.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_mat_desk_glow_error.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_mat_desk_glow_error.albedo_color = Color(0.94, 0.28, 0.36, 0.42)
	_mat_desk_glow_error.emission_enabled = true
	_mat_desk_glow_error.emission = Color(0.96, 0.26, 0.34)
	_mat_desk_glow_error.emission_energy_multiplier = 1.35

	_mat_desk_glow_standby = StandardMaterial3D.new()
	_mat_desk_glow_standby.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_mat_desk_glow_standby.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_mat_desk_glow_standby.albedo_color = Color(0.12, 0.15, 0.20, 0.04)

	# Lounge furniture, vending, espresso, water cooler
	_mat_leather_black = _make_standard_mat(Color("#22262e"), 0.44, 0.08)
	_mat_leather_sheen = _make_standard_mat(Color("#2a2f39"), 0.38, 0.10)
	_mat_white_gloss = _make_standard_mat(Color("#f4f6f9"), 0.24, 0.05)
	_mat_chrome = _make_standard_mat(Color("#dce2ea"), 0.18, 0.86)
	_mat_dark_plastic = _make_standard_mat(Color("#232730"), 0.56, 0.08)
	_mat_lime_green = _make_standard_mat(Color("#78d64b"), 0.34, 0.08)

	var vend_tex: ImageTexture = _create_vending_front_texture()
	_mat_vending_front = StandardMaterial3D.new()
	_mat_vending_front.albedo_texture = vend_tex
	_mat_vending_front.emission_enabled = true
	_mat_vending_front.emission_texture = vend_tex
	_mat_vending_front.emission_energy_multiplier = 0.42
	_mat_vending_front.roughness = 0.22
	_mat_vending_front.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR

	_mat_water_jug = StandardMaterial3D.new()
	_mat_water_jug.albedo_color = Color(0.52, 0.84, 0.98, 0.58)
	_mat_water_jug.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_mat_water_jug.roughness = 0.12
	_mat_water_jug.metallic_specular = 0.85

	_mat_coffee_dark = _make_standard_mat(Color("#361b0e"), 0.20, 0.0)
	_mat_carafe_glass = StandardMaterial3D.new()
	_mat_carafe_glass.albedo_color = Color(0.88, 0.95, 1.0, 0.32)
	_mat_carafe_glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_mat_carafe_glass.roughness = 0.10

	# Greenery & planters
	_mat_planter_wood = _make_standard_mat(Color("#a87749"), 0.62, 0.0)
	_mat_soil = _make_standard_mat(Color("#473526"), 0.95, 0.0)
	_mat_pot_dark = _make_standard_mat(Color("#2c323b"), 0.58, 0.06)
	_mat_pot_rim = _make_standard_mat(Color("#3a424e"), 0.52, 0.08)
	_mat_stem_wood = _make_standard_mat(Color("#6b4c32"), 0.86, 0.0)
	_mat_leaf_a = _make_standard_mat(Color("#3d8c45"), 0.68, 0.0)
	_mat_leaf_b = _make_standard_mat(Color("#4fa856"), 0.64, 0.0)
	_mat_leaf_c = _make_standard_mat(Color("#6bc265"), 0.62, 0.0)

	# Chill corner rug, TV, pizza & floor lamp
	_mat_scandi_rug = StandardMaterial3D.new()
	_mat_scandi_rug.albedo_texture = _create_scandi_rug_texture()
	_mat_scandi_rug.roughness = 0.94
	_mat_scandi_rug.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC

	var tv_tex: ImageTexture = _create_racing_tv_texture()
	_mat_tv_screen = StandardMaterial3D.new()
	_mat_tv_screen.albedo_texture = tv_tex
	_mat_tv_screen.emission_enabled = true
	_mat_tv_screen.emission_texture = tv_tex
	_mat_tv_screen.emission_energy_multiplier = 1.15
	_mat_tv_screen.roughness = 0.16
	_mat_tv_screen.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR

	_mat_pizza_box = _make_standard_mat(Color("#d9b584"), 0.86, 0.0)
	_mat_pizza_stamp = _make_standard_mat(Color("#c94238"), 0.82, 0.0)
	_mat_lamp_red = _make_standard_mat(Color("#d9423a"), 0.36, 0.12)
	_mat_brass = _make_standard_mat(Color("#d4b16a"), 0.26, 0.78)
	_mat_lamp_bulb = StandardMaterial3D.new()
	_mat_lamp_bulb.albedo_color = Color("#fff4cf")
	_mat_lamp_bulb.emission_enabled = true
	_mat_lamp_bulb.emission = Color("#ffe7a6")
	_mat_lamp_bulb.emission_energy_multiplier = 1.8

	_mat_red_accent = _make_standard_mat(Color("#e04646"), 0.36, 0.15)
	_mat_blue_accent = StandardMaterial3D.new()
	_mat_blue_accent.albedo_color = Color("#3ca4f5")
	_mat_blue_accent.emission_enabled = true
	_mat_blue_accent.emission = Color("#3ca4f5")
	_mat_blue_accent.emission_energy_multiplier = 0.9

	# 3D Steam puff billboard particle material
	_mat_steam_particle = StandardMaterial3D.new()
	_mat_steam_particle.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_mat_steam_particle.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_mat_steam_particle.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	_mat_steam_particle.billboard_keep_scale = true
	_mat_steam_particle.vertex_color_use_as_albedo = true
	_mat_steam_particle.albedo_texture = _create_steam_puff_texture()
	_mat_steam_particle.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED


func _create_hardwood_plank_texture() -> ImageTexture:
	var w: int = 256
	var h: int = 256
	var img: Image = Image.create_empty(w, h, false, Image.FORMAT_RGBA8)

	var palette: Array[Color] = [
		Color("#9d7349"),
		Color("#916840"),
		Color("#a87e54"),
		Color("#865e38"),
	]
	var seam_col: Color = Color("#654325")
	var row_h: int = 32 # 256 / 8 = 32 px per plank row
	var row_offsets: Array[int] = [18, 114, 56, 176, 92, 212, 34, 146]
	var row_step: int = 128 # 2 planks per 256px tile width for seamless wrap

	for y: int in range(h):
		var row_idx: int = y >> 5
		var ly: int = y % row_h
		var joint_off: int = row_offsets[row_idx % row_offsets.size()]
		var is_h_seam: bool = (ly == 0)
		var is_h_bevel: bool = (ly == 1)

		for x: int in range(w):
			var shifted_x: int = (x + joint_off) % w
			var plank_id: int = shifted_x >> 7
			var lx: int = shifted_x % row_step
			var is_v_seam: bool = (lx == 0)

			var seed_idx: int = (row_idx * 5 + plank_id * 3) % palette.size()
			var base: Color = palette[seed_idx]

			# Fine horizontal wood grain fibers
			var fx: float = float(x) * 0.049087 # 2*PI / 128 for seamless tiling
			var fy: float = float(ly) * 0.58 + float(plank_id) * 1.9 + float(row_idx) * 0.7
			var grain: float = sin(fy + sin(fx * 2.0 + float(row_idx)) * 1.4) * 0.028
			var fine: float = sin(float(ly) * 1.95 + sin(fx * 4.0) * 0.8) * 0.014
			var tone: float = grain + fine

			var col: Color = Color(
				clampf(base.r + tone, 0.0, 1.0),
				clampf(base.g + tone * 0.92, 0.0, 1.0),
				clampf(base.b + tone * 0.80, 0.0, 1.0),
				1.0
			)

			if is_h_seam or is_v_seam:
				col = col.lerp(seam_col, 0.72)
			elif is_h_bevel:
				col = col.lightened(0.05)

			img.set_pixel(x, y, col)

	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)


func _create_terrace_stone_texture() -> ImageTexture:
	var size_px: int = 128
	var img: Image = Image.create_empty(size_px, size_px, false, Image.FORMAT_RGBA8)
	var base_col: Color = Color("#d5dbe3")
	var joint_col: Color = Color("#bcc3ce")

	for y: int in range(size_px):
		var is_hy: bool = (y == 0 or y == 64)
		for x: int in range(size_px):
			var is_vx: bool = (x == 0 or x == 64)
			var n: float = sin(float(x) * 0.37 + float(y) * 0.51) * cos(float(x) * 0.19 - float(y) * 0.43) * 0.016
			var c: Color = Color(
				clampf(base_col.r + n, 0.0, 1.0),
				clampf(base_col.g + n, 0.0, 1.0),
				clampf(base_col.b + n, 0.0, 1.0),
				1.0
			)
			if is_hy or is_vx:
				c = joint_col
			img.set_pixel(x, y, c)

	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)


func _create_acoustic_felt_texture() -> ImageTexture:
	var size_px: int = 64
	var img: Image = Image.create_empty(size_px, size_px, false, Image.FORMAT_RGBA8)
	var base_col: Color = Color("#6ba9ba")

	for y: int in range(size_px):
		for x: int in range(size_px):
			var rib: float = sin(float(x) * 0.785398) * 0.022
			var felt: float = sin(float(x) * 1.7 + float(y) * 2.3) * 0.012
			var c: Color = Color(
				clampf(base_col.r + rib + felt, 0.0, 1.0),
				clampf(base_col.g + rib + felt, 0.0, 1.0),
				clampf(base_col.b + rib + felt, 0.0, 1.0),
				1.0
			)
			img.set_pixel(x, y, c)

	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)


func _create_scandi_rug_texture() -> ImageTexture:
	var w: int = 128
	var h: int = 104
	var img: Image = Image.create_empty(w, h, false, Image.FORMAT_RGBA8)

	var cream: Color = Color("#ede7dc")
	var cream_alt: Color = Color("#e3dbcd")
	var teal: Color = Color("#5d8f9e")
	var coral: Color = Color("#d97859")
	var ochre: Color = Color("#d9a74a")
	var slate: Color = Color("#415261")

	for y: int in range(h):
		for x: int in range(w):
			var weave: bool = ((x + y) % 2 == 0)
			var c: Color = cream if weave else cream_alt

			# Outer decorative border band
			if x < 6 or x >= w - 6 or y < 6 or y >= h - 6:
				c = teal if (((x >> 2) + (y >> 2)) % 2 == 0) else cream_alt
			elif x == 8 or x == w - 9 or y == 8 or y == h - 9:
				c = slate
			else:
				# Geometric Scandinavian diamond & chevron weave
				var gx: int = (x - 10) % 24
				var gy: int = (y - 10) % 24
				var dx: int = absi(gx - 12)
				var dy: int = absi(gy - 12)
				var manh: int = dx + dy
				if manh == 10 or manh == 11:
					c = teal
				elif manh == 5 or manh == 6:
					var cell_parity: int = int(floor(float(x) / 24.0)) + int(floor(float(y) / 24.0))
					c = coral if (cell_parity % 2 == 0) else ochre
				elif manh <= 2:
					c = slate

			img.set_pixel(x, y, c)

	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)


func _create_racing_tv_texture() -> ImageTexture:
	var w: int = 160
	var h: int = 96
	var img: Image = Image.create_empty(w, h, false, Image.FORMAT_RGBA8)

	var horizon_y: int = 40
	for y: int in range(h):
		for x: int in range(w):
			var c: Color = Color("#55b9ff")
			if y < horizon_y:
				# Vibrant sunlit coastal sky gradient
				var t: float = float(y) / float(horizon_y)
				c = Color("#399ef5").lerp(Color("#a8e6ff"), t)
				# Warm sun on upper right
				var sun_d: float = Vector2(float(x) - 128.0, float(y) - 14.0).length()
				if sun_d < 7.5:
					c = Color("#fff29c")
				elif sun_d < 12.0:
					c = c.lerp(Color("#ffe28a"), 0.45)
				# Fluffy clouds
				var cloud_a: float = Vector2((float(x) - 34.0) * 0.55, float(y) - 14.0).length()
				var cloud_b: float = Vector2((float(x) - 82.0) * 0.50, float(y) - 18.0).length()
				if cloud_a < 7.2 or cloud_b < 6.4:
					c = Color("#ffffff")
				# Distant coastal green hills on left
				var hill_h: float = 38.0 - maxf(0.0, 12.0 - absf(float(x) - 24.0) * 0.38)
				if float(y) > hill_h and x < 68:
					c = Color("#3da370")
			else:
				# Perspective racing highway + ocean & sandy coast!
				var p: float = float(y - horizon_y) / float(h - horizon_y)
				var road_cx: float = 80.0 + sin(p * 2.1) * 10.0 * (1.0 - p)
				var road_half_w: float = lerpf(8.0, 56.0, p)
				var dist_road: float = absf(float(x) - road_cx)
				var stripe_band: bool = ((int(p * 14.0) % 2) == 0)

				if dist_road < road_half_w:
					# Asphalt surface
					c = Color("#383e4a") if stripe_band else Color("#404754")
					# Dashed yellow center line
					if dist_road < lerpf(0.8, 2.5, p) and stripe_band:
						c = Color("#ffd54f")
				elif dist_road < road_half_w + lerpf(2.0, 6.5, p):
					# Red & white racing curbs
					c = Color("#e84141") if stripe_band else Color("#f7f9fc")
				elif float(x) > road_cx:
					# Right side: sandy beach & sparkling turquoise ocean
					if dist_road < road_half_w + lerpf(10.0, 26.0, p):
						c = Color("#f2d085")
					else:
						c = Color("#1fa8cc") if ((x + y) % 7 != 0) else Color("#7ce5f7")
				else:
					# Left side: sunlit coastal grass verge
					c = Color("#54b862") if stripe_band else Color("#47a656")

			img.set_pixel(x, y, c)

	# Sleek red sports car in lower center
	_fill_img_rect(img, 64, 70, 32, 13, Color("#e6353b"))
	_fill_img_rect(img, 69, 64, 22, 7, Color("#243142")) # Rear windshield
	_fill_img_rect(img, 66, 75, 6, 3, Color("#ffae33")) # Left taillight
	_fill_img_rect(img, 88, 75, 6, 3, Color("#ffae33")) # Right taillight
	_fill_img_rect(img, 65, 82, 7, 5, Color("#1b1f26")) # Left tire
	_fill_img_rect(img, 88, 82, 7, 5, Color("#1b1f26")) # Right tire
	# Crisp miniature racing HUD bars at top corners
	_fill_img_rect(img, 6, 5, 24, 5, Color("#1b2636"))
	_fill_img_rect(img, 8, 6, 16, 3, Color("#49e6a0"))
	_fill_img_rect(img, 130, 5, 24, 5, Color("#1b2636"))
	_fill_img_rect(img, 132, 6, 18, 3, Color("#ffcf4a"))

	return ImageTexture.create_from_image(img)


func _create_vending_front_texture() -> ImageTexture:
	var w: int = 128
	var h: int = 192
	var img: Image = Image.create_empty(w, h, false, Image.FORMAT_RGBA8)

	# Clean off-white bezel background
	_fill_img_rect(img, 0, 0, w, h, Color("#eff3f7"))
	# Lime-green brand header stripe
	_fill_img_rect(img, 4, 4, w - 8, 12, Color("#78d64b"))
	_fill_img_rect(img, 12, 8, 42, 4, Color("#ffffff"))

	# Dark glass display cabinet (left 70%)
	_fill_img_rect(img, 8, 22, 82, 114, Color("#1f2833"))

	# 5 stocked snack & drink shelves inside display window
	var item_cols: Array[Color] = [
		Color("#ef476f"), Color("#ffd166"), Color("#06d6a0"),
		Color("#118ab2"), Color("#f78c6b"), Color("#9b5de5"),
		Color("#ff9f1c"), Color("#2ec4b6"),
	]
	for shelf: int in range(5):
		var sy: int = 38 + shelf * 21
		# Metallic shelf rail & price tag strip
		_fill_img_rect(img, 10, sy + 2, 78, 3, Color("#cbd3de"))
		for col_i: int in range(5):
			var ix: int = 13 + col_i * 15
			var icol: Color = item_cols[(shelf * 3 + col_i) % item_cols.size()]
			if shelf < 3:
				# Colorful snack bags
				_fill_img_rect(img, ix, sy - 12, 11, 13, icol)
				_fill_img_rect(img, ix + 2, sy - 9, 7, 4, Color("#ffffff"))
			else:
				# Soda cans & juice bottles
				_fill_img_rect(img, ix + 2, sy - 13, 8, 14, icol)
				_fill_img_rect(img, ix + 4, sy - 15, 4, 2, Color("#dde4ec"))

	# Subtle diagonal glass sheen across display window
	for y: int in range(24, 134):
		var sx: int = 14 + ((y - 24) >> 1)
		if sx < 84:
			var cur: Color = img.get_pixel(sx, y)
			img.set_pixel(sx, y, cur.lightened(0.18))
			if sx + 1 < 84:
				img.set_pixel(sx + 1, y, img.get_pixel(sx + 1, y).lightened(0.10))

	# Right control panel: glowing cyan display, numeric keypad & coin slot
	_fill_img_rect(img, 96, 26, 24, 92, Color("#2c3440"))
	_fill_img_rect(img, 99, 32, 18, 9, Color("#1c3a47"))
	_fill_img_rect(img, 101, 35, 12, 3, Color("#4bf0d5")) # LED readout
	# 3x4 keypad buttons
	for ky: int in range(4):
		for kx: int in range(3):
			_fill_img_rect(img, 100 + kx * 6, 48 + ky * 7, 4, 5, Color("#cfd8e3"))
	# Coin slot & green status light
	_fill_img_rect(img, 102, 82, 12, 14, Color("#1b2029"))
	_fill_img_rect(img, 107, 85, 2, 7, Color("#7d8794"))
	_fill_img_rect(img, 104, 102, 8, 6, Color("#78d64b"))

	# Bottom recessed dark dispenser flap
	_fill_img_rect(img, 10, 146, 108, 36, Color("#1f242c"))
	_fill_img_rect(img, 14, 150, 100, 28, Color("#14181f"))
	_fill_img_rect(img, 36, 156, 56, 4, Color("#495363")) # PUSH bar highlight

	return ImageTexture.create_from_image(img)


func _create_monitor_screen_texture(state: String) -> ImageTexture:
	var w: int = 96
	var h: int = 64
	var img: Image = Image.create_empty(w, h, false, Image.FORMAT_RGBA8)

	if state == "waiting":
		# Warm amber attention dashboard
		_fill_img_rect(img, 0, 0, w, h, Color("#241b0d"))
		_fill_img_rect(img, 0, 0, w, 7, Color("#4a3414"))
		_fill_img_rect(img, 4, 2, 3, 3, Color("#ffd166"))
		_fill_img_rect(img, 9, 2, 3, 3, Color("#f5a623"))
		_fill_img_rect(img, 0, 7, 18, h - 7, Color("#2f2210"))
		for i: int in range(5):
			_fill_img_rect(img, 3, 12 + i * 8, 11, 3, Color("#e5a12c"))
		for r: int in range(5):
			var lw: int = 28 + ((r * 11) % 30)
			_fill_img_rect(img, 24, 14 + r * 8, lw, 3, Color("#ffd166") if (r % 2 == 0) else Color("#f2a93b"))
		_fill_img_rect(img, 68, 22, 18, 18, Color("#f5b841"))
		_fill_img_rect(img, 75, 25, 4, 8, Color("#241b0d"))
		_fill_img_rect(img, 75, 35, 4, 3, Color("#241b0d"))
		return ImageTexture.create_from_image(img)

	if state == "error":
		# High-visibility red alert dashboard
		_fill_img_rect(img, 0, 0, w, h, Color("#291015"))
		_fill_img_rect(img, 0, 0, w, 7, Color("#5c1b24"))
		_fill_img_rect(img, 4, 2, 3, 3, Color("#ff5c6c"))
		_fill_img_rect(img, 9, 2, 3, 3, Color("#ff858f"))
		_fill_img_rect(img, 0, 7, 18, h - 7, Color("#36141b"))
		for i: int in range(5):
			_fill_img_rect(img, 3, 12 + i * 8, 11, 3, Color("#e85a68"))
		for r: int in range(5):
			var lw: int = 26 + ((r * 13) % 32)
			_fill_img_rect(img, 24, 14 + r * 8, lw, 3, Color("#ff6b78") if (r % 2 == 0) else Color("#ff9aa2"))
		_fill_img_rect(img, 68, 22, 18, 18, Color("#ff5263"))
		_fill_img_rect(img, 71, 29, 12, 4, Color("#291015"))
		return ImageTexture.create_from_image(img)

	if state != "working":
		_fill_img_rect(img, 0, 0, w, h, Color("#171e29"))
		_fill_img_rect(img, 42, 28, 12, 8, Color("#232e3f"))
		return ImageTexture.create_from_image(img)

	# Vibrant tech IDE / telemetry dashboard screen (working)
	_fill_img_rect(img, 0, 0, w, h, Color("#0f2036"))
	# Top title bar
	_fill_img_rect(img, 0, 0, w, 7, Color("#173354"))
	_fill_img_rect(img, 4, 2, 3, 3, Color("#ff6b6b"))
	_fill_img_rect(img, 9, 2, 3, 3, Color("#ffd166"))
	_fill_img_rect(img, 14, 2, 3, 3, Color("#4be8a8"))
	# Left sidebar
	_fill_img_rect(img, 0, 7, 18, h - 7, Color("#142b47"))
	for i: int in range(6):
		_fill_img_rect(img, 3, 12 + i * 7, 11, 3, Color("#46b6e8"))
	# Code / task lines & mini live chart bars
	var line_cols: Array[Color] = [
		Color("#40e8ff"), Color("#56f0b0"), Color("#7ab8ff"),
		Color("#ffd166"), Color("#40e8ff"), Color("#56f0b0"),
	]
	for r: int in range(6):
		var lw: int = 24 + ((r * 13) % 34)
		_fill_img_rect(img, 24, 12 + r * 6, lw, 3, line_cols[r])
	# Bright mini metric bars in lower right
	var bar_hs: Array[int] = [10, 16, 12, 20, 15, 22]
	for b: int in range(bar_hs.size()):
		var bh: int = bar_hs[b]
		var bcol: Color = Color("#45e8c2") if (b % 2 == 0) else Color("#3dc4ff")
		_fill_img_rect(img, 64 + b * 5, 58 - bh, 3, bh, bcol)

	return ImageTexture.create_from_image(img)


func _create_steam_puff_texture() -> ImageTexture:
	var size_px: int = 32
	var img: Image = Image.create_empty(size_px, size_px, false, Image.FORMAT_RGBA8)
	var center: float = (float(size_px) - 1.0) * 0.5
	var max_dist: float = float(size_px) * 0.5

	for y: int in range(size_px):
		for x: int in range(size_px):
			var dx: float = float(x) - center
			var dy: float = float(y) - center
			var dist_norm: float = clampf(sqrt(dx * dx + dy * dy) / max_dist, 0.0, 1.0)
			var falloff: float = pow(1.0 - dist_norm, 2.0)
			img.set_pixel(x, y, Color(1.0, 1.0, 1.0, falloff))

	return ImageTexture.create_from_image(img)


func _fill_img_rect(img: Image, rx: int, ry: int, rw: int, rh: int, col: Color) -> void:
	var max_x: int = mini(img.get_width(), rx + rw)
	var max_y: int = mini(img.get_height(), ry + rh)
	var start_x: int = maxi(0, rx)
	var start_y: int = maxi(0, ry)
	for y: int in range(start_y, max_y):
		for x: int in range(start_x, max_x):
			img.set_pixel(x, y, col)
