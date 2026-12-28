extends Node3D

const POLL_INTERVAL_SEC: float = 3.0
const HUD_REFRESH_INTERVAL_SEC: float = 0.25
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

var _provider: AgentProvider = null
var _world: OfficeWorld = null
var _agents_root: Node3D = null
var _agents: Array[AgentActor] = []
var _cam_pivot: Node3D = null
var _camera: Camera3D = null
var _sfx: SoundFX = null
var _hud: HudUI = null

var _selected_agent: AgentActor = null
var _hovered_agent: AgentActor = null

var _poll_accum: float = 0.0
var _hud_refresh_accum: float = 0.0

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
	_provider = _create_provider()

	_build_lighting_and_camera()

	_world = OfficeWorld.new()
	_world.name = "OfficeWorld"
	add_child(_world)
	_world.setup(_rooms, [])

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
	_reset_camera_to_fit()
	_sync_from_provider(false)
	print("manager_ready provider=%s agents=%d rooms=%d" % [_provider.get_provider_id(), _agents.size(), _rooms.size()])


func _create_provider() -> AgentProvider:
	var provider_env: String = OS.get_environment("AGENT_PROVIDER").strip_edges().to_lower()
	if provider_env == "langchain":
		return LangChainProvider.new()
	return OpenBotLocalProvider.new()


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
	_add_key_action("cancel_select", [KEY_ESCAPE])


func _add_key_action(action_name: String, keys: Array[Key]) -> void:
	if not InputMap.has_action(action_name):
		InputMap.add_action(action_name)
	for key_code: Key in keys:
		var ev: InputEventKey = InputEventKey.new()
		ev.physical_keycode = key_code
		InputMap.action_add_event(action_name, ev)


func _connect_hud_signals() -> void:
	_hud.sync_requested.connect(_sync_from_provider)
	_hud.connect_openbot_requested.connect(_on_connect_openbot_requested)
	_hud.demo_mode_toggled.connect(_on_demo_mode_toggled)
	_hud.command_submitted.connect(_on_command_submitted)
	_hud.agent_selected_from_ui.connect(_on_agent_selected_from_ui)
	_hud.focus_agent_requested.connect(_on_focus_agent_requested)
	_hud.close_selection_pressed.connect(_clear_selection)
	_hud.zoom_in_pressed.connect(func() -> void: _adjust_zoom(0.86))
	_hud.zoom_out_pressed.connect(func() -> void: _adjust_zoom(1.16))
	_hud.reset_camera_pressed.connect(_reset_camera_to_fit)


func _process(delta: float) -> void:
	_update_camera_motion(delta)

	_poll_accum += delta
	if _poll_accum >= POLL_INTERVAL_SEC:
		_poll_accum = 0.0
		_sync_from_provider(false)

	_hud_refresh_accum += delta
	if _hud_refresh_accum >= HUD_REFRESH_INTERVAL_SEC:
		_hud_refresh_accum = 0.0
		_refresh_control_bar()
		_refresh_selected_agent_card()

	_update_agent_badges()


func _sync_from_provider(show_feedback: bool = true) -> void:
	if _provider == null:
		return

	var fetched: Array[Dictionary] = _provider.fetch_agents()
	var conn: Dictionary = _provider.get_connection_status()

	if _agent_ids_changed(fetched):
		var prev_selected_id: String = _selected_agent.agent_id if (_selected_agent != null and is_instance_valid(_selected_agent)) else ""
		_agent_infos = fetched
		_world.setup(_rooms, _agent_infos)
		_rebuild_agents()
		if not prev_selected_id.is_empty():
			var restored: AgentActor = _find_agent_by_id(prev_selected_id)
			if restored != null:
				_selected_agent = restored
				_selected_agent.is_selected = true
				_world.set_highlighted_room(restored.sector_id)
			else:
				_world.set_highlighted_room("")
		else:
			_world.set_highlighted_room("")
	else:
		_agent_infos = fetched
		for info: Dictionary in fetched:
			var aid: String = str(info.get("id", ""))
			var actor: AgentActor = _find_agent_by_id(aid)
			if actor != null:
				actor.apply_runtime_state(info)

	_sync_desk_states()
	_refresh_hud(conn)
	_update_agent_badges()

	if show_feedback:
		_sfx.play_click()
		var msg: String = str(conn.get("message", "Sincronização concluída."))
		var is_err: bool = not bool(conn.get("connected", false))
		_hud.show_toast(msg, is_err)


func _agent_ids_changed(fetched: Array[Dictionary]) -> bool:
	if fetched.size() != _agents.size():
		return true
	var current_ids: Dictionary = {}
	for actor: AgentActor in _agents:
		if is_instance_valid(actor):
			current_ids[actor.agent_id] = true
	if current_ids.size() != fetched.size():
		return true
	for info: Dictionary in fetched:
		var aid: String = str(info.get("id", ""))
		if not current_ids.has(aid):
			return true
	return false


func _rebuild_agents() -> void:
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
		_agents.append(actor)


func _sync_desk_states() -> void:
	var state_map: Dictionary = {}
	for actor: AgentActor in _agents:
		if is_instance_valid(actor):
			state_map[actor.agent_id] = actor.runtime_status
	_world.set_desk_states(state_map)


func _refresh_hud(conn_override: Dictionary = {}) -> void:
	var conn: Dictionary = conn_override if not conn_override.is_empty() else _provider.get_connection_status()
	_refresh_control_bar(conn)
	_refresh_roster()
	_refresh_selected_agent_card()
	_hud.set_empty_state_visible(_agents.is_empty(), conn)


func _refresh_control_bar(conn_override: Dictionary = {}) -> void:
	if _provider == null or _hud == null:
		return
	var conn: Dictionary = conn_override if not conn_override.is_empty() else _provider.get_connection_status()
	var active_count: int = 0
	for actor: AgentActor in _agents:
		if is_instance_valid(actor) and actor.runtime_status == "working":
			active_count += 1
	var now: Dictionary = Time.get_time_dict_from_system()
	var clock_str: String = "%02d:%02d" % [int(now.get("hour", 0)), int(now.get("minute", 0))]
	_hud.update_control_bar(conn, active_count, _agents.size(), clock_str, _provider.is_demo_mode())


func _refresh_roster() -> void:
	var roster: Array[Dictionary] = []
	for actor: AgentActor in _agents:
		if not is_instance_valid(actor):
			continue
		var room_meta: Dictionary = _get_room_meta(actor.sector_id)
		roster.append({
			"id": actor.agent_id,
			"name": actor.display_name,
			"role": actor.role,
			"sector_id": actor.sector_id,
			"sector_name": str(room_meta["name"]),
			"tag": str(room_meta["tag"]),
			"accent": room_meta["accent"] as Color,
			"status": actor.runtime_status,
			"current_task": actor.current_task,
			"last_update": actor.last_update,
			"provider": actor.provider_id,
		})
	var selected_id: String = _selected_agent.agent_id if (_selected_agent != null and is_instance_valid(_selected_agent)) else ""
	_hud.update_roster(roster, selected_id)


func _refresh_selected_agent_card() -> void:
	if _selected_agent == null or not is_instance_valid(_selected_agent):
		_hud.update_selected_agent({})
		return
	var room_meta: Dictionary = _get_room_meta(_selected_agent.sector_id)
	_hud.update_selected_agent({
		"id": _selected_agent.agent_id,
		"name": _selected_agent.display_name,
		"role": _selected_agent.role,
		"sector_name": str(room_meta["name"]),
		"tag": str(room_meta["tag"]),
		"provider": _selected_agent.provider_id,
		"status": _selected_agent.runtime_status,
		"current_task": _selected_agent.current_task,
		"last_update": _selected_agent.last_update,
		"accent": room_meta["accent"] as Color,
		"recent_logs": _selected_agent.recent_logs.duplicate(),
	})


func _update_agent_badges() -> void:
	if _camera == null or _hud == null:
		return
	var badges: Array[Dictionary] = []
	for actor: AgentActor in _agents:
		if not is_instance_valid(actor):
			continue
		var world_anchor: Vector3 = actor.get_badge_world_pos()
		if _camera.is_position_behind(world_anchor):
			continue
		var screen_pos: Vector2 = _camera.unproject_position(world_anchor)
		var room_meta: Dictionary = _get_room_meta(actor.sector_id)

		var prio: int = 100
		if actor.is_selected:
			prio += 1000
		elif actor.is_hovered:
			prio += 600
		match actor.runtime_status:
			"error":
				prio += 500
			"waiting":
				prio += 340
			"working":
				prio += 220
			"idle":
				prio += 120
			"offline":
				prio += 40
		if not actor.get_bubble_text().is_empty():
			prio += 260

		badges.append({
			"id": actor.agent_id,
			"name": actor.display_name,
			"tag": str(room_meta["tag"]),
			"accent": room_meta["accent"] as Color,
			"status": actor.runtime_status,
			"status_text": actor.get_status_text(),
			"bubble_text": actor.get_bubble_text(),
			"bubble_warn": actor.is_bubble_warning(),
			"screen_pos": screen_pos,
			"is_selected": actor.is_selected,
			"is_hovered": actor.is_hovered,
			"priority": prio,
		})
	_hud.update_agent_badges(badges)


func _on_connect_openbot_requested() -> void:
	if _provider == null:
		return
	_sfx.play_click()
	var res: Dictionary = _provider.connect_local_runtime()
	var ok: bool = bool(res.get("ok", false))
	_poll_accum = 0.0
	_sync_from_provider(false)
	var msg: String = str(res.get("message", "OpenBot conectado." if ok else "OpenBot local não encontrado."))
	_hud.show_toast(msg, not ok)


func _on_demo_mode_toggled(enabled: bool) -> void:
	if _provider == null:
		return
	_provider.set_demo_mode(enabled)
	_sfx.play_click()
	_poll_accum = 0.0
	_sync_from_provider(false)
	_hud.show_toast("Modo Exemplo ativado." if enabled else "Modo Exemplo desativado.", false)


func _on_command_submitted(agent_id: String, command_text: String) -> void:
	if _provider == null:
		return
	var result: Dictionary = _provider.send_command(agent_id, command_text)
	var ok: bool = bool(result.get("ok", false))
	var msg: String = str(result.get("message", "Comando enviado." if ok else "Falha ao enviar comando."))
	if ok:
		_sfx.play_click()
		var actor: AgentActor = _find_agent_by_id(agent_id)
		if actor != null:
			actor.record_command(command_text)
		_sync_desk_states()
		_refresh_hud()
		_update_agent_badges()
	else:
		_sfx.play_warning()
	_hud.show_toast(msg, not ok)


func _on_agent_selected_from_ui(agent_id: String) -> void:
	var actor: AgentActor = _find_agent_by_id(agent_id)
	if actor != null:
		_select_agent(actor)


func _on_focus_agent_requested(agent_id: String) -> void:
	var actor: AgentActor = _find_agent_by_id(agent_id)
	if actor == null:
		return
	if _selected_agent != actor:
		_select_agent(actor)
	_target_cam_pos = Vector3(actor.position.x, 0.0, actor.position.z)
	_clamp_camera_target()
	_target_ortho_size = clampf(minf(_target_ortho_size, 13.5), MIN_ORTHO_SIZE, MAX_ORTHO_SIZE)


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey:
		var key_ev: InputEventKey = event as InputEventKey
		if key_ev.pressed and not key_ev.echo:
			if key_ev.is_action_pressed("cancel_select"):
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


func _select_agent(actor: AgentActor) -> void:
	if _selected_agent != null and is_instance_valid(_selected_agent):
		_selected_agent.is_selected = false
	_selected_agent = actor
	_selected_agent.is_selected = true
	_world.set_highlighted_room(actor.sector_id)
	_sfx.play_click()
	_refresh_roster()
	_refresh_selected_agent_card()
	print("selected=%s sector=%s status=%s" % [actor.agent_id, actor.sector_id, actor.runtime_status])


func _clear_selection() -> void:
	if _selected_agent != null and is_instance_valid(_selected_agent):
		_selected_agent.is_selected = false
	_selected_agent = null
	_world.set_highlighted_room("")
	_refresh_roster()
	_hud.update_selected_agent({})


func _get_room_meta(sector_id: String) -> Dictionary:
	var sector_name: String = sector_id.capitalize()
	var tag: String = "EQP"
	var accent: Color = Color("#2a9df4")
	if _room_map.has(sector_id):
		var room_dict: Dictionary = _room_map[sector_id] as Dictionary
		sector_name = str(room_dict.get("name", sector_name))
		tag = str(room_dict.get("tag", tag))
		var raw_acc: Variant = room_dict.get("accent", accent)
		if raw_acc is Color:
			accent = raw_acc as Color
	return {
		"name": sector_name,
		"tag": tag,
		"accent": accent,
	}


func _find_agent_by_id(aid: String) -> AgentActor:
	for actor: AgentActor in _agents:
		if is_instance_valid(actor) and actor.agent_id == aid:
			return actor
	return null


func _is_text_input_focused() -> bool:
	var owner: Control = get_viewport().gui_get_focus_owner()
	return owner is LineEdit or owner is TextEdit


func _update_camera_motion(delta: float) -> void:
	if not _is_text_input_focused():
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
	pass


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
