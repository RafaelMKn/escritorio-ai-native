# Arquitetura de Providers (OpenBot -> LangChain / Agent SDK)

O **Escritório AI Native** é um **gerenciador espacial 3D de agentes** desacoplado do runtime de execução. A cena 3D e a interface (`main.gd`, `scripts/hud_ui.gd`, `scripts/agent_actor.gd`) conversam exclusivamente com o contrato `AgentProvider`.

```mermaid
flowchart LR
    UI[HUD & Escritório 3D] --> P[AgentProvider]
    P --> OB[OpenBotLocalProvider]
    P --> LC[LangChainProvider / SDK]
    OB --> F[(office-agents.json / office-commands.jsonl)]
    LC --> API[(HTTP / LangGraph / Agent SDK)]
```

## Contrato `AgentProvider`

Localizado em `scripts/providers/agent_provider.gd`:

- `get_provider_id() -> String`
- `get_provider_name() -> String`
- `get_connection_status() -> Dictionary` (`connected`, `provider_id`, `provider_name`, `source`, `message`, `last_sync_unix`)
- `fetch_agents() -> Array[Dictionary]`
- `send_command(agent_id: String, command_text: String) -> Dictionary` (`ok`, `message`, `command_id`)

## Estados padronizados dos agentes

Todos os provedores normalizam o estado do agente para exatamente um destes 5 valores:

| Estado | Significado operacional | Visual no escritório 3D |
|---|---|---|
| `working` | Executando tarefa ativa | Sentado à mesa, monitor ativo, animação de digitação |
| `idle` | Disponível / aguardando demanda | Relaxado, monitor em standby |
| `waiting` | Aguardando resposta do usuário ou colega | Indicador âmbar pulsante |
| `error` | Falha na última execução | Indicador vermelho pulsante + destaque de alerta |
| `offline` | Desconectado / inativo | Visual esmaecido, monitor desligado |

## Provedores

1. **`OpenBotLocalProvider`** (`scripts/providers/openbot_local_provider.gd`): ativo por padrão. Lê agentes de `OPENBOT_AGENTS_PATH`, `user://agents.json` ou `~/OpenBot/Shared/office-agents.json`, e grava comandos despachados em `office-commands.jsonl`.
2. **`LangChainProvider`** (`scripts/providers/langchain_provider.gd`): stub pronto para a migração para LangChain / LangGraph / Agent SDK via `AGENT_PROVIDER=langchain` e `AGENT_API_URL` (issue #5).
