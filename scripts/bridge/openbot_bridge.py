#!/usr/bin/env python3
"""Instant local bridge between OpenBot and Escritório AI Native.

Zero external dependencies (Python 3 stdlib only).
Commands:
  sync   - Auto-discovers the local OpenBot database (read-only) and writes office-agents.json
  init   - Creates ~/OpenBot/Shared/office-agents.json from agents.example.json
  status - Prints current connected agents and pending commands
  tail   - Displays commands dispatched from the 3D manager (office-commands.jsonl)
"""

from __future__ import annotations

import argparse
import colorsys
import hashlib
import json
import os
import platform
import sqlite3
import sys
import time
from datetime import datetime, timezone
from pathlib import Path
from typing import Any

VALID_SECTORS = ("lideranca", "engenharia", "conteudo", "crescimento", "operacoes", "lab")
SECTOR_CAPACITY = {
    "lideranca": 6,
    "engenharia": 5,
    "conteudo": 4,
    "crescimento": 2,
    "operacoes": 2,
    "lab": 6,
}

SECTOR_KEYWORDS = {
    "lideranca": ("diretoria", "lider", "lead", "exec", "gestao", "gestão", "board", "chief", "core", "admin"),
    "engenharia": ("ti", "dev", "eng", "tech", "code", "game", "infra", "qa", "seg", "auto", "ia", "ai"),
    "conteudo": ("mkt", "market", "conteud", "conteúd", "design", "art", "video", "vídeo", "copy", "brand", "social"),
    "crescimento": ("comerc", "venda", "sales", "growth", "sdr", "prospec", "crm", "cliente"),
    "operacoes": ("prod", "ops", "operac", "operaç", "finan", "adm", "reun", "agenda", "suporte"),
    "lab": ("lab", "pesquis", "research", "estudo", "pessoal", "personal", "exp", "sandbox"),
}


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


def detect_openbot_config_dir() -> Path | None:
    env_dir = os.environ.get("OPENBOT_CONFIG_DIR", "").strip()
    if env_dir:
        candidate = Path(env_dir).expanduser().resolve()
        if (candidate / "openbot.db").exists():
            return candidate

    system = platform.system().lower()
    candidates: list[Path] = []
    if system == "darwin":
        candidates.append(Path.home() / "Library" / "Application Support" / "OpenBot")
    elif system == "windows":
        appdata = os.environ.get("APPDATA", "").strip()
        if appdata:
            candidates.append(Path(appdata) / "OpenBot")
    else:
        xdg = os.environ.get("XDG_CONFIG_HOME", "").strip()
        if xdg:
            candidates.append(Path(xdg) / "OpenBot")
        candidates.append(Path.home() / ".config" / "OpenBot")

    for candidate in candidates:
        if (candidate / "openbot.db").exists():
            return candidate
    return None


def _hue_to_shirt_hex(hue_raw: Any, fallback_seed: str) -> str:
    hue_deg: float | None = None
    if isinstance(hue_raw, (int, float)):
        hue_deg = float(hue_raw) % 360.0
    if hue_deg is None:
        digest = hashlib.sha256(fallback_seed.encode("utf-8")).digest()
        hue_deg = (int.from_bytes(digest[:2], "big") % 360)
    r, g, b = colorsys.hls_to_rgb(hue_deg / 360.0, 0.44, 0.52)
    return f"#{int(r * 255):02x}{int(g * 255):02x}{int(b * 255):02x}"


def _map_section_to_sector(section_name: str, agent_title: str, agent_id: str) -> str:
    haystack = f"{section_name} {agent_title}".lower()
    for sector, keywords in SECTOR_KEYWORDS.items():
        if any(kw in haystack for kw in keywords):
            return sector
    digest = hashlib.sha256(agent_id.encode("utf-8")).digest()
    return VALID_SECTORS[digest[0] % len(VALID_SECTORS)]


def _format_last_update(raw_ts: Any) -> str:
    if not raw_ts:
        return "agora"
    text = str(raw_ts).strip()
    if len(text) >= 16 and "T" in text:
        return text[11:16]
    return text[:16]


def read_local_openbot_agents(config_dir: Path, max_agents: int = 25) -> list[dict[str, Any]]:
    db_path = config_dir / "openbot.db"
    if not db_path.exists():
        raise FileNotFoundError(f"Banco local do OpenBot não encontrado em {db_path}")

    # Load sidebar section names if available
    section_names: dict[str, str] = {}
    agent_sections: dict[str, str] = {}
    sidebar_file = config_dir / "openbot-sidebar-layout-v1.json"
    if sidebar_file.exists():
        try:
            sb = json.loads(sidebar_file.read_text(encoding="utf-8"))
            for sec in sb.get("sections", []):
                if isinstance(sec, dict) and sec.get("id"):
                    section_names[str(sec["id"])] = str(sec.get("name", ""))
            assignments = sb.get("agentAssignments", {})
            if isinstance(assignments, dict):
                for aid, sid in assignments.items():
                    agent_sections[str(aid)] = section_names.get(str(sid), "")
        except (OSError, json.JSONDecodeError):
            pass

    con = sqlite3.connect(f"file:{db_path}?mode=ro", uri=True, timeout=2.0)
    try:
        active_agents: dict[str, tuple[str, str]] = {}
        try:
            for aid, title, updated_at in con.execute(
                "SELECT agent_id, COALESCE(title, ''), COALESCE(updated_at, '') "
                "FROM projection_threads WHERE active_turn_id IS NOT NULL AND active_turn_id != ''"
            ):
                active_agents[str(aid)] = (str(title).strip(), str(updated_at))
        except sqlite3.OperationalError:
            pass

        waiting_agents: dict[str, str] = {}
        try:
            for aid, note in con.execute(
                "SELECT agent_id, COALESCE(note, '') FROM agent_waits WHERE woken_at IS NULL"
            ):
                waiting_agents[str(aid)] = str(note).strip()
        except sqlite3.OperationalError:
            pass

        latest_threads: dict[str, tuple[str, str, str]] = {}
        try:
            for aid, title, err, updated_at in con.execute(
                "SELECT agent_id, COALESCE(title, ''), COALESCE(error, ''), COALESCE(updated_at, '') "
                "FROM projection_agent_threads ORDER BY updated_at DESC"
            ):
                key = str(aid)
                if key not in latest_threads:
                    latest_threads[key] = (str(title).strip(), str(err).strip(), str(updated_at))
        except sqlite3.OperationalError:
            pass

        rows = con.execute(
            "SELECT agent_id, COALESCE(updated_at, ''), COALESCE(sort_order, 0), agent_json "
            "FROM projection_agents ORDER BY sort_order ASC, updated_at DESC"
        ).fetchall()
    finally:
        con.close()

    parsed: list[dict[str, Any]] = []
    for aid_raw, updated_at, _sort_order, raw_json in rows:
        try:
            obj = json.loads(raw_json) if raw_json else {}
        except json.JSONDecodeError:
            obj = {}
        aid = str(obj.get("id") or aid_raw).strip()
        name = str(obj.get("name") or aid).strip()
        role = str(obj.get("title") or obj.get("model") or "Agente OpenBot").strip()
        if not aid or not name:
            continue

        sec_name = agent_sections.get(aid, "")
        sector = _map_section_to_sector(sec_name, role, aid)

        status = "idle"
        current_task = "Aguardando tarefa"
        last_update = _format_last_update(obj.get("updatedAt") or updated_at)

        if aid in active_agents:
            status = "working"
            t_title, t_upd = active_agents[aid]
            current_task = t_title or "Executando tarefa ativa"
            if t_upd:
                last_update = _format_last_update(t_upd)
        elif aid in waiting_agents:
            status = "waiting"
            current_task = waiting_agents[aid] or "Aguardando resposta"
        elif aid in latest_threads:
            t_title, t_err, t_upd = latest_threads[aid]
            if t_err:
                status = "error"
                current_task = t_err[:80]
            elif t_title:
                current_task = t_title[:80]
            if t_upd:
                last_update = _format_last_update(t_upd)

        if len(current_task) > 72:
            current_task = current_task[:69] + "..."

        lines: list[str] = []
        if sec_name:
            lines.append(f"Seção: {sec_name}")
        if obj.get("model"):
            lines.append(f"Modelo: {obj['model']}")

        parsed.append(
            {
                "id": aid,
                "name": name,
                "role": role[:48],
                "sector": sector,
                "status": status,
                "current_task": current_task,
                "last_update": last_update,
                "working_now": status == "working",
                "is_exec": sector == "lideranca",
                "shirt": _hue_to_shirt_hex(obj.get("avatarHue"), aid),
                "lines": lines or ["Conectado ao OpenBot local"],
                "_priority": 0 if status == "working" else (1 if status == "waiting" else (2 if status == "error" else 3)),
            }
        )

    # Prioritize active/waiting/error agents when machine has more than 25 agents
    parsed.sort(key=lambda item: (item["_priority"], item["name"].lower()))

    # Respect per-sector desk capacities cleanly
    used_counts: dict[str, int] = {s: 0 for s in VALID_SECTORS}
    selected: list[dict[str, Any]] = []
    for item in parsed:
        if len(selected) >= max_agents:
            break
        pref = item["sector"]
        chosen = pref
        if used_counts[pref] >= SECTOR_CAPACITY[pref]:
            chosen = ""
            for s in VALID_SECTORS:
                if used_counts[s] < SECTOR_CAPACITY[s]:
                    chosen = s
                    break
            if not chosen:
                break
        used_counts[chosen] += 1
        item["sector"] = chosen
        item.pop("_priority", None)
        selected.append(item)

    return selected


def write_agents_atomic(target: Path, agents: list[dict[str, Any]], source_label: str) -> None:
    target.parent.mkdir(parents=True, exist_ok=True)
    payload = {
        "schema_version": 1,
        "provider": "openbot_local",
        "source": source_label,
        "synced_at": datetime.now(timezone.utc).isoformat(),
        "agents": agents,
    }
    tmp = target.with_suffix(".json.tmp")
    tmp.write_text(json.dumps(payload, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")
    os.replace(tmp, target)


def cmd_sync(args: argparse.Namespace) -> int:
    config_dir = detect_openbot_config_dir()
    if config_dir is None:
        print("OpenBot local não encontrado nesta máquina (openbot.db ausente).", file=sys.stderr)
        return 1

    shared_dir = default_shared_dir()
    target = agents_file(shared_dir)

    def _run_once() -> int:
        agents = read_local_openbot_agents(config_dir, max_agents=args.limit)
        write_agents_atomic(target, agents, "openbot.db")
        active = sum(1 for a in agents if a.get("status") == "working")
        print(f"SYNC_OK agents={len(agents)} active={active} target={target}")
        return 0

    if not args.watch:
        return _run_once()

    print(f"Sincronizando OpenBot em tempo real a cada {args.interval}s (Ctrl+C para parar)...")
    try:
        while True:
            _run_once()
            time.sleep(max(1.0, args.interval))
    except KeyboardInterrupt:
        return 0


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
    cfg = detect_openbot_config_dir()

    print(f"OpenBot local detectado: {'sim' if cfg else 'não'}")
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

    p_sync = sub.add_parser("sync", help="Conecta e sincroniza agentes diretamente do OpenBot local (somente leitura)")
    p_sync.add_argument("--limit", type=int, default=25, help="Máximo de agentes sincronizados (padrão: 25)")
    p_sync.add_argument("--watch", action="store_true", help="Mantém sincronização contínua em loop")
    p_sync.add_argument("--interval", type=float, default=3.0, help="Intervalo em segundos no modo --watch")
    p_sync.set_defaults(func=cmd_sync)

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
