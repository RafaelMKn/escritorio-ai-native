class_name LangChainProvider
extends AgentProvider

## Stub contract for upcoming LangChain / LangGraph / Agent SDK HTTP connector.
## Tracked in issue #5: configured via AGENT_PROVIDER=langchain and AGENT_API_URL.

var _api_url: String = ""


func _init() -> void:
	_api_url = OS.get_environment("AGENT_API_URL").strip_edges()


func get_provider_id() -> String:
	return "langchain"


func get_provider_name() -> String:
	return "LangChain / SDK"


func get_connection_status() -> Dictionary:
	return {
		"connected": false,
		"provider_id": get_provider_id(),
		"provider_name": get_provider_name(),
		"source": _api_url,
		"message": "Conector HTTP LangChain/SDK planejado (issue #5). Use OpenBot Local por enquanto.",
		"last_sync_unix": int(Time.get_unix_time_from_system()),
	}


func fetch_agents() -> Array[Dictionary]:
	return []


func send_command(_agent_id: String, _command_text: String) -> Dictionary:
	return {
		"ok": false,
		"message": "Conector LangChain/SDK ainda não implementado (acompanhe a issue #5).",
		"command_id": "",
	}
