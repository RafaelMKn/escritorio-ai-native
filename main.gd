extends Node3D

const COFFEE_BELL_COOLDOWN_SEC: float = 10.0
const CAMERA_PAN_SPEED: float = 12.0
const DRAG_THRESHOLD_PX: float = 8.0
const DEFAULT_CAM_TARGET: Vector3 = Vector3(0.0, 0.0, 0.25)
const CAM_OFFSET: Vector3 = Vector3(24.0, 21.5, 24.0)
const BASE_ORTHO_SIZE: float = 18.5
const MIN_ORTHO_SIZE: float = 9.0
const MAX_ORTHO_SIZE: float = 27.0

var _rooms: Array[Dictionary] = []
var _room_map: Dictionary = {}
var _agent_infos: Array[Dictionary] = []
var _coffee_spots: Array[Vector3] = []

var _world: OfficeWorld = null
var _agents_root: Node3D = null
var _agents: Array[AgentActor] = []
var _cam_pivot: Node3D = null
var _camera: Camera3D = null
var _sfx: SoundFX = null
var _hud: HudUI = null

var _game_state: String = "start" # start, playing, won, lost
var _selected_agent: AgentActor = null
var _hovered_agent: AgentActor = null

var _elapsed_work_sec: float = 0.0
var _speed_mult: float = 1.0
var _last_nonzero_speed: float = 1.0
var _bell_cooldown: float = 0.0
var _deliveries: int = 0
var _coffees: int = 0
var _visits: int = 0
var _opening_choreo_done: bool = false
var _hud_refresh_accum: float = 0.0
var _desk_sync_accum: float = 0.0

var _target_cam_pos: Vector3 = DEFAULT_CAM_TARGET
var _target_ortho_size: float = BASE_ORTHO_SIZE
var _dragging: bool = false
var _drag_moved: bool = false
var _drag_start_screen: Vector2 = Vector2.ZERO
var _drag_last_ground: Vector3 = Vector3.ZERO


func _ready() -> void:
	randomize()
	_register_input_actions()

	_rooms = OfficeData.get_rooms()
	_room_map = OfficeData.get_room_map()
	_agent_infos = OfficeData.get_agents()
	_coffee_spots = OfficeData.get_coffee_spots()

	_build_lighting_and_camera()

	_world = OfficeWorld.new()
	_world.name = "OfficeWorld"
	add_child(_world)
	_world.setup(_rooms, _agent_infos)

	_agents_root = Node3D.new()
	_agents_root.name = "Agents"
	add_child(_agents_root)

	_sfx = SoundFX.new()
	_sfx.name = "SoundFX"
	add_child(_sfx)

	_hud = HudUI.new()
	_hud.name = "HudUI"
	add_child(_hud)
	_connect_hud_signals()

	get_viewport().size_changed.connect(_on_viewport_resized)
	_spawn_agents()
	_reset_camera_to_fit()
	_sync_active_desks()
	_hud.show_start_screen()
	_hud.update_agent_badges([])
	print("state=start agents=%d rooms=%d" % [_agents.size(), _rooms.size()])


func _build_lighting_and_camera() -> void:
	var env: Environment = Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("#b8c0cb")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("#e8eef6")
	env.ambient_light_energy = 0.36
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.tonemap_exposure = 0.94

	var world_env: WorldEnvironment = WorldEnvironment.new()
	world_env.name = "WorldEnvironment"
	world_env.environment = env
	add_child(world_env)

	var sun: DirectionalLight3D = DirectionalLight3D.new()
	sun.name = "SunLight"
	sun.light_color = Color("#fff3df")
	sun.light_energy = 0.88
	sun.shadow_enabled = true
	sun.shadow_blur = 2.0
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	sun.directional_shadow_max_distance = 75.0
	sun.shadow_bias = 0.035
	sun.rotation_degrees = Vector3(-48.0, 28.0, 0.0)
	add_child(sun)

	var fill: DirectionalLight3D = DirectionalLight3D.new()
	fill.name = "FillLight"
	fill.light_color = Color("#d2e4ff")
	fill.light_energy = 0.16
	fill.shadow_enabled = false
	fill.rotation_degrees = Vector3(-35.0, -140.0, 0.0)
	add_child(fill)

	_cam_pivot = Node3D.new()
	_cam_pivot.name = "CameraPivot"
	_cam_pivot.position = DEFAULT_CAM_TARGET
	add_child(_cam_pivot)

	_camera = Camera3D.new()
	_camera.name = "IsometricCamera"
	_camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	_camera.size = BASE_ORTHO_SIZE
	_camera.near = 0.5
	_camera.far = 120.0
	_camera.current = true
	_cam_pivot.add_child(_camera)
	_camera.position = CAM_OFFSET
	_camera.look_at(_cam_pivot.global_position, Vector3.UP)


func _register_input_actions() -> void:
	_add_key_action("cam_left", [KEY_A, KEY_LEFT])
	_add_key_action("cam_right", [KEY_D, KEY_RIGHT])
	_add_key_action("cam_up", [KEY_W, KEY_UP])
	_add_key_action("cam_down", [KEY_S, KEY_DOWN])
	_add_key_action("coffee_bell", [KEY_SPACE])
	_add_key_action("toggle_speed", [KEY_F, KEY_TAB])
	_add_key_action("pause_toggle", [KEY_P])
	_add_key_action("cmd_coffee", [KEY_C])
	_add_key_action("cmd_visit", [KEY_V])
	_add_key_action("cmd_work", [KEY_T])
	_add_key_action("confirm_action", [KEY_ENTER, KEY_KP_ENTER])
	_add_key_action("cancel_select", [KEY_ESCAPE])


func _add_key_action(action_name: String, keys: Array[Key]) -> void:
	if not InputMap.has_action(action_name):
		InputMap.add_action(action_name)
	for key_code: Key in keys:
		var ev: InputEventKey = InputEventKey.new()
		ev.physical_keycode = key_code
		InputMap.action_add_event(action_name, ev)


func _connect_hud_signals() -> void:
	_hud.start_pressed.connect(_start_game)
	_hud.restart_pressed.connect(_start_game)
	_hud.speed_selected.connect(_set_speed)
	_hud.coffee_bell_pressed.connect(_trigger_coffee_bell)
	_hud.action_coffee_pressed.connect(_command_selected_coffee)
	_hud.action_visit_pressed.connect(_command_selected_visit)
	_hud.action_work_pressed.connect(_command_selected_work)
	_hud.close_selection_pressed.connect(_clear_selection)
	_hud.agent_badge_clicked.connect(_on_agent_badge_clicked)
	_hud.zoom_in_pressed.connect(func() -> void: _adjust_zoom(0.86))
	_hud.zoom_out_pressed.connect(func() -> void: _adjust_zoom(1.16))
	_hud.reset_camera_pressed.connect(_reset_camera_to_fit)


func _spawn_agents() -> void:
	for child: Node in _agents_root.get_children():
		child.queue_free()
	_agents.clear()
	_selected_agent = null
	_hovered_agent = null

	for info: Dictionary in _agent_infos:
		var actor: AgentActor = AgentActor.new()
		actor.name = "Agent_" + str(info.get("id", ""))
		_agents_root.add_child(actor)
		actor.setup(info, _room_map, _rooms)
		actor.delivery_completed.connect(_on_agent_delivery)
		actor.coffee_taken.connect(_on_agent_coffee)
		actor.visit_completed.connect(_on_agent_visit)
		actor.burnout_triggered.connect(_on_agent_burnout)
		actor.chatter_blip.connect(_on_agent_chatter)
		_agents.append(actor)


func _start_game() -> void:
	_sfx.play_click()
	_game_state = "playing"
	_elapsed_work_sec = 0.0
	_speed_mult = 1.0
	_last_nonzero_speed = 1.0
	_bell_cooldown = 0.0
	_deliveries = 0
	_coffees = 0
	_visits = 0
	_opening_choreo_done = false
	_hud_refresh_accum = 0.0
	_desk_sync_accum = 0.0

	_spawn_agents()
	_world.set_highlighted_room("")
	_sync_active_desks()
	_reset_camera_to_fit()
	_hud.show_playing_hud()
	_hud.update_selected_agent({})
	_refresh_hud()
	_update_agent_badges()
	print("state=playing deliveries=0 mood=%d" % _compute_team_mood())


func _process(delta: float) -> void:
	_update_camera_motion(delta)

	if _game_state != "playing":
		return

	if _bell_cooldown > 0.0:
		_bell_cooldown = maxf(0.0, _bell_cooldown - delta)

	var sim_dt: float = delta * _speed_mult
	if sim_dt > 0.0:
		_elapsed_work_sec += sim_dt

		if not _opening_choreo_done and _elapsed_work_sec >= 0.8:
			_opening_choreo_done = true
			_run_opening_choreography()

		for actor: AgentActor in _agents:
			if is_instance_valid(actor):
				actor.tick_simulation(sim_dt, _agents, _coffee_spots)

	_desk_sync_accum += delta
	if _desk_sync_accum >= 0.2:
		_desk_sync_accum = 0.0
		_sync_active_desks()

	_hud_refresh_accum += delta
	if _hud_refresh_accum >= 0.12:
		_hud_refresh_accum = 0.0
		_refresh_hud()

	_update_agent_badges()
	_check_end_conditions()


func _run_opening_choreography() -> void:
	if _agents.size() >= 1 and is_instance_valid(_agents[0]):
		_agents[0].command_go_coffee(_coffee_spots)
	if _agents.size() >= 3 and is_instance_valid(_agents[1]) and is_instance_valid(_agents[2]):
		_agents[1].command_visit_agent(_agents[2])


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey:
		var key_ev: InputEventKey = event as InputEventKey
		if key_ev.pressed and not key_ev.echo:
			if _game_state == "start" or _game_state == "won" or _game_state == "lost":
				if key_ev.is_action_pressed("confirm_action") or key_ev.is_action_pressed("coffee_bell"):
					_start_game()
					get_viewport().set_input_as_handled()
					return
			elif _game_state == "playing":
				if key_ev.is_action_pressed("coffee_bell"):
					_trigger_coffee_bell()
					get_viewport().set_input_as_handled()
					return
				elif key_ev.is_action_pressed("pause_toggle"):
					_set_speed(0.0 if _speed_mult > 0.0 else _last_nonzero_speed)
					get_viewport().set_input_as_handled()
					return
				elif key_ev.is_action_pressed("toggle_speed"):
					var next_spd: float = 2.0 if _speed_mult < 1.5 else (3.0 if _speed_mult < 2.5 else 1.0)
					_set_speed(next_spd)
					get_viewport().set_input_as_handled()
					return
				elif key_ev.physical_keycode == KEY_1:
					_set_speed(1.0)
					get_viewport().set_input_as_handled()
					return
				elif key_ev.physical_keycode == KEY_2:
					_set_speed(2.0)
					get_viewport().set_input_as_handled()
					return
				elif key_ev.physical_keycode == KEY_3:
					_set_speed(3.0)
					get_viewport().set_input_as_handled()
					return
				elif key_ev.is_action_pressed("cmd_coffee"):
					_command_selected_coffee()
					get_viewport().set_input_as_handled()
					return
				elif key_ev.is_action_pressed("cmd_visit"):
					_command_selected_visit()
					get_viewport().set_input_as_handled()
					return
				elif key_ev.is_action_pressed("cmd_work"):
					_command_selected_work()
					get_viewport().set_input_as_handled()
					return
				elif key_ev.is_action_pressed("cancel_select"):
					_clear_selection()
					get_viewport().set_input_as_handled()
					return
				elif key_ev.physical_keycode == KEY_EQUAL or key_ev.physical_keycode == KEY_KP_ADD:
					_adjust_zoom(0.86)
					get_viewport().set_input_as_handled()
					return
				elif key_ev.physical_keycode == KEY_MINUS or key_ev.physical_keycode == KEY_KP_SUBTRACT:
					_adjust_zoom(1.16)
					get_viewport().set_input_as_handled()
					return

	if _game_state != "playing":
		return

	if event is InputEventMouseButton:
		var mb: InputEventMouseButton = event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_WHEEL_UP and mb.pressed:
			_adjust_zoom(0.90)
			get_viewport().set_input_as_handled()
		elif mb.button_index == MOUSE_BUTTON_WHEEL_DOWN and mb.pressed:
			_adjust_zoom(1.11)
			get_viewport().set_input_as_handled()
		elif mb.button_index == MOUSE_BUTTON_LEFT:
			if mb.pressed:
				_dragging = true
				_drag_moved = false
				_drag_start_screen = mb.position
				_drag_last_ground = _screen_to_ground(mb.position)
			else:
				if _dragging and not _drag_moved:
					_handle_world_click(mb.position)
				_dragging = false
				_drag_moved = false

	elif event is InputEventMouseMotion:
		var mm: InputEventMouseMotion = event as InputEventMouseMotion
		if _dragging:
			if mm.position.distance_to(_drag_start_screen) > DRAG_THRESHOLD_PX:
				_drag_moved = true
			if _drag_moved:
				var cur_ground: Vector3 = _screen_to_ground(mm.position)
				var delta_ground: Vector3 = _drag_last_ground - cur_ground
				_target_cam_pos += Vector3(delta_ground.x, 0.0, delta_ground.z)
				_clamp_camera_target()
				_cam_pivot.position = _target_cam_pos
				_drag_last_ground = _screen_to_ground(mm.position)
		else:
			_update_hover(mm.position)

	elif event is InputEventScreenTouch:
		var touch: InputEventScreenTouch = event as InputEventScreenTouch
		if touch.pressed:
			_dragging = true
			_drag_moved = false
			_drag_start_screen = touch.position
			_drag_last_ground = _screen_to_ground(touch.position)
		else:
			if _dragging and not _drag_moved:
				_handle_world_click(touch.position)
			_dragging = false
			_drag_moved = false

	elif event is InputEventScreenDrag:
		var drag: InputEventScreenDrag = event as InputEventScreenDrag
		if drag.position.distance_to(_drag_start_screen) > DRAG_THRESHOLD_PX:
			_drag_moved = true
		if _drag_moved:
			var cur_ground_d: Vector3 = _screen_to_ground(drag.position)
			var delta_ground_d: Vector3 = _drag_last_ground - cur_ground_d
			_target_cam_pos += Vector3(delta_ground_d.x, 0.0, delta_ground_d.z)
			_clamp_camera_target()
			_cam_pivot.position = _target_cam_pos
			_drag_last_ground = _screen_to_ground(drag.position)


func _screen_to_ground(screen_pos: Vector2) -> Vector3:
	if _camera == null:
		return Vector3.ZERO
	var ray_origin: Vector3 = _camera.project_ray_origin(screen_pos)
	var ray_dir: Vector3 = _camera.project_ray_normal(screen_pos)
	if absf(ray_dir.y) < 0.0001:
		return Vector3.ZERO
	var t: float = -ray_origin.y / ray_dir.y
	return ray_origin + ray_dir * t


func _handle_world_click(screen_pos: Vector2) -> void:
	var clicked_agent: AgentActor = _pick_agent_at_screen(screen_pos)
	if clicked_agent != null:
		_select_agent(clicked_agent)
		return

	var ground_pos: Vector3 = _screen_to_ground(screen_pos)
	if _selected_agent != null and is_instance_valid(_selected_agent):
		var cafe_bounds: Rect2 = _world.get_cafe_bounds()
		if cafe_bounds.has_point(Vector2(ground_pos.x, ground_pos.z)):
			_command_selected_coffee()
			return
		var desk_dist: float = Vector2(ground_pos.x, ground_pos.z).distance_to(Vector2(_selected_agent.desk_pos.x, _selected_agent.desk_pos.z))
		if desk_dist < 1.35:
			_command_selected_work()
			return

	_clear_selection()


func _pick_agent_at_screen(screen_pos: Vector2) -> AgentActor:
	var best: AgentActor = null
	var best_dist: float = 34.0
	for actor: AgentActor in _agents:
		if not is_instance_valid(actor):
			continue
		var body_world: Vector3 = actor.global_position + Vector3(0.0, 0.95, 0.0)
		var body_screen: Vector2 = _camera.unproject_position(body_world)
		var d: float = screen_pos.distance_to(body_screen)
		if d < best_dist:
			best_dist = d
			best = actor
	return best


func _update_hover(screen_pos: Vector2) -> void:
	var hit: AgentActor = _pick_agent_at_screen(screen_pos)
	if hit == _hovered_agent:
		return
	if _hovered_agent != null and is_instance_valid(_hovered_agent):
		_hovered_agent.is_hovered = false
	_hovered_agent = hit
	if _hovered_agent != null and is_instance_valid(_hovered_agent):
		_hovered_agent.is_hovered = true


func _on_agent_badge_clicked(aid: String) -> void:
	if _game_state != "playing":
		return
	var actor: AgentActor = _find_agent_by_id(aid)
	if actor != null:
		_select_agent(actor)


func _select_agent(actor: AgentActor) -> void:
	if _selected_agent != null and is_instance_valid(_selected_agent):
		_selected_agent.is_selected = false
	_selected_agent = actor
	_selected_agent.is_selected = true
	_world.set_highlighted_room(actor.sector_id)
	_sfx.play_click()
	_refresh_selected_agent_card()
	print("selected=%s sector=%s state=%s" % [actor.agent_id, actor.sector_id, actor.state])


func _clear_selection() -> void:
	if _selected_agent != null and is_instance_valid(_selected_agent):
		_selected_agent.is_selected = false
	_selected_agent = null
	_world.set_highlighted_room("")
	_hud.update_selected_agent({})


func _command_selected_coffee() -> void:
	if _selected_agent == null or not is_instance_valid(_selected_agent):
		return
	_selected_agent.command_go_coffee(_coffee_spots)
	_sfx.play_coffee()
	_refresh_selected_agent_card()
	print("action=coffee agent=%s" % _selected_agent.agent_id)


func _command_selected_visit() -> void:
	if _selected_agent == null or not is_instance_valid(_selected_agent):
		return
	var target: AgentActor = _pick_best_colleague_for(_selected_agent)
	if target != null:
		_selected_agent.command_visit_agent(target)
		_sfx.play_click()
		_refresh_selected_agent_card()
		print("action=visit agent=%s target=%s" % [_selected_agent.agent_id, target.agent_id])


func _command_selected_work() -> void:
	if _selected_agent == null or not is_instance_valid(_selected_agent):
		return
	_selected_agent.command_go_work()
	_sfx.play_click()
	_refresh_selected_agent_card()
	print("action=work agent=%s" % _selected_agent.agent_id)


func _pick_best_colleague_for(actor: AgentActor) -> AgentActor:
	var friend_pool: Array[AgentActor] = []
	var other_pool: Array[AgentActor] = []
	for candidate: AgentActor in _agents:
		if not is_instance_valid(candidate) or candidate == actor:
			continue
		if candidate.state == "burnout":
			continue
		if actor.friends.has(candidate.agent_id):
			friend_pool.append(candidate)
		else:
			other_pool.append(candidate)
	if not friend_pool.is_empty():
		return friend_pool[randi_range(0, friend_pool.size() - 1)]
	if not other_pool.is_empty():
		return other_pool[randi_range(0, other_pool.size() - 1)]
	return null


func _set_speed(mult: float) -> void:
	_speed_mult = clampf(mult, 0.0, 3.0)
	if _speed_mult > 0.0:
		_last_nonzero_speed = _speed_mult
	_sfx.play_click()
	_refresh_hud()
	print("speed=%dx" % int(roundf(_speed_mult)))


func _trigger_coffee_bell() -> void:
	if _game_state != "playing" or _bell_cooldown > 0.05:
		return
	_bell_cooldown = COFFEE_BELL_COOLDOWN_SEC
	_coffees += 1
	_sfx.play_bell()
	_world.trigger_coffee_bell_effect()
	var bubble_budget: int = 4
	for actor: AgentActor in _agents:
		if is_instance_valid(actor):
			var show_bubble: bool = (actor == _selected_agent or actor.state == "burnout" or actor.energy < 45.0)
			if not show_bubble and bubble_budget > 0:
				show_bubble = true
				bubble_budget -= 1
			actor.apply_coffee_boost(36.0, show_bubble)
	_refresh_hud()
	print("action=coffee_bell coffees=%d mood=%d" % [_coffees, _compute_team_mood()])


func _on_agent_delivery(agent_id: String, _agent_name: String, _world_pos: Vector3) -> void:
	if _game_state != "playing":
		return
	_deliveries += 1
	_sfx.play_delivery()
	_refresh_hud()
	print("deliveries=%d/%d agent=%s mood=%d" % [_deliveries, OfficeData.GOAL_DELIVERIES, agent_id, _compute_team_mood()])


func _on_agent_coffee(agent_id: String, _agent_name: String) -> void:
	if _game_state != "playing":
		return
	_coffees += 1
	_sfx.play_coffee()
	print("coffee_taken=%s total=%d" % [agent_id, _coffees])


func _on_agent_visit(agent_id: String, target_name: String) -> void:
	if _game_state != "playing":
		return
	_visits += 1
	print("visit_done=%s target=%s total=%d" % [agent_id, target_name, _visits])


func _on_agent_burnout(agent_id: String, _agent_name: String) -> void:
	if _game_state != "playing":
		return
	_sfx.play_warning()
	print("burnout=%s active_burnouts=%d mood=%d" % [agent_id, _count_burnouts(), _compute_team_mood()])


func _on_agent_chatter() -> void:
	if _game_state == "playing":
		_sfx.play_chatter()


func _check_end_conditions() -> void:
	if _agents.is_empty():
		return
	var burnouts: int = _count_burnouts()
	var mood_pct: int = _compute_team_mood()

	if burnouts >= OfficeData.MAX_BURNOUTS or mood_pct < 25:
		_game_state = "lost"
		_clear_selection()
		_hud.update_agent_badges([])
		_sfx.play_lose()
		var reason: String = "Muitos agentes ficaram sem energia. Sirva mais café e pausas no próximo expediente!"
		_hud.show_end_screen(false, _deliveries, _coffees, _visits, reason)
		print("state=lost deliveries=%d burnouts=%d mood=%d" % [_deliveries, burnouts, mood_pct])
		return

	if _deliveries >= OfficeData.GOAL_DELIVERIES:
		_game_state = "won"
		_clear_selection()
		_hud.update_agent_badges([])
		_sfx.play_win()
		var reason_goal: String = "Meta batida! Toda a equipe entregou bem e com café em dia."
		_hud.show_end_screen(true, _deliveries, _coffees, _visits, reason_goal)
		print("state=won deliveries=%d coffees=%d visits=%d mood=%d" % [_deliveries, _coffees, _visits, mood_pct])
		return

	if _elapsed_work_sec >= OfficeData.WORKDAY_DURATION_SEC:
		_game_state = "won"
		_clear_selection()
		_hud.update_agent_badges([])
		_sfx.play_win()
		var reason_time: String = "18h! Fim do expediente no Escritório AI Native."
		_hud.show_end_screen(true, _deliveries, _coffees, _visits, reason_time)
		print("state=won deliveries=%d coffees=%d visits=%d mood=%d" % [_deliveries, _coffees, _visits, mood_pct])


func _sync_active_desks() -> void:
	var active_map: Dictionary = {}
	for actor: AgentActor in _agents:
		if is_instance_valid(actor):
			active_map[actor.agent_id] = actor.is_at_desk_working()
	_world.set_active_desks(active_map)


func _refresh_hud() -> void:
	var progress: float = clampf(_elapsed_work_sec / OfficeData.WORKDAY_DURATION_SEC, 0.0, 1.0)
	var total_min: int = int(roundf(lerpf(OfficeData.WORKDAY_START_MIN, OfficeData.WORKDAY_END_MIN, progress)))
	var hours: int = total_min / 60
	var mins: int = total_min % 60
	var time_str: String = "%02d:%02d" % [hours, mins]
	_hud.update_top_bar(time_str, _deliveries, OfficeData.GOAL_DELIVERIES, _compute_team_mood(), _coffees, _visits, _speed_mult, _bell_cooldown)
	_refresh_selected_agent_card()


func _refresh_selected_agent_card() -> void:
	if _selected_agent == null or not is_instance_valid(_selected_agent):
		_hud.update_selected_agent({})
		return
	var sector_name: String = _selected_agent.sector_id.capitalize()
	var tag: String = "EQP"
	var accent: Color = Color("#2a9df4")
	if _room_map.has(_selected_agent.sector_id):
		var room_dict: Dictionary = _room_map[_selected_agent.sector_id] as Dictionary
		sector_name = str(room_dict.get("name", sector_name))
		tag = str(room_dict.get("tag", tag))
		var raw_acc: Variant = room_dict.get("accent", accent)
		if raw_acc is Color:
			accent = raw_acc as Color
	_hud.update_selected_agent({
		"name": _selected_agent.display_name,
		"role": _selected_agent.role,
		"sector_name": sector_name,
		"tag": tag,
		"activity": _selected_agent.current_activity_label,
		"energy": _selected_agent.energy,
		"social": _selected_agent.social,
		"focus": _selected_agent.focus,
		"accent": accent,
	})


func _update_agent_badges() -> void:
	if _camera == null or _game_state != "playing":
		return
	var badges: Array[Dictionary] = []
	for actor: AgentActor in _agents:
		if not is_instance_valid(actor):
			continue
		var world_anchor: Vector3 = actor.get_badge_world_pos()
		if _camera.is_position_behind(world_anchor):
			continue
		var screen_pos: Vector2 = _camera.unproject_position(world_anchor)

		var tag: String = "EQP"
		var accent: Color = Color("#2a9df4")
		if _room_map.has(actor.sector_id):
			var room_dict: Dictionary = _room_map[actor.sector_id] as Dictionary
			tag = str(room_dict.get("tag", tag))
			var raw_acc: Variant = room_dict.get("accent", accent)
			if raw_acc is Color:
				accent = raw_acc as Color

		var prio: int = int(actor.task_progress * 0.5)
		if actor.is_selected:
			prio += 1000
		elif actor.is_hovered:
			prio += 600
		if actor.state == "burnout":
			prio += 500
		elif actor.state == "coffee" or actor.state == "chatting":
			prio += 320
		elif actor.state == "to_coffee" or actor.state == "to_visit":
			prio += 240
		if not actor.get_popup_text().is_empty():
			prio += 380
		if not actor.get_bubble_text().is_empty():
			prio += 180

		badges.append({
			"id": actor.agent_id,
			"name": actor.display_name,
			"tag": tag,
			"accent": accent,
			"energy": actor.energy,
			"mood": actor.get_mood(),
			"status_text": actor.get_task_status_text(),
			"bubble_text": actor.get_bubble_text(),
			"bubble_warn": actor.is_bubble_warning(),
			"popup_text": actor.get_popup_text(),
			"screen_pos": screen_pos,
			"is_selected": actor.is_selected,
			"is_hovered": actor.is_hovered,
			"priority": prio,
		})
	_hud.update_agent_badges(badges)


func _compute_team_mood() -> int:
	if _agents.is_empty():
		return 100
	var total: float = 0.0
	var count: int = 0
	for actor: AgentActor in _agents:
		if is_instance_valid(actor):
			total += actor.get_mood()
			count += 1
	if count == 0:
		return 100
	return clampi(int(roundf(total / float(count))), 0, 100)


func _count_burnouts() -> int:
	var count: int = 0
	for actor: AgentActor in _agents:
		if is_instance_valid(actor) and actor.state == "burnout":
			count += 1
	return count


func _find_agent_by_id(aid: String) -> AgentActor:
	for actor: AgentActor in _agents:
		if is_instance_valid(actor) and actor.agent_id == aid:
			return actor
	return null


func _update_camera_motion(delta: float) -> void:
	if _game_state == "playing":
		var input_2d: Vector2 = Vector2.ZERO
		if Input.is_action_pressed("cam_left"):
			input_2d.x -= 1.0
		if Input.is_action_pressed("cam_right"):
			input_2d.x += 1.0
		if Input.is_action_pressed("cam_up"):
			input_2d.y -= 1.0
		if Input.is_action_pressed("cam_down"):
			input_2d.y += 1.0
		if input_2d != Vector2.ZERO:
			var norm_in: Vector2 = input_2d.normalized()
			# Isometric screen-aligned pan directions for camera at (+X, +Y, +Z)
			var screen_right: Vector3 = Vector3(1.0, 0.0, -1.0).normalized()
			var screen_down: Vector3 = Vector3(1.0, 0.0, 1.0).normalized()
			var move_3d: Vector3 = (screen_right * norm_in.x + screen_down * norm_in.y) * CAMERA_PAN_SPEED * delta
			_target_cam_pos += move_3d
			_clamp_camera_target()

	_cam_pivot.position = _cam_pivot.position.lerp(_target_cam_pos, minf(1.0, delta * 10.0))
	_camera.size = lerpf(_camera.size, _target_ortho_size, minf(1.0, delta * 10.0))


func _adjust_zoom(factor: float) -> void:
	_target_ortho_size = clampf(_target_ortho_size * factor, MIN_ORTHO_SIZE, MAX_ORTHO_SIZE)


func _on_viewport_resized() -> void:
	if _game_state == "start":
		_reset_camera_to_fit()


func _reset_camera_to_fit() -> void:
	var vp: Vector2 = get_viewport().get_visible_rect().size
	var portrait: bool = vp.y > vp.x * 1.15
	_target_cam_pos = DEFAULT_CAM_TARGET
	_target_ortho_size = 24.0 if portrait else BASE_ORTHO_SIZE
	if _cam_pivot != null:
		_cam_pivot.position = _target_cam_pos
	if _camera != null:
		_camera.size = _target_ortho_size


func _clamp_camera_target() -> void:
	_target_cam_pos.x = clampf(_target_cam_pos.x, -9.5, 9.5)
	_target_cam_pos.z = clampf(_target_cam_pos.z, -7.5, 7.5)
	_target_cam_pos.y = 0.0
