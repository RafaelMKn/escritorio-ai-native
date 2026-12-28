class_name OpenBotLocalProvider
extends AgentProvider

## Local connector for OpenBot (and generic JSON rosters).
## Supports instant auto-discovery of local OpenBot installations via openbot_bridge.py sync
## and reads agents from OPENBOT_AGENTS_PATH, user://agents.json, or ~/OpenBot/Shared/office-agents.json.

const DEMO_PATH: String = "res://agents.example.json"
const BRIDGE_RES_PATH: String = "res://scripts/bridge/openbot_bridge.py"

var _last_source: String = ""
var _last_connected: bool = false
var _last_message: String = "Aguardando conexão com OpenBot local"
var _last_sync_unix: int = 0
var _command_seq: int = 0
var _auto_bridge_enabled: bool = false


func get_provider_id() -> String:
	return "demo" if _demo_mode else "openbot_local"


func get_provider_name() -> String:
	return "Modo Exemplo" if _demo_mode else "OpenBot Local"


func get_connection_status() -> Dictionary:
	return {
		"connected": _last_connected,
		"provider_id": get_provider_id(),
		"provider_name": get_provider_name(),
		"source": _last_source,
		"message": _last_message,
		"last_sync_unix": _last_sync_unix,
	}


func detect_local_openbot() -> bool:
	return not _find_local_openbot_db().is_empty()


func connect_local_runtime() -> Dictionary:
	_demo_mode = false
	var sync_res: Dictionary = _run_bridge_sync()
	if bool(sync_res.get("ok", false)):
		_auto_bridge_enabled = true
	return sync_res


func fetch_agents() -> Array[Dictionary]:
	_last_sync_unix = int(Time.get_unix_time_from_system())

	if not _demo_mode:
		var has_local_db: bool = detect_local_openbot()
		if has_local_db and (_auto_bridge_enabled or _resolve_source_path().is_empty()):
			var res: Dictionary = _run_bridge_sync()
			if bool(res.get("ok", false)):
				_auto_bridge_enabled = true

	var source_path: String = _resolve_source_path()
	if source_path.is_empty():
		_last_connected = false
		_last_source = ""
		_last_message = "OpenBot local não conectado. Clique em Conectar OpenBot ou ative o Modo Exemplo."
		return []

	var parsed: Array[Dictionary] = _load_from_json(source_path)
	_last_source = source_path
	_last_connected = true
	if _demo_mode:
		_last_message = "Preview ativo (%d agentes de exemplo)" % parsed.size()
	else:
		_last_message = "Conectado ao OpenBot (%d agentes sincronizados)" % parsed.size()
	return parsed


func send_command(agent_id: String, command_text: String) -> Dictionary:
	var clean_id: String = agent_id.strip_edges()
	var clean_cmd: String = command_text.strip_edges()
	if clean_id.is_empty() or clean_cmd.is_empty():
		return {
			"ok": false,
			"message": "Selecione um agente e informe uma tarefa antes de enviar.",
			"command_id": "",
		}

	_command_seq += 1
	var cmd_id: String = "cmd-%d-%d" % [int(Time.get_unix_time_from_system()), _command_seq]
	if _demo_mode:
		return {
			"ok": true,
			"message": "Comando simulado no Modo Exemplo para %s." % clean_id,
			"command_id": cmd_id,
		}

	var queue_path: String = _resolve_command_queue_path()
	if queue_path.is_empty():
		return {
			"ok": false,
			"message": "Não foi possível localizar o diretório do OpenBot para gravar o comando.",
			"command_id": "",
		}

	var payload: Dictionary = {
		"command_id": cmd_id,
		"timestamp": Time.get_datetime_string_from_system(true),
		"provider": "openbot_local",
		"agent_id": clean_id,
		"command": clean_cmd,
	}
	var line: String = JSON.stringify(payload) + "\n"
	var existing: String = ""
	if FileAccess.file_exists(queue_path):
		var read_f: FileAccess = FileAccess.open(queue_path, FileAccess.READ)
		if read_f != null:
			existing = read_f.get_as_text()
			read_f.close()

	var write_f: FileAccess = FileAccess.open(queue_path, FileAccess.WRITE)
	if write_f == null:
		return {
			"ok": false,
			"message": "Falha ao gravar comando em %s." % queue_path,
			"command_id": "",
		}
	write_f.store_string(existing + line)
	write_f.close()
	return {
		"ok": true,
		"message": "Comando enviado para a fila do OpenBot (%s)." % cmd_id,
		"command_id": cmd_id,
	}


func _run_bridge_sync() -> Dictionary:
	var bridge_path: String = ProjectSettings.globalize_path(BRIDGE_RES_PATH)
	if not FileAccess.file_exists(bridge_path):
		return {
			"ok": false,
			"message": "Bridge local não encontrado em %s." % BRIDGE_RES_PATH,
		}

	var python_bin: String = "python" if OS.get_name() == "Windows" else "python3"
	var output: Array = []
	var exit_code: int = OS.execute(python_bin, [bridge_path, "sync"], output, true)
	var out_text: String = "\n".join(output).strip_edges()
	if exit_code == 0:
		return {
			"ok": true,
			"message": "OpenBot local conectado e sincronizado!",
		}
	return {
		"ok": false,
		"message": out_text if not out_text.is_empty() else "Não foi possível sincronizar o OpenBot local.",
	}


func _find_local_openbot_db() -> String:
	var env_cfg: String = OS.get_environment("OPENBOT_CONFIG_DIR").strip_edges()
	if not env_cfg.is_empty():
		var custom_db: String = env_cfg.path_join("openbot.db")
		if FileAccess.file_exists(custom_db):
			return custom_db

	var os_name: String = OS.get_name()
	var candidates: Array[String] = []
	if os_name == "macOS":
		var home_mac: String = OS.get_environment("HOME").strip_edges()
		if not home_mac.is_empty():
			candidates.append(home_mac.path_join("Library/Application Support/OpenBot/openbot.db"))
	elif os_name == "Windows":
		var appdata: String = OS.get_environment("APPDATA").strip_edges()
		if not appdata.is_empty():
			candidates.append(appdata.path_join("OpenBot/openbot.db"))
	else:
		var xdg: String = OS.get_environment("XDG_CONFIG_HOME").strip_edges()
		if not xdg.is_empty():
			candidates.append(xdg.path_join("OpenBot/openbot.db"))
		var home_lin: String = OS.get_environment("HOME").strip_edges()
		if not home_lin.is_empty():
			candidates.append(home_lin.path_join(".config/OpenBot/openbot.db"))

	for path: String in candidates:
		if FileAccess.file_exists(path):
			return path
	return ""


func _resolve_source_path() -> String:
	if _demo_mode:
		return DEMO_PATH if FileAccess.file_exists(DEMO_PATH) else ""

	var candidates: Array[String] = OfficeData.get_agent_config_candidates()
	for path: String in candidates:
		if not path.is_empty() and FileAccess.file_exists(path):
			return path
	return ""


func _resolve_command_queue_path() -> String:
	if not _last_source.is_empty() and not _last_source.begins_with("res://"):
		return _last_source.get_base_dir().path_join("office-commands.jsonl")
	return "user://office-commands.jsonl"


func _load_from_json(path: String) -> Array[Dictionary]:
	var raw_agents: Array[Dictionary] = OfficeData.load_agents_from_path(path)
	var provider_tag: String = get_provider_id()
	for item: Dictionary in raw_agents:
		var raw_status: String = str(item.get("status", ""))
		var working_flag: bool = bool(item.get("working_now", false))
		item["status"] = AgentProvider.normalize_status(raw_status, working_flag)
		if str(item.get("current_task", "")).strip_edges().is_empty():
			item["current_task"] = str(item.get("task_label", "Aguardando tarefa"))
		if str(item.get("last_update", "")).strip_edges().is_empty():
			item["last_update"] = "agora"
		item["provider"] = provider_tag
	return raw_agents
