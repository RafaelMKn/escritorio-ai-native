class_name AgentActor
extends Node3D

const SEAT_OFFSET: Vector3 = Vector3(0.0, 0.0, -0.62)
const MAX_RECENT_LOGS: int = 12

var agent_id: String = ""
var display_name: String = ""
var role: String = ""
var sector_id: String = "lideranca"
var desk_pos: Vector3 = Vector3.ZERO
var seat_pos: Vector3 = Vector3.ZERO
var shirt_color: Color = Color.WHITE
var hair_color: Color = Color("#2b2623")
var skin_color: Color = Color("#f0c29e")

var runtime_status: String = "idle" # working, idle, waiting, error, offline
var current_task: String = ""
var last_update: String = "agora"
var provider_id: String = "openbot_local"
var recent_logs: Array[String] = []

var is_selected: bool = false
var is_hovered: bool = false

var _room_map: Dictionary = {}
var _rooms: Array[Dictionary] = []

var _visual_time: float = 0.0
var _anim_phase: float = 0.0
var _target_yaw: float = 0.0
var _command_feedback_timer: float = 0.0

var _bubble_text: String = ""
var _bubble_timer: float = 0.0
var _bubble_is_warning: bool = false

# 3D rig references
var _mesh_built: bool = false
var _rig: Node3D = null
var _torso_pivot: Node3D = null
var _head_pivot: Node3D = null
var _left_leg_pivot: Node3D = null
var _right_leg_pivot: Node3D = null
var _left_arm_pivot: Node3D = null
var _right_arm_pivot: Node3D = null
var _selection_ring: MeshInstance3D = null

# Reusable materials for clean color & offline dimming updates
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
	if _bubble_timer > 0.0:
		_bubble_timer = maxf(0.0, _bubble_timer - delta)
		if _bubble_timer <= 0.0:
			_bubble_text = ""
			_bubble_is_warning = false
	if _command_feedback_timer > 0.0:
		_command_feedback_timer = maxf(0.0, _command_feedback_timer - delta)
	_update_visuals(delta)


func setup(info: Dictionary, room_map_ref: Dictionary, rooms_ref: Array[Dictionary]) -> void:
	_room_map = room_map_ref
	_rooms = rooms_ref

	agent_id = str(info.get("id", ""))
	display_name = str(info.get("name", "Agente"))
	role = str(info.get("role", ""))
	sector_id = str(info.get("sector", "lideranca"))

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

	seat_pos = desk_pos + SEAT_OFFSET
	position = seat_pos
	rotation = Vector3.ZERO
	_target_yaw = 0.0
	_anim_phase = randf_range(0.0, TAU)
	_bubble_text = ""
	_bubble_timer = 0.0
	_bubble_is_warning = false
	_command_feedback_timer = 0.0
	recent_logs.clear()

	if not _mesh_built:
		_build_character_mesh()
		_mesh_built = true

	apply_runtime_state(info)
	_update_visuals(0.016)


func apply_runtime_state(info: Dictionary) -> void:
	var prev_status: String = runtime_status

	var raw_name: String = str(info.get("name", "")).strip_edges()
	if not raw_name.is_empty():
		display_name = raw_name

	var raw_role: String = str(info.get("role", "")).strip_edges()
	if not raw_role.is_empty():
		role = raw_role

	var raw_sector: String = str(info.get("sector", "")).strip_edges()
	if not raw_sector.is_empty():
		sector_id = raw_sector

	var raw_status: String = str(info.get("status", ""))
	var working_fallback: bool = bool(info.get("working_now", false))
	runtime_status = AgentProvider.normalize_status(raw_status, working_fallback)

	var raw_task: String = str(info.get("current_task", "")).strip_edges()
	if raw_task.is_empty():
		raw_task = str(info.get("task_label", "")).strip_edges()
	current_task = raw_task

	var raw_update: String = str(info.get("last_update", "")).strip_edges()
	if not raw_update.is_empty():
		last_update = raw_update

	var raw_provider: String = str(info.get("provider", "")).strip_edges()
	if not raw_provider.is_empty():
		provider_id = raw_provider

	var raw_logs: Variant = info.get("recent_logs", null)
	if raw_logs is Array:
		var incoming: Array[String] = []
		for item: Variant in raw_logs as Array:
			var entry: String = str(item).strip_edges()
			if not entry.is_empty():
				incoming.append(entry)
		if not incoming.is_empty():
			recent_logs = incoming
			_trim_logs()

	if prev_status != runtime_status and _visual_time > 0.25:
		_append_log("Status: %s" % get_status_label())
		if runtime_status == "error":
			_show_bubble("Atenção: erro!", 3.2, true)
		elif runtime_status == "waiting":
			_show_bubble("Aguardando entrada", 2.8, false)

	_apply_character_colors()


func record_command(cmd_text: String) -> void:
	var clean: String = cmd_text.strip_edges()
	if clean.is_empty():
		return
	var now: Dictionary = Time.get_time_dict_from_system()
	var stamp: String = "%02d:%02d" % [int(now.get("hour", 0)), int(now.get("minute", 0))]
	_append_log("[%s] Comando: %s" % [stamp, clean])
	current_task = clean
	last_update = "agora"
	if runtime_status == "idle" or runtime_status == "waiting":
		runtime_status = "working"
		_apply_character_colors()
	var short_text: String = clean if clean.length() <= 30 else (clean.substr(0, 27) + "...")
	_show_bubble(short_text, 3.2, false)
	_command_feedback_timer = 1.6


func get_badge_world_pos() -> Vector3:
	return global_position + Vector3(0.0, 2.05, 0.0)


func get_bubble_text() -> String:
	return _bubble_text


func is_bubble_warning() -> bool:
	return _bubble_is_warning or runtime_status == "error"


func get_status_label() -> String:
	match runtime_status:
		"working":
			return "Em execução"
		"idle":
			return "Livre"
		"waiting":
			return "Aguardando"
		"error":
			return "Erro"
		"offline":
			return "Offline"
		_:
			return "Livre"


func get_status_text() -> String:
	if runtime_status == "offline":
		return "Offline"
	if not current_task.is_empty():
		return current_task if current_task.length() <= 28 else (current_task.substr(0, 25) + "...")
	return get_status_label()


func _append_log(line: String) -> void:
	if line.is_empty():
		return
	recent_logs.append(line)
	_trim_logs()


func _trim_logs() -> void:
	while recent_logs.size() > MAX_RECENT_LOGS:
		recent_logs.remove_at(0)


func _show_bubble(text: String, duration: float, is_warning: bool) -> void:
	if text.is_empty():
		return
	_bubble_text = text
	_bubble_timer = maxf(0.5, duration)
	_bubble_is_warning = is_warning


func _build_character_mesh() -> void:
	_shirt_mat = _make_mat(shirt_color, 0.72)
	_hair_mat = _make_mat(hair_color, 0.78)
	_skin_mat = _make_mat(skin_color, 0.68)
	_pants_mat = _make_mat(Color("#2c3240"), 0.85)
	_shoe_mat = _make_mat(Color("#1b2029"), 0.70)
	_collar_mat = _make_mat(Color("#f4f6fa"), 0.65)
	_eye_mat = _make_mat(Color("#1a1e28"), 0.30)

	# Floor selection / hover / runtime alert indicator ring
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

	# Eye dots facing +Z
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

	# Stylized sculpted hair cap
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


func _make_mat(color: Color, roughness_val: float) -> StandardMaterial3D:
	var mat: StandardMaterial3D = StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = roughness_val
	mat.metallic = 0.0
	return mat


func _apply_character_colors() -> void:
	var is_offline: bool = (runtime_status == "offline")
	var dim_tint: Color = Color("#7d8594")
	var dim_amt: float = 0.62 if is_offline else 0.0

	if _shirt_mat != null:
		_shirt_mat.albedo_color = shirt_color.lerp(dim_tint, dim_amt)
	if _hair_mat != null:
		_hair_mat.albedo_color = hair_color.lerp(dim_tint, dim_amt * 0.85)
	if _skin_mat != null:
		_skin_mat.albedo_color = skin_color.lerp(dim_tint, dim_amt * 0.75)
	if _pants_mat != null:
		_pants_mat.albedo_color = Color("#2c3240").lerp(dim_tint, dim_amt * 0.5)
	if _collar_mat != null:
		_collar_mat.albedo_color = Color("#f4f6fa").lerp(dim_tint, dim_amt * 0.7)


func _update_visuals(delta: float) -> void:
	if not _mesh_built or _rig == null:
		return

	var t: float = _visual_time
	var blend: float = minf(1.0, 12.0 * maxf(delta, 0.001))

	rotation.y = lerp_angle(rotation.y, _target_yaw, minf(1.0, 10.0 * maxf(delta, 0.001)))

	# Floor ring reflects runtime alerts, command feedback, selection, and hover
	if _selection_ring != null and _ring_mat != null:
		if _command_feedback_timer > 0.0:
			var pulse_cmd: float = 0.5 + 0.5 * sin(t * 14.0)
			var ring_cmd: float = 1.08 + pulse_cmd * 0.16
			_selection_ring.visible = true
			_selection_ring.scale = Vector3(ring_cmd, 0.14, ring_cmd)
			var col_cmd: Color = Color("#25b884")
			col_cmd.a = 0.72 + pulse_cmd * 0.25
			_ring_mat.albedo_color = col_cmd
		elif runtime_status == "error":
			var pulse_err: float = 0.5 + 0.5 * sin(t * 7.5)
			var ring_err: float = (1.12 if is_selected else 1.02) + pulse_err * 0.14
			_selection_ring.visible = true
			_selection_ring.scale = Vector3(ring_err, 0.14, ring_err)
			var col_err: Color = Color("#f05454")
			col_err.a = 0.65 + pulse_err * 0.32
			_ring_mat.albedo_color = col_err
		elif is_selected:
			var pulse_sel: float = 0.5 + 0.5 * sin(t * 4.5)
			var ring_sel: float = 1.05 + pulse_sel * 0.07
			_selection_ring.visible = true
			_selection_ring.scale = Vector3(ring_sel, 0.14, ring_sel)
			var col_sel: Color = Color("#2a9df4")
			col_sel.a = 0.88
			_ring_mat.albedo_color = col_sel
		elif runtime_status == "waiting":
			var pulse_wait: float = 0.5 + 0.5 * sin(t * 4.0)
			var ring_wait: float = 1.00 + pulse_wait * 0.08
			_selection_ring.visible = true
			_selection_ring.scale = Vector3(ring_wait, 0.14, ring_wait)
			var col_wait: Color = Color("#e5a12c")
			col_wait.a = 0.48 + pulse_wait * 0.28
			_ring_mat.albedo_color = col_wait
		elif is_hovered:
			_selection_ring.visible = true
			_selection_ring.scale = Vector3(1.0, 0.14, 1.0)
			_ring_mat.albedo_color = Color(1.0, 1.0, 1.0, 0.58)
		else:
			_selection_ring.visible = false

	var target_rig_y: float = -0.18
	var target_rig_z: float = 0.0
	var target_torso_x: float = 0.0
	var target_torso_z: float = 0.0
	var target_head_x: float = 0.0
	var target_head_y: float = 0.0
	var target_head_z: float = 0.0
	var target_l_leg_x: float = -1.25
	var target_r_leg_x: float = -1.25
	var target_l_arm_x: float = -0.35
	var target_r_arm_x: float = -0.35
	var target_l_arm_z: float = 0.10
	var target_r_arm_z: float = -0.10

	match runtime_status:
		"working":
			var type_l: float = sin(t * 17.5 + _anim_phase) * 0.14
			var type_r: float = -type_l
			target_rig_y = -0.18
			target_torso_x = 0.08 + sin(t * 2.6 + _anim_phase) * 0.015
			target_head_x = 0.10 + sin(t * 1.9 + _anim_phase) * 0.025
			target_head_y = sin(t * 1.2 + _anim_phase) * 0.08
			target_l_arm_x = -1.12 + type_l
			target_r_arm_x = -1.12 + type_r
			target_l_arm_z = -0.14
			target_r_arm_z = 0.14
		"idle":
			var breathe: float = sin(t * 1.8 + _anim_phase)
			target_rig_y = -0.18 + breathe * 0.008
			target_torso_x = -0.05 + breathe * 0.015
			target_head_x = -0.02
			target_head_y = sin(t * 0.7 + _anim_phase) * 0.14
			target_l_arm_x = -0.28
			target_r_arm_x = -0.28
			target_l_arm_z = 0.14
			target_r_arm_z = -0.14
		"waiting":
			var look_wave: float = sin(t * 2.2 + _anim_phase)
			target_rig_y = -0.17
			target_torso_x = 0.02
			target_head_x = -0.08 + absf(look_wave) * 0.04
			target_head_y = look_wave * 0.28
			target_head_z = look_wave * 0.06
			target_l_arm_x = -0.45
			target_r_arm_x = -1.32 + sin(t * 3.4 + _anim_phase) * 0.10
			target_l_arm_z = 0.12
			target_r_arm_z = -0.22
		"error":
			var alert_wave: float = sin(t * 8.0 + _anim_phase)
			target_rig_y = -0.19
			target_rig_z = 0.03
			target_torso_x = 0.28 + sin(t * 3.0 + _anim_phase) * 0.03
			target_torso_z = alert_wave * 0.04
			target_head_x = 0.24
			target_head_y = alert_wave * 0.10
			target_head_z = 0.12
			target_l_arm_x = -0.70 + alert_wave * 0.06
			target_r_arm_x = -0.70 - alert_wave * 0.06
			target_l_arm_z = 0.20
			target_r_arm_z = -0.20
		"offline":
			target_rig_y = -0.21
			target_rig_z = 0.04
			target_torso_x = 0.22
			target_head_x = 0.36
			target_head_y = 0.0
			target_head_z = 0.04
			target_l_arm_x = -0.15
			target_r_arm_x = -0.15
			target_l_arm_z = 0.08
			target_r_arm_z = -0.08

	if _command_feedback_timer > 0.0:
		target_head_x += sin(t * 14.0) * 0.14
		target_rig_y += 0.025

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
