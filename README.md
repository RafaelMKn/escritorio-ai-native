# Escritório AI Native

Um **gerenciador espacial 3D** open source em **Godot 4** para visualizar, acompanhar e comandar sua equipe de agentes de IA em tempo real — conectado nativamente ao **OpenBot** local e arquitetado com camada de provedores plugável para **LangChain / Agent SDK**.

O aplicativo nasce **zerado** (sem agentes pessoais embutidos): você baixa, conecta ao seu OpenBot no PC e o escritório renderiza automaticamente seus agentes, setores, estados reais de execução e fila de comandos.

## Recursos principais

- **Painel de controle 3D em tempo real**: acompanha os estados reais dos agentes (`working`, `idle`, `waiting`, `error`, `offline`) direto no escritório isométrico, com sincronização periódica e botão manual.
- **Inspetor e despacho de tarefas**: selecione qualquer agente (no cenário 3D ou na lista lateral) para inspecionar função, setor, atividade atual, logs recentes, focar a câmera e enviar comandos/tarefas.
- **Arquitetura de Providers plugável**: `AgentProvider` desacopla a interface 3D do runtime — vem com `OpenBotLocalProvider` ativo e `LangChainProvider` preparado para a migração para LangChain / Agent SDK.
- **Modo Exemplo embutido**: alterne para o **Modo Exemplo** (`agents.example.json`) direto na barra superior para explorar a interface sem precisar configurar nada antes.

## Como rodar

1. Instale o **Godot 4** (`GL Compatibility`).
2. Clone o repositório e abra `project.godot` no Godot 4.
3. Para conectar ao seu OpenBot local, gere ou sincronize `~/OpenBot/Shared/office-agents.json` usando o utilitário incluso:

```bash
python3 scripts/bridge/openbot_bridge.py init
python3 scripts/bridge/openbot_bridge.py status
```

Você também pode apontar qualquer arquivo JSON via variável de ambiente:

```bash
export OPENBOT_AGENTS_PATH="$PWD/agents.example.json"
```

Guias completos:
- Integração com OpenBot: [docs/openbot-integration.md](docs/openbot-integration.md)
- Arquitetura de Providers (OpenBot -> LangChain/SDK): [docs/provider-architecture.md](docs/provider-architecture.md)
- Arquitetura do projeto: [docs/architecture.md](docs/architecture.md)

## Controles

| Ação | Controle |
|---|---|
| Mover câmera | `WASD`, setas ou arrastar com o mouse |
| Zoom | Scroll do mouse ou botões `+` / `-` |
| Selecionar agente | Clique no agente 3D ou na lista lateral |
| Focar / limpar seleção | Botão **Focar** no inspetor / `Esc` |

## Estrutura do projeto

```text
.
├── project.godot               # Configuração principal do Godot 4
├── main.tscn                   # Cena raiz
├── main.gd                     # Orquestrador do gerenciador, câmera e sincronização
├── agents.example.json         # Roster de exemplo genérico (Modo Exemplo)
├── scripts/
│   ├── providers/              # AgentProvider, OpenBotLocalProvider e LangChainProvider
│   ├── bridge/                 # Bridge local Python (zero dependências) para OpenBot
│   ├── office_data.gd          # Setores, slots de mesas, carregamento JSON e pathfinding
│   ├── agent_actor.gd          # Avatar 3D procedural orientado a estado real de runtime
│   ├── office_world.gd         # Cenário 3D procedural e indicadores visuais nas mesas
│   ├── hud_ui.gd               # Barra de controle, roster lateral, inspetor e comandos
│   ├── sound_fx.gd             # Feedback sonoro sutil sintetizado em WAV
│   └── ci/                     # Scripts auxiliares de CI e segurança
├── docs/                       # Arquitetura, providers e guia OpenBot
└── .github/                    # Workflows de CI, segurança (Gitleaks), DCO e templates
```

## Qualidade e CI

Todo PR passa automaticamente por:
- **CI (`ci.yml`)**: estrutura Godot, schema de `agents.example.json`, bloqueio de caminhos locais, sintaxe GDScript (`gdparse`), smoke test do bridge Python e `shellcheck`.
- **Segurança (`seguranca.yml`)**: Gitleaks fixado por SHA-256 em modo rigoroso.
- **Governança (`pr-governanca.yml`)**: verificação de assinatura DCO (`Signed-off-by`).

## Como contribuir

Veja [CONTRIBUTING.md](CONTRIBUTING.md) e as [issues abertas](https://github.com/RafaelMKn/escritorio-ai-native/issues).

## Licença

Distribuído sob a licença **MIT**. Veja [LICENSE](LICENSE).
