class_name AgentActor
extends Node3D

signal delivery_completed(agent_id: String, agent_name: String, world_pos: Vector3)
signal coffee_taken(agent_id: String, agent_name: String)
signal visit_completed(agent_id: String, target_name: String)
signal burnout_triggered(agent_id: String, agent_name: String)
signal chatter_blip()

const MOVE_SPEED: float = 3.2
const ARRIVAL_EPSILON: float = 0.14
const SEAT_OFFSET: Vector3 = Vector3(0.0, 0.0, -0.62)

const VISIT_GREETINGS: Array[String] = [
	"E aí, tudo certo?",
	"Bora alinhar!",
	"Viu o café?",
	"Como tá o ritmo?"
]
const VISIT_REPLIES: Array[String] = [
	"Tudo ótimo por aqui!",
	"Bora! Já tô no gás!",
	"Aquele café salvou!",
	"Quase fechando aqui!"
]

var agent_id: String = ""
var display_name: String = ""
var role: String = ""
var sector_id: String = ""
var task_label: String = "TAREFA"
var desk_pos: Vector3 = Vector3.ZERO
var seat_pos: Vector3 = Vector3.ZERO
var shirt_color: Color = Color.WHITE
var hair_color: Color = Color("#2b2623")
var skin_color: Color = Color("#f0c29e")
var friends: Array[String] = []
var speech_lines: Array[String] = []

var energy: float = 85.0
var social: float = 80.0
var focus: float = 78.0
var task_progress: float = 0.0
var state: String = "working" # working, to_coffee, coffee, to_visit, chatting, to_desk, burnout
var is_selected: bool = false
var is_hovered: bool = false
var current_activity_label: String = "Trabalhando"
var workload_rate: float = 1.0
var visit_target_name: String = ""

var _room_map: Dictionary = {}
var _rooms: Array[Dictionary] = []
var _path: Array[Vector3] = []
var _visit_target: Node3D = null
var _state_timer: float = 0.0
var _work_chatter_timer: float = 10.0
var _social_cooldown: float = 6.0
var _low_energy_rolled: bool = false
var _low_energy_nag_timer: float = 0.0

var _visual_time: float = 0.0
var _anim_phase: float = 0.0
var _walk_cycle: float = 0.0
var _is_moving: bool = false
var _target_yaw: float = 0.0

var _bubble_text: String = ""
var _bubble_timer: float = 0.0
var _bubble_duration: float = 2.5
var _bubble_is_warning: bool = false
var _pending_reply_text: String = ""
var _pending_reply_timer: float = 0.0
var _popup_text: String = ""
var _popup_timer: float = 0.0

# 3D rig references
var _mesh_built: bool = false
var _rig: Node3D = null
var _torso_pivot: Node3D = null
var _head_pivot: Node3D = null
var _left_leg_pivot: Node3D = null
var _right_leg_pivot: Node3D = null
var _left_arm_pivot: Node3D = null
var _right_arm_pivot: Node3D = null
var _coffee_mug: Node3D = null
var _selection_ring: MeshInstance3D = null

# Reusable materials for clean color updates
var _shirt_mat: StandardMaterial3D = null
var _hair_mat: StandardMaterial3D = null
var _skin_mat: StandardMaterial3D = null
var _pants_mat: StandardMaterial3D = null
var _shoe_mat: StandardMaterial3D = null
var _collar_mat: StandardMaterial3D = null
var _eye_mat: StandardMaterial3D = null
var _ring_mat: StandardMaterial3D = null


func _process(delta: float) -> void:
	_visual_time += delta
	_update_visuals(delta)


func setup(info: Dictionary, room_map_ref: Dictionary, rooms_ref: Array[Dictionary]) -> void:
	_room_map = room_map_ref
	_rooms = rooms_ref

	agent_id = str(info.get("id", ""))
	display_name = str(info.get("name", "Agente"))
	role = str(info.get("role", ""))
	sector_id = str(info.get("sector", "lideranca"))

	var raw_task: String = str(info.get("task_label", "TAREFA")).strip_edges()
	task_label = raw_task if not raw_task.is_empty() else "TAREFA"

	var raw_desk: Variant = info.get("desk_pos", Vector3.ZERO)
	if raw_desk is Vector3:
		desk_pos = raw_desk as Vector3
	else:
		desk_pos = Vector3.ZERO

	var raw_shirt: Variant = info.get("shirt", Color.WHITE)
	if raw_shirt is Color:
		shirt_color = raw_shirt as Color

	var raw_hair: Variant = info.get("hair", Color("#2b2623"))
	if raw_hair is Color:
		hair_color = raw_hair as Color

	var raw_skin: Variant = info.get("skin", Color("#f0c29e"))
	if raw_skin is Color:
		skin_color = raw_skin as Color

	friends.clear()
	var raw_friends: Variant = info.get("friends", [])
	if raw_friends is Array:
		var friend_list: Array = raw_friends as Array
		for item: Variant in friend_list:
			friends.append(str(item))

	speech_lines.clear()
	var raw_lines: Variant = info.get("lines", [])
	if raw_lines is Array:
		var line_list: Array = raw_lines as Array
		for item: Variant in line_list:
			speech_lines.append(str(item))

	seat_pos = desk_pos + SEAT_OFFSET
	position = seat_pos
	rotation = Vector3.ZERO
	_target_yaw = 0.0

	if not _mesh_built:
		_build_character_mesh()
		_mesh_built = true
	_apply_character_colors()

	energy = randf_range(68.0, 96.0)
	social = randf_range(64.0, 95.0)
	focus = randf_range(72.0, 95.0)

	var is_working_now: bool = bool(info.get("working_now", false))
	if is_working_now:
		task_progress = randf_range(76.0, 88.0)
		workload_rate = randf_range(1.22, 1.45)
	else:
		task_progress = randf_range(4.0, 52.0)
		workload_rate = randf_range(0.95, 1.20)

	state = "working"
	current_activity_label = "Trabalhando"
	visit_target_name = ""
	_visit_target = null
	_path.clear()
	_state_timer = 0.0
	_work_chatter_timer = randf_range(6.0, 22.0)
	_social_cooldown = randf_range(5.0, 12.0)
	_low_energy_rolled = false
	_low_energy_nag_timer = 0.0
	_anim_phase = randf_range(0.0, TAU)
	_walk_cycle = 0.0
	_is_moving = false
	_bubble_text = ""
	_bubble_timer = 0.0
	_bubble_is_warning = false
	_pending_reply_text = ""
	_pending_reply_timer = 0.0
	_popup_text = ""
	_popup_timer = 0.0

	_update_visuals(0.016)


func tick_simulation(dt: float, all_agents: Array, coffee_spots: Array[Vector3]) -> void:
	if dt <= 0.0:
		return

	_is_moving = false

	if _bubble_timer > 0.0:
		_bubble_timer = maxf(0.0, _bubble_timer - dt)
		if _bubble_timer <= 0.0:
			_bubble_text = ""
			_bubble_is_warning = false

	if _popup_timer > 0.0:
		_popup_timer = maxf(0.0, _popup_timer - dt)
		if _popup_timer <= 0.0:
			_popup_text = ""

	if _pending_reply_timer > 0.0:
		_pending_reply_timer = maxf(0.0, _pending_reply_timer - dt)
		if _pending_reply_timer <= 0.0 and not _pending_reply_text.is_empty():
			var reply_line: String = _pending_reply_text
			_pending_reply_text = ""
			if state != "burnout":
				_show_bubble(reply_line, 2.5, false)

	if _social_cooldown > 0.0:
		_social_cooldown = maxf(0.0, _social_cooldown - dt)

	match state:
		"working":
			_tick_working(dt, all_agents, coffee_spots)
		"to_coffee":
			_tick_to_coffee(dt)
		"coffee":
			_tick_coffee(dt)
		"to_visit":
			_tick_to_visit(dt)
		"chatting":
			_tick_chatting(dt)
		"to_desk":
			_tick_to_desk(dt)
		"burnout":
			_tick_burnout(dt)
		_:
			state = "working"
			current_activity_label = "Trabalhando"


func command_go_coffee(coffee_spots: Array[Vector3]) -> void:
	var spots: Array[Vector3] = coffee_spots
	if spots.is_empty():
		spots = OfficeData.get_coffee_spots()
	if spots.is_empty():
		return

	var spot_idx: int = (absi(agent_id.hash()) + randi_range(0, maxi(0, spots.size() - 1))) % spots.size()
	var base_spot: Vector3 = spots[spot_idx]
	var jitter: Vector3 = Vector3(randf_range(-0.22, 0.22), 0.0, randf_range(-0.22, 0.22))
	var chosen_spot: Vector3 = _clamp_to_room(base_spot + jitter, "cafe", 0.45)

	var was_burnout: bool = (state == "burnout")
	if was_burnout:
		energy = maxf(energy, 10.0)
		_show_bubble("Ufa, indo pro café!", 2.8, false)

	_visit_target = null
	visit_target_name = ""
	var current_room: String = OfficeData.find_room_at(position, _rooms)
	_path = OfficeData.build_path(position, current_room, chosen_spot, "cafe", _room_map)
	state = "to_coffee"
	current_activity_label = "Indo pegar café"
	_low_energy_rolled = true


func command_visit_agent(target: Node3D) -> void:
	if target == null or not is_instance_valid(target) or target == self:
		return
	if not (target is AgentActor):
		return

	var target_actor: AgentActor = target as AgentActor
	if state == "burnout":
		energy = maxf(energy, 12.0)

	var side_x: float = 1.15
	if target_actor.desk_pos.x + 1.15 > 10.6:
		side_x = -1.15
	elif _room_map.has(target_actor.sector_id):
		var room_data: Variant = _room_map[target_actor.sector_id]
		if room_data is Dictionary:
			var room_dict: Dictionary = room_data as Dictionary
			var raw_bounds: Variant = room_dict.get("bounds", Rect2())
			if raw_bounds is Rect2:
				var bounds: Rect2 = raw_bounds as Rect2
				if target_actor.desk_pos.x + 1.15 > bounds.end.x - 0.35:
					side_x = -1.15

	var raw_stand: Vector3 = target_actor.desk_pos + Vector3(side_x, 0.0, -0.15)
	var stand_pos: Vector3 = _clamp_to_room(raw_stand, target_actor.sector_id, 0.45)
	var current_room: String = OfficeData.find_room_at(position, _rooms)

	_path = OfficeData.build_path(position, current_room, stand_pos, target_actor.sector_id, _room_map)
	_visit_target = target_actor
	visit_target_name = target_actor.display_name
	state = "to_visit"
	current_activity_label = "Visitando " + visit_target_name


func command_go_work() -> void:
	_visit_target = null
	visit_target_name = ""

	if position.distance_to(seat_pos) <= 0.25:
		position = seat_pos
		_path.clear()
		state = "working"
		current_activity_label = "Trabalhando"
		_target_yaw = 0.0
		return

	var current_room: String = OfficeData.find_room_at(position, _rooms)
	_path = OfficeData.build_path(position, current_room, seat_pos, sector_id, _room_map)
	state = "to_desk"
	current_activity_label = "Voltando à mesa"


func apply_coffee_boost(amount: float, show_bubble: bool = true) -> void:
	var was_burnout: bool = (state == "burnout")
	energy = minf(100.0, energy + amount)
	focus = minf(100.0, focus + amount * 0.5)
	social = minf(100.0, social + amount * 0.35)
	_low_energy_rolled = false
	_low_energy_nag_timer = 0.0

	if was_burnout:
		if position.distance_to(seat_pos) <= 0.45:
			position = seat_pos
			_path.clear()
			state = "working"
			current_activity_label = "Trabalhando"
			_target_yaw = 0.0
		else:
			command_go_work()
		if show_bubble:
			_show_bubble("Valeu pelo café!", 2.8, false)
	elif show_bubble:
		_show_bubble("Café quentinho!", 2.2, false)

	if show_bubble or was_burnout:
		_spawn_popup("+Café!")


func receive_chat_reply(line: String) -> void:
	if state == "burnout":
		return
	_pending_reply_text = line
	_pending_reply_timer = 1.25


func get_mood() -> float:
	return clampf(energy * 0.45 + social * 0.30 + focus * 0.25, 0.0, 100.0)


func is_at_desk_working() -> bool:
	return state == "working" and position.distance_to(seat_pos) < 0.45


func get_badge_world_pos() -> Vector3:
	return global_position + Vector3(0.0, 1.95, 0.0)


func get_task_status_text() -> String:
	match state:
		"working":
			return "%s (%d%%)" % [task_label, clampi(int(task_progress), 0, 100)]
		"to_coffee":
			return "INDO PRO CAFÉ"
		"coffee":
			return "TOMANDO CAFÉ"
		"to_visit":
			return "VISITANDO " + visit_target_name.to_upper()
		"chatting":
			return "CONVERSANDO"
		"to_desk":
			return "VOLTANDO À MESA"
		"burnout":
			return "PRECISA DE CAFÉ!"
		_:
			return "%s (%d%%)" % [task_label, clampi(int(task_progress), 0, 100)]


func get_bubble_text() -> String:
	if _bubble_timer > 0.0:
		return _bubble_text
	return ""


func is_bubble_warning() -> bool:
	return _bubble_timer > 0.0 and _bubble_is_warning


func get_popup_text() -> String:
	if _popup_timer > 0.0:
		return _popup_text
	return ""


func _tick_working(dt: float, all_agents: Array, coffee_spots: Array[Vector3]) -> void:
	current_activity_label = "Trabalhando"

	if position.distance_to(seat_pos) > 0.06:
		var diff: Vector3 = seat_pos - position
		if Vector2(diff.x, diff.z).length() > 0.02:
			_target_yaw = atan2(diff.x, diff.z)
		position = position.move_toward(seat_pos, MOVE_SPEED * dt)
		position.y = 0.0
		_is_moving = true
		_walk_cycle += dt * 10.5
	else:
		position = seat_pos
		_target_yaw = 0.0

	var mood: float = get_mood()
	var mood_factor: float = clampf(0.55 + (mood / 100.0) * 0.70, 0.45, 1.25)

	task_progress += 2.3 * workload_rate * mood_factor * dt
	energy = maxf(0.0, energy - 2.3 * workload_rate * dt)
	social = maxf(0.0, social - 1.65 * dt)

	if energy < 35.0 or social < 35.0:
		focus = maxf(12.0, focus - 1.15 * dt)
	else:
		focus = minf(100.0, focus + 0.30 * dt)

	if task_progress >= 100.0:
		task_progress = 0.0
		focus = minf(100.0, focus + 7.0)
		delivery_completed.emit(agent_id, display_name, global_position)
		_spawn_popup("+1 Entrega!")
		_show_bubble(_pick_speech_line("Entrega pronta!"), 3.0, false)

	if energy <= 2.0:
		state = "burnout"
		current_activity_label = "Burnout (Exausto!)"
		_path.clear()
		_visit_target = null
		visit_target_name = ""
		_low_energy_nag_timer = 4.5
		_target_yaw = 0.0
		_show_bubble("Exausto! Café!", 4.2, true)
		burnout_triggered.emit(agent_id, display_name)
		return

	if energy >= 38.0:
		_low_energy_rolled = false

	if energy < 32.0:
		if not _low_energy_rolled:
			_low_energy_rolled = true
			if randf() < 0.72:
				command_go_coffee(coffee_spots)
				return
			else:
				_show_bubble("Preciso de café!", 3.2, true)
				_low_energy_nag_timer = 5.2
		else:
			_low_energy_nag_timer -= dt
			if _low_energy_nag_timer <= 0.0:
				_low_energy_nag_timer = 5.2
				_show_bubble("Preciso de café!", 3.0, true)
	elif social < 34.0 and energy > 40.0 and _social_cooldown <= 0.0:
		var colleague: AgentActor = _find_visit_candidate(all_agents)
		if colleague != null:
			_social_cooldown = 16.0
			command_visit_agent(colleague)
			return
		_social_cooldown = 4.5

	_work_chatter_timer -= dt
	if _work_chatter_timer <= 0.0:
		_work_chatter_timer = randf_range(14.0, 28.0)
		if _bubble_timer <= 0.0 and not speech_lines.is_empty():
			_show_bubble(_pick_speech_line(""), 2.8, false)


func _tick_to_coffee(dt: float) -> void:
	current_activity_label = "Indo pegar café"
	energy = maxf(energy, 4.0)
	var arrived: bool = _advance_path(dt)
	if arrived:
		state = "coffee"
		_state_timer = randf_range(3.9, 4.5)
		current_activity_label = "Tomando café"
		_show_bubble("Café fresquinho!", 2.8, false)


func _tick_coffee(dt: float) -> void:
	current_activity_label = "Tomando café"
	energy = minf(100.0, energy + 16.0 * dt)
	social = minf(100.0, social + 6.0 * dt)
	focus = minf(100.0, focus + 5.0 * dt)
	_state_timer -= dt

	if energy >= 95.0 or _state_timer <= 0.0:
		_low_energy_rolled = false
		coffee_taken.emit(agent_id, display_name)
		_spawn_popup("+Energia!")
		command_go_work()


func _tick_to_visit(dt: float) -> void:
	current_activity_label = "Visitando " + visit_target_name
	if _visit_target == null or not is_instance_valid(_visit_target):
		command_go_work()
		return

	var arrived: bool = _advance_path(dt)
	if arrived:
		if _visit_target == null or not is_instance_valid(_visit_target):
			command_go_work()
			return
		state = "chatting"
		_state_timer = randf_range(3.3, 3.9)
		current_activity_label = "Conversando com " + visit_target_name
		_face_node(_visit_target)
		chatter_blip.emit()

		var greeting: String = VISIT_GREETINGS[randi_range(0, VISIT_GREETINGS.size() - 1)]
		_show_bubble(greeting, 1.35, false)

		if _visit_target is AgentActor:
			var target_actor: AgentActor = _visit_target as AgentActor
			var reply: String = VISIT_REPLIES[randi_range(0, VISIT_REPLIES.size() - 1)]
			target_actor.receive_chat_reply(reply)


func _tick_chatting(dt: float) -> void:
	current_activity_label = "Conversando com " + visit_target_name
	social = minf(100.0, social + 15.0 * dt)
	focus = minf(100.0, focus + 4.0 * dt)

	if _visit_target != null and is_instance_valid(_visit_target):
		_face_node(_visit_target)
		if _visit_target is AgentActor:
			var colleague: AgentActor = _visit_target as AgentActor
			colleague.social = minf(100.0, colleague.social + 10.0 * dt)

	_state_timer -= dt
	if _state_timer <= 0.0:
		var done_name: String = visit_target_name
		_visit_target = null
		visit_target_name = ""
		visit_completed.emit(agent_id, done_name)
		_spawn_popup("+Social!")
		command_go_work()


func _tick_to_desk(dt: float) -> void:
	current_activity_label = "Voltando à mesa"
	var arrived: bool = _advance_path(dt)
	if arrived:
		position = seat_pos
		_target_yaw = 0.0
		state = "working"
		current_activity_label = "Trabalhando"


func _tick_burnout(dt: float) -> void:
	current_activity_label = "Burnout (Exausto!)"
	_target_yaw = 0.0
	_low_energy_nag_timer -= dt
	if _low_energy_nag_timer <= 0.0 and _bubble_timer <= 0.0:
		_low_energy_nag_timer = 4.5
		_show_bubble("Exausto! Café!", 3.8, true)


func _advance_path(dt: float) -> bool:
	if _path.is_empty():
		return true

	var step: float = MOVE_SPEED * dt
	while not _path.is_empty() and step > 0.0:
		var next_pt: Vector3 = _path[0]
		var target_pt: Vector3 = Vector3(next_pt.x, 0.0, next_pt.z)
		var cur_pt: Vector3 = Vector3(position.x, 0.0, position.z)
		var diff: Vector3 = target_pt - cur_pt
		var dist: float = diff.length()
		if dist > 0.01:
			_target_yaw = atan2(diff.x, diff.z)

		if dist <= ARRIVAL_EPSILON or dist <= step:
			position = target_pt
			step -= dist
			_path.remove_at(0)
		else:
			position = cur_pt + (diff / dist) * step
			step = 0.0

	position.y = 0.0
	_is_moving = true
	_walk_cycle += dt * 11.5
	return _path.is_empty()


func _face_node(target_node: Node3D) -> void:
	if target_node == null or not is_instance_valid(target_node):
		return
	var diff: Vector3 = target_node.position - position
	if Vector2(diff.x, diff.z).length() > 0.04:
		_target_yaw = atan2(diff.x, diff.z)


func _find_visit_candidate(all_agents: Array) -> AgentActor:
	var friend_candidates: Array[AgentActor] = []
	var other_candidates: Array[AgentActor] = []

	for item: Variant in all_agents:
		if not (item is AgentActor):
			continue
		var candidate: AgentActor = item as AgentActor
		if not is_instance_valid(candidate) or candidate == self:
			continue
		if candidate.state != "working":
			continue
		if friends.has(candidate.agent_id):
			friend_candidates.append(candidate)
		else:
			other_candidates.append(candidate)

	if not friend_candidates.is_empty():
		return friend_candidates[randi_range(0, friend_candidates.size() - 1)]
	if not other_candidates.is_empty():
		return other_candidates[randi_range(0, other_candidates.size() - 1)]
	return null


func _clamp_to_room(pt: Vector3, room_id: String, margin: float) -> Vector3:
	if not _room_map.has(room_id):
		return Vector3(pt.x, 0.0, pt.z)
	var room_data: Variant = _room_map[room_id]
	if not (room_data is Dictionary):
		return Vector3(pt.x, 0.0, pt.z)
	var room_dict: Dictionary = room_data as Dictionary
	var raw_bounds: Variant = room_dict.get("bounds", Rect2())
	if not (raw_bounds is Rect2):
		return Vector3(pt.x, 0.0, pt.z)
	var bounds: Rect2 = raw_bounds as Rect2
	var min_x: float = bounds.position.x + margin
	var max_x: float = maxf(min_x, bounds.end.x - margin)
	var min_z: float = bounds.position.y + margin
	var max_z: float = maxf(min_z, bounds.end.y - margin)
	return Vector3(clampf(pt.x, min_x, max_x), 0.0, clampf(pt.z, min_z, max_z))


func _pick_speech_line(fallback: String) -> String:
	if speech_lines.is_empty():
		return fallback
	return speech_lines[randi_range(0, speech_lines.size() - 1)]


func _show_bubble(text: String, duration: float, is_warning: bool) -> void:
	if text.is_empty():
		return
	_bubble_text = text
	_bubble_duration = maxf(0.5, duration)
	_bubble_timer = _bubble_duration
	_bubble_is_warning = is_warning


func _spawn_popup(text: String) -> void:
	if text.is_empty():
		return
	_popup_text = text
	_popup_timer = 1.65


func _build_character_mesh() -> void:
	_shirt_mat = _make_mat(shirt_color, 0.72)
	_hair_mat = _make_mat(hair_color, 0.78)
	_skin_mat = _make_mat(skin_color, 0.68)
	_pants_mat = _make_mat(Color("#2c3240"), 0.85)
	_shoe_mat = _make_mat(Color("#1b2029"), 0.70)
	_collar_mat = _make_mat(Color("#f4f6fa"), 0.65)
	_eye_mat = _make_mat(Color("#1a1e28"), 0.30)

	# Floor selection / hover / burnout indicator ring (no 3D Plumbob)
	_ring_mat = StandardMaterial3D.new()
	_ring_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_ring_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_ring_mat.albedo_color = Color("#2a9df4")

	var ring_mesh: TorusMesh = TorusMesh.new()
	ring_mesh.inner_radius = 0.40
	ring_mesh.outer_radius = 0.50
	ring_mesh.rings = 28
	ring_mesh.ring_segments = 10

	_selection_ring = MeshInstance3D.new()
	_selection_ring.name = "SelectionRing"
	_selection_ring.mesh = ring_mesh
	_selection_ring.material_override = _ring_mat
	_selection_ring.position = Vector3(0.0, 0.03, 0.0)
	_selection_ring.scale = Vector3(1.0, 0.14, 1.0)
	_selection_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_selection_ring.visible = false
	add_child(_selection_ring)

	# Character root rig
	_rig = Node3D.new()
	_rig.name = "Rig"
	add_child(_rig)

	# Legs (pivot at hip height y = 0.54)
	_left_leg_pivot = _build_leg("LeftLegPivot", Vector3(0.105, 0.54, 0.0))
	_right_leg_pivot = _build_leg("RightLegPivot", Vector3(-0.105, 0.54, 0.0))
	_rig.add_child(_left_leg_pivot)
	_rig.add_child(_right_leg_pivot)

	# Torso pivot at pelvis/waist y = 0.54
	_torso_pivot = Node3D.new()
	_torso_pivot.name = "TorsoPivot"
	_torso_pivot.position = Vector3(0.0, 0.54, 0.0)
	_rig.add_child(_torso_pivot)

	# Stylized rounded torso
	var torso_mesh: CapsuleMesh = CapsuleMesh.new()
	torso_mesh.radius = 0.205
	torso_mesh.height = 0.62
	torso_mesh.radial_segments = 18
	torso_mesh.rings = 8

	var torso_mi: MeshInstance3D = MeshInstance3D.new()
	torso_mi.name = "Torso"
	torso_mi.mesh = torso_mesh
	torso_mi.material_override = _shirt_mat
	torso_mi.position = Vector3(0.0, 0.28, 0.0)
	torso_mi.scale = Vector3(1.06, 1.0, 0.78)
	torso_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	_torso_pivot.add_child(torso_mi)

	# Subtle white shirt collar ring + front V detail
	var collar_ring_mesh: CylinderMesh = CylinderMesh.new()
	collar_ring_mesh.top_radius = 0.125
	collar_ring_mesh.bottom_radius = 0.145
	collar_ring_mesh.height = 0.055
	collar_ring_mesh.radial_segments = 16

	var collar_mi: MeshInstance3D = MeshInstance3D.new()
	collar_mi.name = "Collar"
	collar_mi.mesh = collar_ring_mesh
	collar_mi.material_override = _collar_mat
	collar_mi.position = Vector3(0.0, 0.545, 0.01)
	collar_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	_torso_pivot.add_child(collar_mi)

	var collar_tab_mesh: BoxMesh = BoxMesh.new()
	collar_tab_mesh.size = Vector3(0.11, 0.07, 0.045)

	var collar_tab: MeshInstance3D = MeshInstance3D.new()
	collar_tab.name = "CollarFront"
	collar_tab.mesh = collar_tab_mesh
	collar_tab.material_override = _collar_mat
	collar_tab.position = Vector3(0.0, 0.50, 0.14)
	collar_tab.rotation.x = 0.22
	collar_tab.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_torso_pivot.add_child(collar_tab)

	# Arms
	_left_arm_pivot = _build_arm("LeftArmPivot", Vector3(0.265, 0.48, 0.0))
	_right_arm_pivot = _build_arm("RightArmPivot", Vector3(-0.265, 0.48, 0.0))
	_torso_pivot.add_child(_left_arm_pivot)
	_torso_pivot.add_child(_right_arm_pivot)

	# Cute coffee mug attached to right hand (shown during "coffee" state)
	_coffee_mug = _build_coffee_mug()
	_coffee_mug.position = Vector3(0.0, -0.36, 0.085)
	_coffee_mug.visible = false
	_right_arm_pivot.add_child(_coffee_mug)

	# Head pivot on top of torso
	_head_pivot = Node3D.new()
	_head_pivot.name = "HeadPivot"
	_head_pivot.position = Vector3(0.0, 0.585, 0.0)
	_torso_pivot.add_child(_head_pivot)

	var neck_mesh: CylinderMesh = CylinderMesh.new()
	neck_mesh.top_radius = 0.075
	neck_mesh.bottom_radius = 0.085
	neck_mesh.height = 0.10
	neck_mesh.radial_segments = 14

	var neck_mi: MeshInstance3D = MeshInstance3D.new()
	neck_mi.name = "Neck"
	neck_mi.mesh = neck_mesh
	neck_mi.material_override = _skin_mat
	neck_mi.position = Vector3(0.0, 0.025, 0.0)
	neck_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	_head_pivot.add_child(neck_mi)

	var head_mesh: SphereMesh = SphereMesh.new()
	head_mesh.radius = 0.232
	head_mesh.height = 0.464
	head_mesh.radial_segments = 20
	head_mesh.rings = 12

	var head_mi: MeshInstance3D = MeshInstance3D.new()
	head_mi.name = "Head"
	head_mi.mesh = head_mesh
	head_mi.material_override = _skin_mat
	head_mi.position = Vector3(0.0, 0.235, 0.0)
	head_mi.scale = Vector3(1.0, 1.04, 0.96)
	head_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	_head_pivot.add_child(head_mi)

	# Cute dark eye dots facing +Z
	var eye_mesh: SphereMesh = SphereMesh.new()
	eye_mesh.radius = 0.026
	eye_mesh.height = 0.052
	eye_mesh.radial_segments = 10
	eye_mesh.rings = 6

	var left_eye: MeshInstance3D = MeshInstance3D.new()
	left_eye.name = "LeftEye"
	left_eye.mesh = eye_mesh
	left_eye.material_override = _eye_mat
	left_eye.position = Vector3(0.078, 0.24, 0.212)
	left_eye.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_head_pivot.add_child(left_eye)

	var right_eye: MeshInstance3D = MeshInstance3D.new()
	right_eye.name = "RightEye"
	right_eye.mesh = eye_mesh
	right_eye.material_override = _eye_mat
	right_eye.position = Vector3(-0.078, 0.24, 0.212)
	right_eye.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_head_pivot.add_child(right_eye)

	# Stylized sculpted hair cap (crown + front tuft + back volume)
	var crown_mesh: SphereMesh = SphereMesh.new()
	crown_mesh.radius = 0.246
	crown_mesh.height = 0.492
	crown_mesh.radial_segments = 18
	crown_mesh.rings = 10

	var hair_crown: MeshInstance3D = MeshInstance3D.new()
	hair_crown.name = "HairCrown"
	hair_crown.mesh = crown_mesh
	hair_crown.material_override = _hair_mat
	hair_crown.position = Vector3(0.0, 0.305, -0.025)
	hair_crown.scale = Vector3(1.04, 0.80, 1.02)
	hair_crown.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	_head_pivot.add_child(hair_crown)

	var hair_back_mesh: SphereMesh = SphereMesh.new()
	hair_back_mesh.radius = 0.215
	hair_back_mesh.height = 0.43
	hair_back_mesh.radial_segments = 16
	hair_back_mesh.rings = 8

	var hair_back: MeshInstance3D = MeshInstance3D.new()
	hair_back.name = "HairBack"
	hair_back.mesh = hair_back_mesh
	hair_back.material_override = _hair_mat
	hair_back.position = Vector3(0.0, 0.225, -0.095)
	hair_back.scale = Vector3(1.04, 0.86, 0.78)
	hair_back.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	_head_pivot.add_child(hair_back)

	var tuft_mesh: SphereMesh = SphereMesh.new()
	tuft_mesh.radius = 0.135
	tuft_mesh.height = 0.27
	tuft_mesh.radial_segments = 14
	tuft_mesh.rings = 8

	var hair_tuft: MeshInstance3D = MeshInstance3D.new()
	hair_tuft.name = "HairTuft"
	hair_tuft.mesh = tuft_mesh
	hair_tuft.material_override = _hair_mat
	hair_tuft.position = Vector3(0.02, 0.425, 0.10)
	hair_tuft.scale = Vector3(1.32, 0.50, 0.76)
	hair_tuft.rotation = Vector3(0.18, 0.0, -0.10)
	hair_tuft.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	_head_pivot.add_child(hair_tuft)


func _build_leg(pivot_name: String, pivot_pos: Vector3) -> Node3D:
	var pivot: Node3D = Node3D.new()
	pivot.name = pivot_name
	pivot.position = pivot_pos

	var leg_mesh: CapsuleMesh = CapsuleMesh.new()
	leg_mesh.radius = 0.082
	leg_mesh.height = 0.50
	leg_mesh.radial_segments = 12
	leg_mesh.rings = 6

	var leg_mi: MeshInstance3D = MeshInstance3D.new()
	leg_mi.name = "LegMesh"
	leg_mi.mesh = leg_mesh
	leg_mi.material_override = _pants_mat
	leg_mi.position = Vector3(0.0, -0.24, 0.0)
	leg_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	pivot.add_child(leg_mi)

	var shoe_mesh: BoxMesh = BoxMesh.new()
	shoe_mesh.size = Vector3(0.145, 0.095, 0.23)

	var shoe_mi: MeshInstance3D = MeshInstance3D.new()
	shoe_mi.name = "ShoeMesh"
	shoe_mi.mesh = shoe_mesh
	shoe_mi.material_override = _shoe_mat
	shoe_mi.position = Vector3(0.0, -0.49, 0.045)
	shoe_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	pivot.add_child(shoe_mi)

	return pivot


func _build_arm(pivot_name: String, pivot_pos: Vector3) -> Node3D:
	var pivot: Node3D = Node3D.new()
	pivot.name = pivot_name
	pivot.position = pivot_pos

	var sleeve_mesh: CapsuleMesh = CapsuleMesh.new()
	sleeve_mesh.radius = 0.068
	sleeve_mesh.height = 0.34
	sleeve_mesh.radial_segments = 12
	sleeve_mesh.rings = 6

	var sleeve_mi: MeshInstance3D = MeshInstance3D.new()
	sleeve_mi.name = "Sleeve"
	sleeve_mi.mesh = sleeve_mesh
	sleeve_mi.material_override = _shirt_mat
	sleeve_mi.position = Vector3(0.0, -0.155, 0.0)
	sleeve_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	pivot.add_child(sleeve_mi)

	var hand_mesh: SphereMesh = SphereMesh.new()
	hand_mesh.radius = 0.066
	hand_mesh.height = 0.132
	hand_mesh.radial_segments = 12
	hand_mesh.rings = 6

	var hand_mi: MeshInstance3D = MeshInstance3D.new()
	hand_mi.name = "Hand"
	hand_mi.mesh = hand_mesh
	hand_mi.material_override = _skin_mat
	hand_mi.position = Vector3(0.0, -0.345, 0.0)
	hand_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	pivot.add_child(hand_mi)

	return pivot


func _build_coffee_mug() -> Node3D:
	var mug_root: Node3D = Node3D.new()
	mug_root.name = "CoffeeMug"

	var ceramic_mat: StandardMaterial3D = _make_mat(Color("#faf6ef"), 0.35)
	var coffee_mat: StandardMaterial3D = _make_mat(Color("#472613"), 0.25)

	var body_mesh: CylinderMesh = CylinderMesh.new()
	body_mesh.top_radius = 0.056
	body_mesh.bottom_radius = 0.048
	body_mesh.height = 0.115
	body_mesh.radial_segments = 14

	var body_mi: MeshInstance3D = MeshInstance3D.new()
	body_mi.name = "MugBody"
	body_mi.mesh = body_mesh
	body_mi.material_override = ceramic_mat
	body_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	mug_root.add_child(body_mi)

	var top_mesh: CylinderMesh = CylinderMesh.new()
	top_mesh.top_radius = 0.046
	top_mesh.bottom_radius = 0.046
	top_mesh.height = 0.012
	top_mesh.radial_segments = 14

	var coffee_mi: MeshInstance3D = MeshInstance3D.new()
	coffee_mi.name = "CoffeeLiquid"
	coffee_mi.mesh = top_mesh
	coffee_mi.material_override = coffee_mat
	coffee_mi.position = Vector3(0.0, 0.054, 0.0)
	coffee_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mug_root.add_child(coffee_mi)

	var handle_mesh: TorusMesh = TorusMesh.new()
	handle_mesh.inner_radius = 0.016
	handle_mesh.outer_radius = 0.030
	handle_mesh.rings = 12
	handle_mesh.ring_segments = 8

	var handle_mi: MeshInstance3D = MeshInstance3D.new()
	handle_mi.name = "MugHandle"
	handle_mi.mesh = handle_mesh
	handle_mi.material_override = ceramic_mat
	handle_mi.position = Vector3(-0.056, 0.0, 0.0)
	handle_mi.rotation = Vector3(PI * 0.5, 0.0, 0.0)
	handle_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mug_root.add_child(handle_mi)

	return mug_root


func _make_mat(color: Color, roughness_val: float) -> StandardMaterial3D:
	var mat: StandardMaterial3D = StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = roughness_val
	mat.metallic = 0.0
	return mat


func _apply_character_colors() -> void:
	if _shirt_mat != null:
		_shirt_mat.albedo_color = shirt_color
	if _hair_mat != null:
		_hair_mat.albedo_color = hair_color
	if _skin_mat != null:
		_skin_mat.albedo_color = skin_color


func _update_visuals(delta: float) -> void:
	if not _mesh_built or _rig == null:
		return

	var t: float = _visual_time
	var blend: float = minf(1.0, 12.0 * maxf(delta, 0.001))

	# Smooth yaw rotation
	rotation.y = lerp_angle(rotation.y, _target_yaw, minf(1.0, 10.0 * maxf(delta, 0.001)))

	# Floor selection / hover / burnout ring
	if _selection_ring != null and _ring_mat != null:
		if state == "burnout":
			var pulse: float = 0.5 + 0.5 * sin(t * 7.0)
			var ring_s: float = (1.12 if is_selected else 1.0) + pulse * 0.14
			_selection_ring.visible = true
			_selection_ring.scale = Vector3(ring_s, 0.14, ring_s)
			var col: Color = Color("#f05454")
			col.a = 0.62 + pulse * 0.34
			_ring_mat.albedo_color = col
		elif is_selected:
			var pulse_sel: float = 0.5 + 0.5 * sin(t * 4.5)
			var ring_s_sel: float = 1.05 + pulse_sel * 0.07
			_selection_ring.visible = true
			_selection_ring.scale = Vector3(ring_s_sel, 0.14, ring_s_sel)
			var col_sel: Color = Color("#2a9df4")
			col_sel.a = 0.88
			_ring_mat.albedo_color = col_sel
		elif is_hovered:
			_selection_ring.visible = true
			_selection_ring.scale = Vector3(1.0, 0.14, 1.0)
			_ring_mat.albedo_color = Color(1.0, 1.0, 1.0, 0.58)
		else:
			_selection_ring.visible = false

	var is_seated: bool = (not _is_moving) and (state == "working" or state == "burnout") and (position.distance_to(seat_pos) < 0.45)

	var target_rig_y: float = 0.0
	var target_rig_z: float = 0.0
	var target_torso_x: float = 0.0
	var target_torso_z: float = 0.0
	var target_head_x: float = 0.0
	var target_head_y: float = 0.0
	var target_head_z: float = 0.0
	var target_l_leg_x: float = 0.0
	var target_r_leg_x: float = 0.0
	var target_l_arm_x: float = 0.0
	var target_r_arm_x: float = 0.0
	var target_l_arm_z: float = 0.10
	var target_r_arm_z: float = -0.10

	if _is_moving:
		var stride: float = sin(_walk_cycle)
		target_rig_y = absf(stride) * 0.065
		target_torso_x = 0.06
		target_torso_z = stride * 0.04
		target_l_leg_x = stride * 0.65
		target_r_leg_x = -stride * 0.65
		target_l_arm_x = -stride * 0.55
		target_r_arm_x = stride * 0.55
		target_l_arm_z = 0.12
		target_r_arm_z = -0.12
	elif state == "burnout":
		var sigh: float = sin(t * 2.0 + _anim_phase)
		target_rig_y = -0.20 if is_seated else -0.04
		target_rig_z = 0.04 if is_seated else 0.0
		target_torso_x = 0.36 + sigh * 0.03
		target_head_x = 0.34 + sigh * 0.04
		target_head_z = 0.14
		target_l_leg_x = -1.22 if is_seated else 0.0
		target_r_leg_x = -1.22 if is_seated else 0.0
		target_l_arm_x = -0.22
		target_r_arm_x = -0.22
		target_l_arm_z = 0.18
		target_r_arm_z = -0.18
	elif state == "working" and is_seated:
		var type_l: float = sin(t * 17.5 + _anim_phase) * 0.14
		var type_r: float = -type_l
		target_rig_y = -0.18
		target_torso_x = 0.08 + sin(t * 2.6 + _anim_phase) * 0.015
		target_head_x = 0.10 + sin(t * 1.9 + _anim_phase) * 0.025
		target_head_y = sin(t * 1.2 + _anim_phase) * 0.08
		target_l_leg_x = -1.25
		target_r_leg_x = -1.25
		target_l_arm_x = -1.12 + type_l
		target_r_arm_x = -1.12 + type_r
		target_l_arm_z = -0.14
		target_r_arm_z = 0.14
	elif state == "coffee":
		var sip: float = 0.5 + 0.5 * sin(t * 2.6 + _anim_phase)
		target_rig_y = sin(t * 2.2 + _anim_phase) * 0.015
		target_torso_x = -0.02
		target_head_x = -0.06 * sip
		target_l_arm_x = -0.12
		target_r_arm_x = -1.18 - sip * 0.34
		target_l_arm_z = 0.12
		target_r_arm_z = 0.14
	elif state == "chatting":
		var wave_l: float = sin(t * 6.5 + _anim_phase)
		var wave_r: float = cos(t * 5.8 + _anim_phase)
		target_rig_y = absf(sin(t * 4.5 + _anim_phase)) * 0.028
		target_torso_x = 0.03
		target_head_x = sin(t * 4.2 + _anim_phase) * 0.08
		target_head_y = sin(t * 2.8 + _anim_phase) * 0.10
		target_l_arm_x = -0.78 + wave_l * 0.28
		target_r_arm_x = -0.88 + wave_r * 0.32
		target_l_arm_z = 0.24
		target_r_arm_z = -0.24
	else:
		# Calm standing idle
		target_rig_y = sin(t * 2.4 + _anim_phase) * 0.012
		target_l_arm_z = 0.10
		target_r_arm_z = -0.10

	_rig.position.y = lerpf(_rig.position.y, target_rig_y, blend)
	_rig.position.z = lerpf(_rig.position.z, target_rig_z, blend)

	_torso_pivot.rotation.x = lerpf(_torso_pivot.rotation.x, target_torso_x, blend)
	_torso_pivot.rotation.z = lerpf(_torso_pivot.rotation.z, target_torso_z, blend)

	_head_pivot.rotation.x = lerpf(_head_pivot.rotation.x, target_head_x, blend)
	_head_pivot.rotation.y = lerpf(_head_pivot.rotation.y, target_head_y, blend)
	_head_pivot.rotation.z = lerpf(_head_pivot.rotation.z, target_head_z, blend)

	_left_leg_pivot.rotation.x = lerpf(_left_leg_pivot.rotation.x, target_l_leg_x, blend)
	_right_leg_pivot.rotation.x = lerpf(_right_leg_pivot.rotation.x, target_r_leg_x, blend)

	_left_arm_pivot.rotation.x = lerpf(_left_arm_pivot.rotation.x, target_l_arm_x, blend)
	_left_arm_pivot.rotation.z = lerpf(_left_arm_pivot.rotation.z, target_l_arm_z, blend)

	_right_arm_pivot.rotation.x = lerpf(_right_arm_pivot.rotation.x, target_r_arm_x, blend)
	_right_arm_pivot.rotation.z = lerpf(_right_arm_pivot.rotation.z, target_r_arm_z, blend)

	if _coffee_mug != null:
		var show_mug: bool = (state == "coffee")
		_coffee_mug.visible = show_mug
		if show_mug:
			# Keep coffee mug upright as the right arm lifts to sip
			_coffee_mug.rotation.x = -_right_arm_pivot.rotation.x
