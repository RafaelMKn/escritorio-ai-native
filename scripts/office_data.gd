class_name OfficeData
extends RefCounted

# 3D isometric open-plan AI native office: X in [-12, +12], Z in [-9, +9]
const FLOOR_HALF_W: float = 12.0
const FLOOR_HALF_D: float = 9.0
const MAIN_HALL_Z: float = -0.35
const FRONT_HALL_Z: float = 3.15
const LEFT_AISLE_X: float = -4.25
const RIGHT_AISLE_X: float = 3.45

const WORK_SECTORS: Array[String] = [
	"lideranca",
	"engenharia",
	"conteudo",
	"crescimento",
	"operacoes",
	"lab",
]

const DEFAULT_SHIRT_PALETTE: Array[String] = [
	"#3c4b68",
	"#2a9df4",
	"#e35d77",
	"#25b884",
	"#e09f34",
	"#7c6ae6",
]

const DEFAULT_HAIR_PALETTE: Array[String] = [
	"#2d241e",
	"#4a3a2f",
	"#1f242c",
	"#5c3226",
	"#3d2822",
	"#635952",
]

const DEFAULT_SKIN_PALETTE: Array[String] = [
	"#f0c6a5",
	"#e4b38f",
	"#d89f79",
	"#f2c8a7",
	"#c98e68",
	"#ecc09d",
]

const DEFAULT_LINES: Array[String] = [
	"Tudo em ordem!",
	"Avançando na tarefa",
	"Pronto para o próximo passo",
]

static func get_rooms() -> Array[Dictionary]:
	return [
		{
			"id": "lideranca",
			"name": "Liderança",
			"tag": "LID",
			"bounds": Rect2(-11.8, -8.8, 7.3, 7.9), # X, Z, W, D
			"accent": Color("#e5a12c"),
			"door_inside": Vector3(-5.0, 0.0, -1.5),
			"door_outside": Vector3(LEFT_AISLE_X, 0.0, MAIN_HALL_Z),
		},
		{
			"id": "engenharia",
			"name": "Engenharia",
			"tag": "ENG",
			"bounds": Rect2(3.9, -8.8, 7.9, 7.9),
			"accent": Color("#2a9df4"),
			"door_inside": Vector3(4.3, 0.0, -1.4),
			"door_outside": Vector3(RIGHT_AISLE_X, 0.0, MAIN_HALL_Z),
		},
		{
			"id": "cafe",
			"name": "Copa & Lounge",
			"tag": "CAFÉ",
			"bounds": Rect2(-3.8, -8.8, 7.0, 11.4),
			"accent": Color("#37b874"),
			"door_inside": Vector3(-0.3, 0.0, -0.35),
			"door_outside": Vector3(-0.3, 0.0, MAIN_HALL_Z),
		},
		{
			"id": "conteudo",
			"name": "Conteúdo",
			"tag": "CONT",
			"bounds": Rect2(-11.8, 0.6, 7.3, 8.2),
			"accent": Color("#e85d75"),
			"door_inside": Vector3(-5.2, 0.0, 2.0),
			"door_outside": Vector3(LEFT_AISLE_X, 0.0, MAIN_HALL_Z),
		},
		{
			"id": "crescimento",
			"name": "Crescimento",
			"tag": "CRES",
			"bounds": Rect2(-3.6, 3.6, 6.6, 2.6),
			"accent": Color("#25b884"),
			"door_inside": Vector3(-0.3, 0.0, 3.7),
			"door_outside": Vector3(-0.3, 0.0, FRONT_HALL_Z),
		},
		{
			"id": "operacoes",
			"name": "Operações",
			"tag": "OPS",
			"bounds": Rect2(-3.6, 6.2, 6.6, 2.6),
			"accent": Color("#e59d35"),
			"door_inside": Vector3(-0.3, 0.0, 5.8),
			"door_outside": Vector3(-0.3, 0.0, FRONT_HALL_Z),
		},
		{
			"id": "lab",
			"name": "Pesquisa & Lab",
			"tag": "LAB",
			"bounds": Rect2(3.9, 0.6, 7.9, 8.2),
			"accent": Color("#7c6ae6"),
			"door_inside": Vector3(4.3, 0.0, 2.0),
			"door_outside": Vector3(RIGHT_AISLE_X, 0.0, MAIN_HALL_Z),
		},
	]

static func get_room_map() -> Dictionary:
	var result: Dictionary = {}
	for room: Dictionary in get_rooms():
		result[str(room["id"])] = room
	return result

static func get_coffee_spots() -> Array[Vector3]:
	return [
		Vector3(1.15, 0.0, -2.35), # Espresso machine front
		Vector3(1.20, 0.0, -1.05), # Water cooler front
		Vector3(0.45, 0.0, -3.25), # Lime vending machine front
		Vector3(-2.15, 0.0, -1.20), # Beside black sofas
		Vector3(-0.15, 0.0, 0.85), # Front of sofa
		Vector3(-1.35, 0.0, -3.45), # Planter / lounge spot
		Vector3(-2.15, 0.0, -5.85), # Chill TV beanbag spot 1
		Vector3(-0.85, 0.0, -5.85), # Chill TV beanbag spot 2
	]

static func get_desk_slots() -> Dictionary:
	return {
		"lideranca": [
			Vector3(-10.1, 0.0, -6.4),
			Vector3(-7.7, 0.0, -6.4),
			Vector3(-5.5, 0.0, -6.4),
			Vector3(-10.1, 0.0, -3.1),
			Vector3(-7.7, 0.0, -3.1),
			Vector3(-5.5, 0.0, -3.1),
		],
		"engenharia": [
			Vector3(5.4, 0.0, -6.5),
			Vector3(8.0, 0.0, -6.5),
			Vector3(10.4, 0.0, -6.5),
			Vector3(6.5, 0.0, -3.2),
			Vector3(9.5, 0.0, -3.2),
		],
		"conteudo": [
			Vector3(-9.7, 0.0, 2.3),
			Vector3(-6.7, 0.0, 2.3),
			Vector3(-9.7, 0.0, 5.7),
			Vector3(-6.7, 0.0, 5.7),
		],
		"crescimento": [
			Vector3(-1.8, 0.0, 4.7),
			Vector3(1.2, 0.0, 4.7),
		],
		"operacoes": [
			Vector3(-1.8, 0.0, 7.3),
			Vector3(1.2, 0.0, 7.3),
		],
		"lab": [
			Vector3(5.4, 0.0, 2.2),
			Vector3(8.0, 0.0, 2.2),
			Vector3(10.4, 0.0, 2.2),
			Vector3(5.4, 0.0, 5.8),
			Vector3(8.0, 0.0, 5.8),
			Vector3(10.4, 0.0, 5.8),
		],
	}

static func get_agent_config_candidates() -> Array[String]:
	var paths: Array[String] = []
	var env_path: String = OS.get_environment("OPENBOT_AGENTS_PATH").strip_edges()
	if not env_path.is_empty():
		paths.append(env_path)
	paths.append("user://agents.json")
	var home_dir: String = OS.get_environment("HOME").strip_edges()
	if home_dir.is_empty():
		home_dir = OS.get_environment("USERPROFILE").strip_edges()
	if not home_dir.is_empty():
		paths.append(home_dir.path_join("OpenBot/Shared/office-agents.json"))
	return paths

static func load_agents_from_path(path: String) -> Array[Dictionary]:
	if path.is_empty() or not FileAccess.file_exists(path):
		return []
	var file: FileAccess = FileAccess.open(path, FileAccess.READ)
	if file == null:
		return []
	var raw_text: String = file.get_as_text()
	file.close()
	var parsed: Variant = JSON.parse_string(raw_text)
	var raw_list: Array = []
	if parsed is Array:
		raw_list = parsed as Array
	elif parsed is Dictionary:
		var parsed_dict: Dictionary = parsed as Dictionary
		var nested: Variant = parsed_dict.get("agents", [])
		if nested is Array:
			raw_list = nested as Array
	else:
		return []
	return _normalize_agents(raw_list)

static func get_agents() -> Array[Dictionary]:
	return load_agents()

static func load_agents() -> Array[Dictionary]:
	var candidate_paths: Array[String] = get_agent_config_candidates()
	for path: String in candidate_paths:
		if not path.is_empty() and FileAccess.file_exists(path):
			return load_agents_from_path(path)
	return []

static func _normalize_agents(raw_list: Array) -> Array[Dictionary]:
	var desk_slots: Dictionary = get_desk_slots()
	var used_counts: Dictionary = {}
	for sector_key: String in WORK_SECTORS:
		used_counts[sector_key] = 0

	var used_ids: Dictionary = {}
	var normalized: Array[Dictionary] = []

	for idx: int in range(raw_list.size()):
		var entry: Variant = raw_list[idx]
		if not (entry is Dictionary):
			continue
		var raw: Dictionary = entry as Dictionary

		var requested_sector: String = str(raw.get("sector", "")).strip_edges().to_lower()
		var allocated: Dictionary = _allocate_desk(requested_sector, idx, desk_slots, used_counts)
		if allocated.is_empty():
			break
		var final_sector: String = str(allocated["sector"])
		var desk_pos: Vector3 = allocated["desk_pos"] as Vector3

		var raw_id: String = str(raw.get("id", "")).strip_edges()
		if raw_id.is_empty():
			raw_id = "agent_%d" % (idx + 1)
		var final_id: String = raw_id
		var suffix: int = 2
		while used_ids.has(final_id):
			final_id = "%s_%d" % [raw_id, suffix]
			suffix += 1
		used_ids[final_id] = true

		var display_name: String = str(raw.get("name", "")).strip_edges()
		if display_name.is_empty():
			display_name = final_id.capitalize()

		var role_str: String = str(raw.get("role", "")).strip_edges()
		if role_str.is_empty():
			role_str = "Agente IA"

		var task_label: String = str(raw.get("task_label", "")).strip_edges()
		if task_label.is_empty():
			task_label = "TAREFA"

		var current_task: String = str(raw.get("current_task", "")).strip_edges()
		if current_task.is_empty():
			current_task = task_label

		var raw_status: String = str(raw.get("status", "")).strip_edges().to_lower()
		var working_flag: bool = bool(raw.get("working_now", false))
		var status_str: String = AgentProvider.normalize_status(raw_status, working_flag)

		var last_update: String = str(raw.get("last_update", "")).strip_edges()
		if last_update.is_empty():
			last_update = "agora"

		var provider_str: String = str(raw.get("provider", "openbot_local")).strip_edges()
		if provider_str.is_empty():
			provider_str = "openbot_local"

		var sector_idx: int = maxi(0, WORK_SECTORS.find(final_sector))
		var default_shirt: Color = Color(DEFAULT_SHIRT_PALETTE[sector_idx % DEFAULT_SHIRT_PALETTE.size()])
		var default_hair: Color = Color(DEFAULT_HAIR_PALETTE[idx % DEFAULT_HAIR_PALETTE.size()])
		var default_skin: Color = Color(DEFAULT_SKIN_PALETTE[idx % DEFAULT_SKIN_PALETTE.size()])

		var shirt_color: Color = _parse_color(raw.get("shirt", null), default_shirt)
		var hair_color: Color = _parse_color(raw.get("hair", null), default_hair)
		var skin_color: Color = _parse_color(raw.get("skin", null), default_skin)

		var friends: Array[String] = []
		var raw_friends: Variant = raw.get("friends", [])
		if raw_friends is Array:
			for f_item: Variant in raw_friends as Array:
				var f_str: String = str(f_item).strip_edges()
				if not f_str.is_empty():
					friends.append(f_str)

		var lines: Array[String] = []
		var raw_lines: Variant = raw.get("lines", [])
		if raw_lines is Array:
			for l_item: Variant in raw_lines as Array:
				var l_str: String = str(l_item).strip_edges()
				if not l_str.is_empty():
					lines.append(l_str)
		if lines.is_empty():
			for default_line: String in DEFAULT_LINES:
				lines.append(default_line)

		var recent_logs: Array[String] = []
		var raw_logs: Variant = raw.get("recent_logs", [])
		if raw_logs is Array:
			for log_item: Variant in raw_logs as Array:
				var log_str: String = str(log_item).strip_edges()
				if not log_str.is_empty():
					recent_logs.append(log_str)

		normalized.append({
			"id": final_id,
			"name": display_name,
			"role": role_str,
			"sector": final_sector,
			"desk_pos": desk_pos,
			"shirt": shirt_color,
			"hair": hair_color,
			"skin": skin_color,
			"working_now": status_str == "working",
			"status": status_str,
			"current_task": current_task,
			"last_update": last_update,
			"provider": provider_str,
			"recent_logs": recent_logs,
			"friends": friends,
			"task_label": task_label,
			"lines": lines,
		})

	return normalized

static func _allocate_desk(requested_sector: String, index: int, desk_slots: Dictionary, used_counts: Dictionary) -> Dictionary:
	var candidate_order: Array[String] = []
	if WORK_SECTORS.has(requested_sector):
		candidate_order.append(requested_sector)
	var start_idx: int = index % WORK_SECTORS.size()
	for offset: int in range(WORK_SECTORS.size()):
		var sec: String = WORK_SECTORS[(start_idx + offset) % WORK_SECTORS.size()]
		if not candidate_order.has(sec):
			candidate_order.append(sec)

	for sec: String in candidate_order:
		var slots: Array = desk_slots.get(sec, []) as Array
		var used: int = int(used_counts.get(sec, 0))
		if used < slots.size():
			used_counts[sec] = used + 1
			return {
				"sector": sec,
				"desk_pos": slots[used] as Vector3,
			}
	return {}

static func _parse_color(raw_value: Variant, fallback: Color) -> Color:
	if raw_value is Color:
		return raw_value as Color
	if raw_value is String:
		var text: String = (raw_value as String).strip_edges()
		if not text.is_empty():
			return Color.from_string(text, fallback)
	return fallback

static func build_path(from_pos: Vector3, from_room: String, to_pos: Vector3, to_room: String, room_map: Dictionary) -> Array[Vector3]:
	var pts: Array[Vector3] = []
	if from_room == to_room:
		pts.append(Vector3(to_pos.x, 0.0, to_pos.z))
		return pts
	if room_map.has(from_room):
		var r_from: Dictionary = room_map[from_room]
		var d_in: Vector3 = r_from["door_inside"] as Vector3
		var d_out: Vector3 = r_from["door_outside"] as Vector3
		pts.append(d_in)
		pts.append(d_out)
		if absf(d_out.z - MAIN_HALL_Z) > 0.3:
			pts.append(Vector3(d_out.x, 0.0, MAIN_HALL_Z))
	if room_map.has(to_room):
		var r_to: Dictionary = room_map[to_room]
		var t_out: Vector3 = r_to["door_outside"] as Vector3
		var t_in: Vector3 = r_to["door_inside"] as Vector3
		if absf(t_out.z - MAIN_HALL_Z) > 0.3:
			pts.append(Vector3(t_out.x, 0.0, MAIN_HALL_Z))
		pts.append(t_out)
		pts.append(t_in)
	pts.append(Vector3(to_pos.x, 0.0, to_pos.z))
	return pts

static func find_room_at(pos: Vector3, rooms: Array[Dictionary]) -> String:
	var p2: Vector2 = Vector2(pos.x, pos.z)
	for room: Dictionary in rooms:
		var bounds: Rect2 = room["bounds"] as Rect2
		if bounds.has_point(p2):
			return str(room["id"])
	return "cafe"
