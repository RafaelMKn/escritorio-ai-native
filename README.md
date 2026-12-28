# Escritório AI Native

Um escritório 3D isométrico open source em **Godot 4** feito para visualizar e acompanhar seus agentes de IA do **OpenBot** em tempo real.

O projeto nasce **zerado** (sem agentes pessoais embutidos): você baixa o app, conecta o JSON de agentes do seu OpenBot e o escritório monta automaticamente mesas, setores, rotinas, pausas para café e interações da sua equipe.

## Recursos principais

- **Cenário 3D procedural completo**: 7 ambientes (Liderança, Engenharia, Copa & Lounge, Conteúdo, Crescimento, Operações e Pesquisa & Lab), iluminação ACES e câmera isométrica ortográfica com pan, zoom e toque.
- **Acoplamento nativo ao OpenBot**: carrega agentes dinamicamente via variável de ambiente `OPENBOT_AGENTS_PATH`, `user://agents.json` ou descoberta automática em `~/OpenBot/Shared/office-agents.json`.
- **Simulação e controles**: velocidade `0x` a `3x`, sino do café (`Espaço`), seleção de agente com ações rápidas (`C` café, `V` visitar colega, `T` trabalhar) e síntese procedural de efeitos sonoros (`SoundFX`).
- **Zero dependências externas**: 100% GDScript puro, pronto para rodar em Godot 4 (GL Compatibility).

## Como rodar

1. Instale o **Godot 4** (perfil `GL Compatibility`).
2. Clone o repositório e abra `project.godot` no editor Godot (ou rode via CLI).
3. Para testar com agentes de exemplo, copie `agents.example.json` para o diretório de dados do usuário (`user://agents.json`) ou aponte a variável de ambiente:

```bash
export OPENBOT_AGENTS_PATH="$PWD/agents.example.json"
```

Para acoplar ao seu OpenBot local, veja o guia completo em [docs/openbot-integration.md](docs/openbot-integration.md).

## Controles

| Ação | Tecla / Controle |
|---|---|
| Mover câmera | `WASD`, setas ou arrastar com o mouse |
| Zoom | Scroll do mouse ou `+` / `-` |
| Sino do café | `Espaço` |
| Pausar / alternar velocidade | `P`, `F`, `Tab`, `1`, `2`, `3` |
| Comandos no agente selecionado | `C` (café), `V` (visitar), `T` (trabalhar), `Esc` (limpar seleção) |

## Estrutura do projeto

```text
.
├── project.godot               # Configuração principal do Godot 4
├── main.tscn                   # Cena raiz
├── main.gd                     # Loop principal, câmera, entrada e estado do jogo
├── agents.example.json         # Exemplo genérico de roster para testes
├── scripts/
│   ├── office_data.gd          # Setores, slots de mesas, carregamento JSON e pathfinding
│   ├── agent_actor.gd          # Rig 3D procedural e máquina de estados dos agentes
│   ├── office_world.gd         # Cenário 3D procedural e efeitos visuais
│   ├── hud_ui.gd               # HUD, inspetor de agente e badges flutuantes
│   ├── sound_fx.gd             # Efeitos sonoros sintetizados em WAV
│   └── ci/                     # Scripts auxiliares de CI e segurança
├── art/                        # Ativos visuais adicionais
├── docs/                       # Arquitetura e guia de integração com OpenBot
└── .github/                    # Workflows de CI, segurança (Gitleaks), templates e governança
```

Mais detalhes técnicos em [docs/architecture.md](docs/architecture.md).

## Qualidade e CI

Todo PR passa automaticamente por:

- **CI (`ci.yml`)**: validação de estrutura Godot, JSON, shellcheck, actionlint e lint de GDScript (`gdlint`).
- **Segurança (`seguranca.yml`)**: varredura de segredos com Gitleaks fixado por SHA-256 em modo rigoroso.
- **Governança (`pr-governanca.yml`)**: verificação de assinatura DCO (`Signed-off-by`) correspondente ao autor do commit.

## Como contribuir

Contribuições são bem-vindas! Leia [CONTRIBUTING.md](CONTRIBUTING.md) antes de abrir seu primeiro PR.

## Licença

Distribuído sob a licença **MIT**. Veja [LICENSE](LICENSE).
