# Integração com o OpenBot

O **Escritório AI Native** inicia **zerado** por padrão e se acopla automaticamente ao seu ambiente local do **OpenBot** por meio do `OpenBotLocalProvider`.

## Ordem de descoberta

Ao sincronizar, o `OpenBotLocalProvider` procura o arquivo JSON de agentes nesta ordem:

1. Variável de ambiente `OPENBOT_AGENTS_PATH`
2. Arquivo local do Godot em `user://agents.json`
3. Arquivo compartilhado padrão do OpenBot: `~/OpenBot/Shared/office-agents.json` (ou `%USERPROFILE%\OpenBot\Shared\office-agents.json` no Windows)

Se nenhum arquivo existir, a interface exibe um aviso não-bloqueante com opção de ativar o **Modo Exemplo** (`agents.example.json`).

## Ponte local (`scripts/bridge/openbot_bridge.py`)

O repositório inclui um utilitário em Python 3 puro (zero dependências externas) para inicializar o arquivo de roster, consultar status e acompanhar comandos enviados pela interface 3D:

```bash
# 1. Criar ~/OpenBot/Shared/office-agents.json a partir do modelo
python3 scripts/bridge/openbot_bridge.py init

# 2. Ver agentes sincronizados e quantidade de comandos na fila
python3 scripts/bridge/openbot_bridge.py status

# 3. Acompanhar comandos despachados pelo inspetor 3D
python3 scripts/bridge/openbot_bridge.py tail
```

## Fila de comandos (`office-commands.jsonl`)

Quando você envia uma tarefa pelo inspetor de um agente na interface 3D, o `OpenBotLocalProvider` grava uma linha JSON em `office-commands.jsonl` no mesmo diretório do arquivo de roster:

```json
{"command_id":"cmd-1735400000-1","timestamp":"2026-12-28T15:00:00","provider":"openbot_local","agent_id":"engenheiro","command":"Revisar PR aberto"}
```

## Formato do JSON de agentes

Aceita um array de objetos ou um objeto com a chave `"agents"` (veja [agents.example.json](../agents.example.json)):

```json
{
  "agents": [
    {
      "id": "orquestrador",
      "name": "Orquestrador",
      "role": "Coordenação Geral",
      "sector": "lideranca",
      "status": "working",
      "current_task": "Planejamento da sprint",
      "last_update": "agora"
    }
  ]
}
```

### Campos aceitos

- `id` (string, obrigatório): identificador único do agente.
- `name` (string, obrigatório): nome exibido no roster, badge e inspetor.
- `role` (string, opcional): função/título.
- `sector` (string, opcional): `lideranca`, `engenharia`, `conteudo`, `crescimento`, `operacoes` ou `lab`.
- `status` (string, opcional): `working`, `idle`, `waiting`, `error` ou `offline`.
- `current_task` (string, opcional): tarefa ou atividade atual exibida no badge e inspetor.
- `last_update` (string, opcional): timestamp ou indicação da última atualização.
- `shirt`, `hair`, `skin` (hex string, opcionais): cores do avatar 3D.
- `is_exec` (bool, opcional): estilo diferenciado da estação de trabalho.
- `lines` (array de strings, opcional): histórico recente de mensagens/logs curtos.
