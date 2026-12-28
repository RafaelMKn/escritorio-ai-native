class_name AgentProvider
extends RefCounted

## Base contract for pluggable agent runtime providers (OpenBot, LangChain, Agent SDK).
## Standardized statuses: "working", "idle", "waiting", "error", "offline".

const VALID_STATUSES: Array[String] = ["working", "idle", "waiting", "error", "offline"]

var _demo_mode: bool = false


func get_provider_id() -> String:
	return "base"


func get_provider_name() -> String:
	return "Provider Base"


func get_connection_status() -> Dictionary:
	return {
		"connected": false,
		"provider_id": get_provider_id(),
		"provider_name": get_provider_name(),
		"source": "",
		"message": "Não conectado",
		"last_sync_unix": 0,
	}


func fetch_agents() -> Array[Dictionary]:
	return []


func send_command(_agent_id: String, _command_text: String) -> Dictionary:
	return {
		"ok": false,
		"message": "Provider atual não suporta envio de comandos.",
		"command_id": "",
	}


func connect_local_runtime() -> Dictionary:
	return {
		"ok": false,
		"message": "Provider atual não suporta conexão automática local.",
	}


func set_demo_mode(enabled: bool) -> void:
	_demo_mode = enabled


func is_demo_mode() -> bool:
	return _demo_mode


static func normalize_status(raw_status: String, working_fallback: bool = false) -> String:
	var s: String = raw_status.strip_edges().to_lower()
	if VALID_STATUSES.has(s):
		return s
	match s:
		"running", "busy", "active", "thinking", "executing":
			return "working"
		"ready", "available", "paused", "sleeping":
			return "idle"
		"blocked", "pending", "needs_input", "approval":
			return "waiting"
		"failed", "crashed", "errored":
			return "error"
		"stopped", "disconnected", "killed", "away":
			return "offline"
		_:
			return "working" if working_fallback else "idle"
