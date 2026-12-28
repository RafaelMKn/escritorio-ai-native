# Arquitetura — Escritório AI Native

O **Escritório AI Native** é construído em **Godot 4** (`GL Compatibility`) com geração procedural de cenário, personagens, interface e áudio.

## Visão geral dos módulos

```mermaid
flowchart TD
    M[main.tscn / main.gd] --> D[scripts/office_data.gd]
    M --> W[scripts/office_world.gd]
    M --> A[scripts/agent_actor.gd]
    M --> H[scripts/hud_ui.gd]
    M --> S[scripts/sound_fx.gd]
    D --> JSON[(agents.json / OpenBot)]
```

| Módulo | Responsabilidade |
|---|---|
| `main.gd` | Orquestração da simulação (`start`, `playing`, `won`, `lost`), iluminação, câmera isométrica ortográfica, input (mouse/teclado/toque) e roteamento de eventos. |
| `scripts/office_data.gd` | Planta do escritório (24x18 m), 7 setores genéricos, 25 slots de mesa, 8 pontos de café, carregamento dinâmico de agentes via JSON e pathfinding por corredores/portas. |
| `scripts/agent_actor.gd` | Rig 3D procedural de cada agente, máquina de estados (`working`, `to_coffee`, `coffee`, `to_visit`, `chatting`, `to_desk`, `burnout`), energia/social/foco e balões de fala. |
| `scripts/office_world.gd` | Construção procedural do escritório 3D (piso, paredes, vidro, mesas com monitores ativos/standby, Copa & Lounge, partículas de vapor e efeito do sino). |
| `scripts/hud_ui.gd` | Interface 2D (`CanvasLayer`): barra superior, resumo da equipe, inspetor de agente selecionado, pool de badges flutuantes e telas de início/fim. |
| `scripts/sound_fx.gd` | Síntese procedural em tempo real de 8 efeitos sonoros (`AudioStreamWAV`, 22.050 Hz, pool de 6 players). |

## Setores padrão

1. `lideranca` — Liderança (`LID`)
2. `engenharia` — Engenharia (`ENG`)
3. `cafe` — Copa & Lounge (`CAFÉ`)
4. `conteudo` — Conteúdo (`CONT`)
5. `crescimento` — Crescimento (`CRES`)
6. `operacoes` — Operações (`OPS`)
7. `lab` — Pesquisa & Lab (`LAB`)
