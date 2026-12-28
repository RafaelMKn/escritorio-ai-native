#!/usr/bin/env python3
"""Lightweight local bridge between OpenBot and Escritório AI Native.

Zero external dependencies (Python 3 stdlib only).
Commands:
  init   - Creates ~/OpenBot/Shared/office-agents.json from agents.example.json
  status - Prints current connected agents and pending commands
  tail   - Displays commands dispatched from the 3D manager (office-commands.jsonl)
"""

from __future__ import annotations

import argparse
import json
import os
import sys
from pathlib import Path


def default_shared_dir() -> Path:
    env_path = os.environ.get("OPENBOT_AGENTS_PATH", "").strip()
    if env_path:
        return Path(env_path).expanduser().resolve().parent
    return Path.home() / "OpenBot" / "Shared"


def agents_file(shared_dir: Path) -> Path:
    env_path = os.environ.get("OPENBOT_AGENTS_PATH", "").strip()
    if env_path:
        return Path(env_path).expanduser().resolve()
    return shared_dir / "office-agents.json"


def commands_file(shared_dir: Path) -> Path:
    return shared_dir / "office-commands.jsonl"


def cmd_init(args: argparse.Namespace) -> int:
    shared_dir = default_shared_dir()
    shared_dir.mkdir(parents=True, exist_ok=True)
    target = agents_file(shared_dir)
    if target.exists() and not args.force:
        print(f"Arquivo já existe: {target} (use --force para sobrescrever)")
        return 0

    example = Path(__file__).resolve().parents[2] / "agents.example.json"
    if not example.exists():
        print(f"Arquivo de exemplo não encontrado: {example}", file=sys.stderr)
        return 1

    target.write_text(example.read_text(encoding="utf-8"), encoding="utf-8")
    print(f"Roster inicial criado em: {target}")
    return 0


def cmd_status(_args: argparse.Namespace) -> int:
    shared_dir = default_shared_dir()
    a_file = agents_file(shared_dir)
    c_file = commands_file(shared_dir)

    if not a_file.exists():
        print(f"Desconectado: {a_file} não encontrado.")
        return 0

    raw = json.loads(a_file.read_text(encoding="utf-8"))
    agents = raw["agents"] if isinstance(raw, dict) else raw
    print(f"Roster: {a_file} ({len(agents)} agentes)")
    for agent in agents:
        status = agent.get("status") or ("working" if agent.get("working_now") else "idle")
        print(f"  - {agent.get('id', '?')}: {agent.get('name', '?')} [{agent.get('sector', '?')}] ({status})")

    if c_file.exists():
        lines = [ln for ln in c_file.read_text(encoding="utf-8").splitlines() if ln.strip()]
        print(f"Comandos na fila ({c_file}): {len(lines)}")
    else:
        print(f"Comandos na fila ({c_file}): 0")
    return 0


def cmd_tail(args: argparse.Namespace) -> int:
    shared_dir = default_shared_dir()
    c_file = commands_file(shared_dir)
    if not c_file.exists():
        print(f"Nenhum comando registrado em {c_file}.")
        return 0

    lines = [ln for ln in c_file.read_text(encoding="utf-8").splitlines() if ln.strip()]
    for line in lines[-args.limit :]:
        try:
            item = json.loads(line)
            print(
                f"[{item.get('timestamp', '-')}] {item.get('command_id', '-')} -> "
                f"{item.get('agent_id', '?')}: {item.get('command', '')}"
            )
        except json.JSONDecodeError:
            print(line)
    return 0


def main() -> int:
    parser = argparse.ArgumentParser(description="Bridge local do Escritório AI Native para OpenBot")
    sub = parser.add_subparsers(dest="subcommand", required=True)

    p_init = sub.add_parser("init", help="Cria office-agents.json inicial a partir do exemplo")
    p_init.add_argument("--force", action="store_true", help="Sobrescreve arquivo existente")
    p_init.set_defaults(func=cmd_init)

    p_status = sub.add_parser("status", help="Exibe agentes conectados e fila de comandos")
    p_status.set_defaults(func=cmd_status)

    p_tail = sub.add_parser("tail", help="Lista últimos comandos enviados pela interface 3D")
    p_tail.add_argument("--limit", type=int, default=20, help="Máximo de comandos exibidos")
    p_tail.set_defaults(func=cmd_tail)

    args = parser.parse_args()
    return args.func(args)


if __name__ == "__main__":
    raise SystemExit(main())
