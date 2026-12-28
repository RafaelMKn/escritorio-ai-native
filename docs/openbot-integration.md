# Integração com o OpenBot

O **Escritório AI Native** inicia **zerado** por padrão (sem agentes embutidos no código-fonte) e busca automaticamente a lista de agentes do seu ambiente OpenBot.

## Ordem de descoberta

Ao iniciar, `OfficeData.load_agents()` procura o arquivo JSON nesta ordem:

1. Variável de ambiente `OPENBOT_AGENTS_PATH`
2. Arquivo local do Godot em `user://agents.json`
3. Arquivo compartilhado padrão do OpenBot: `~/OpenBot/Shared/office-agents.json` (ou `%USERPROFILE%\OpenBot\Shared\office-agents.json` no Windows)

Se nenhum arquivo for encontrado, o escritório abre vazio e pronto para receber agentes.

## Formato do JSON

Aceita um array de objetos ou um objeto com a chave `"agents"`. Veja [agents.example.json](../agents.example.json) para um exemplo completo.

```json
{
  "agents": [
    {
      "id": "orquestrador",
      "name": "Orquestrador",
      "role": "Coordenação Geral",
      "sector": "lideranca",
      "task_label": "PLANEJAMENTO",
      "working_now": true,
      "friends": ["engenheiro", "operacoes"],
      "lines": ["Prioridades alinhadas!", "Vamos entregar!"]
    }
  ]
}
```

### Campos aceitos

- `id` (string, obrigatório): identificador único do agente.
- `name` (string, obrigatório): nome exibido no badge e no inspetor.
- `role` (string, opcional): função/título do agente.
- `sector` (string, opcional): um entre `lideranca`, `engenharia`, `conteudo`, `crescimento`, `operacoes`, `lab`.
- `task_label` (string, opcional): etiqueta curta da atividade atual.
- `working_now` (bool, opcional): se começa trabalhando na mesa.
- `shirt`, `hair`, `skin` (hex string, opcionais): cores do avatar 3D.
- `friends` (array de IDs, opcional): colegas preferidos para visitas.
- `lines` (array de strings, opcional): falas curtas exibidas nos balões.

As posições de mesa (`desk_pos`) são alocadas automaticamente nos slots disponíveis do setor.
