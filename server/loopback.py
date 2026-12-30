"""Local multiplayer prototype server and static bundle host.

Run from the project root with: python server/loopback.py --directory dist/portrait-web
The server is intentionally loopback-only and keeps sessions in memory.
"""
from __future__ import annotations

import argparse
import json
import os
import secrets
import threading
import time
from http.server import SimpleHTTPRequestHandler, ThreadingHTTPServer
from urllib.parse import parse_qs, urlparse

MAX_PLAYERS = 4
READY_SECONDS = 30
RANDOM_SECONDS = 300
DUNGEONS = ["catacombs", "drowned_chapel"]
EXIT_GATES = {
    "catacombs": {"id": "boss", "label": "Grave Watcher", "condition": "boss_defeated", "reward": 25},
    "drowned_chapel": {"id": "task", "label": "Bellward Task", "condition": "task_complete", "reward": 10},
}
TILES = [
    {"id": "threshold", "name": "Threshold", "kind": "corridor", "event": "Cold air spills from the passage."},
    {"id": "junction", "name": "Forking Hall", "kind": "junction", "event": "Two passages descend into darkness."},
    {"id": "cache", "name": "Burial Niche", "kind": "loot", "event": "A sealed coffer rests beneath the stones."},
    {"id": "ambush", "name": "Flooded Crypt", "kind": "fight", "event": "A grave watcher rises from the black water."},
    {"id": "exit", "name": "Old Gate", "kind": "exit", "event": "The way out stands open."},
]

LOCK = threading.RLock()
PARTIES: dict[str, dict] = {}
RANDOM_QUEUE: list[str] = []


def _now() -> float:
    return time.time()


def _code() -> str:
    return str(secrets.randbelow(90000) + 10000)


def _new_party(body: dict, mode: str) -> dict:
    player_id = _required(body, "player_id", 64)
    max_health = max(1, min(60, int(body.get("max_health", 20))))
    player = {"id": player_id, "name": _clean(body.get("name", "Delver"), 32),
              "character_id": _clean(body.get("character_id", "local"), 64),
              "class_id": _clean(body.get("class_id", "knight"), 24).lower(),
              "ready": False, "alive": True, "loot": 0, "max_health": max_health,
              "health": max(1, min(max_health, int(body.get("health", max_health)))),
              "death_cause": None, "death_room": None}
    code = _code()
    while code in PARTIES:
        code = _code()
    party = {"id": code, "code": code, "mode": mode, "leader_id": player_id,
             "players": [player], "phase": "matchmaking" if mode == "random" else "forming",
             "created_at": _now(), "ready_deadline": None, "votes": {},
             "dungeon_options": DUNGEONS[:2], "dungeon_id": None, "tile_index": 0,
             "tile_event": False, "decision": None, "combat": None, "log": [],
             "turn_index": 0, "outcome": None}
    PARTIES[code] = party
    return party


def _required(body: dict, key: str, limit: int) -> str:
    value = _clean(body.get(key, ""), limit)
    if not value:
        raise ValueError(f"{key} is required")
    return value


def _party(code: str) -> dict:
    party = PARTIES.get(code.upper())
    if party is None:
        raise LookupError("party_not_found")
    return party


def _clean(value, limit: int) -> str:
    return " ".join(str(value or "").split())[:limit]


def _player(party: dict, player_id: str) -> dict:
    for player in party["players"]:
        if player["id"] == player_id:
            return player
    raise ValueError("player is not in this party")


def _active_player(party: dict) -> dict:
    alive = [p for p in party["players"] if p["alive"]]
    if not alive:
        return None
    party["turn_index"] %= len(alive)
    return alive[party["turn_index"]]


def _finish(party: dict, outcome: str) -> None:
    if party["outcome"] is not None:
        return
    current_tile = TILES[party["tile_index"]]
    player_results = []
    for participant in party["players"]:
        result = "dead" if not participant["alive"] else outcome
        player_results.append({
            "operation_id": party["id"] + ":" + participant["id"],
            "party_id": party["id"],
            "player_id": participant["id"],
            "character_id": participant["character_id"],
            "outcome": result,
            "dungeon_id": party["dungeon_id"],
            "depth": party["tile_index"] + 1,
            "health": participant["health"],
            "max_health": participant["max_health"],
            "gate_id": party.get("gate_id"),
            "gold_reward": {"normal": 0, "task": 10, "boss": 25}.get(party.get("gate_id"), 0) if result == "extracted" else 0,
            "loot": {"sealed_idol": participant["loot"]} if result == "extracted" and participant["loot"] > 0 else {},
            "experience_awarded": 20 if result == "extracted" else 0,
            "stress": 0,
            "cause": participant["death_cause"] if result == "dead" else None,
            "room_id": participant["death_room"] if result == "dead" else current_tile["id"],
        })
    party["phase"] = "complete" if outcome == "extracted" else outcome
    party["outcome"] = {"result": outcome, "gate_id": party.get("gate_id"),
                        "loot": sum(p["loot"] for p in party["players"] if p["alive"]),
                        "player_results": player_results}


def _add_log(party: dict, text: str) -> None:
    party["log"].append(text)
    party["log"] = party["log"][-12:]


def _begin_ready(party: dict) -> None:
    if party["id"] in RANDOM_QUEUE:
        RANDOM_QUEUE.remove(party["id"])
    party["phase"] = "ready_check"
    party["ready_deadline"] = _now() + READY_SECONDS
    for player in party["players"]:
        player["ready"] = False
    _add_log(party, "Ready check started. Everyone has 30 seconds.")


def _start_expedition(party: dict) -> None:
    party["phase"] = "voting"
    party["ready_deadline"] = None
    party["votes"] = {}
    party["dungeon_options"] = DUNGEONS[:] if int(time.time()) % 2 == 0 else list(reversed(DUNGEONS))
    _add_log(party, "Party ready. Vote for a destination.")


def _tick(party: dict) -> None:
    now = _now()
    if party["phase"] == "matchmaking" and (len(party["players"]) >= MAX_PLAYERS or now - party["created_at"] >= RANDOM_SECONDS):
        _begin_ready(party)
    elif party["phase"] == "ready_check" and party["ready_deadline"] and now >= party["ready_deadline"]:
        if party["mode"] == "random":
            expired = party.setdefault("expired_players", set())
            expired.update(p["id"] for p in party["players"] if not p["ready"])
            party["players"] = [p for p in party["players"] if p["ready"]]
            if not party["players"]:
                party["phase"], party["ready_deadline"] = "closed", None
                return
            party["leader_id"] = party["players"][0]["id"]
        for player in party["players"]:
            player["ready"] = False
        party["ready_deadline"] = None
        if party["mode"] == "random":
            party["phase"] = "matchmaking"
            party["created_at"] = now
            if party["id"] not in RANDOM_QUEUE:
                RANDOM_QUEUE.append(party["id"])
            _add_log(party, "Ready check timed out. Ready players returned to matchmaking.")
        else:
            party["phase"] = "forming"
            _add_log(party, "Ready check timed out. The invite lobby is open again.")


def _snapshot(party: dict, viewer_id: str) -> dict:
    _tick(party)
    gate = EXIT_GATES.get(party["dungeon_id"], {"id": "normal", "label": "Clear Route", "condition": None, "reward": 0}) if party["dungeon_id"] else {"id": "normal", "label": "Clear Route", "condition": None, "reward": 0}
    gate_available = gate["condition"] is None or party.get(gate["condition"], False)
    result = party["outcome"]
    if result is None:
        dead_results = []
        for participant in party["players"]:
            if not participant["alive"]:
                dead_results.append({
                    "operation_id": party["id"] + ":" + participant["id"],
                    "party_id": party["id"], "player_id": participant["id"],
                    "character_id": participant["character_id"], "outcome": "dead",
                    "dungeon_id": party["dungeon_id"], "depth": party["tile_index"] + 1,
                    "health": participant["health"], "max_health": participant["max_health"],
                    "gate_id": None, "gold_reward": 0, "loot": {},
                    "experience_awarded": 0, "stress": 0,
                    "cause": participant["death_cause"], "room_id": participant["death_room"],
                })
        if dead_results:
            result = {"result": "ongoing", "player_results": dead_results}
    return {"ok": True, "party": {"id": party["id"], "code": party["code"],
            "mode": party["mode"], "phase": party["phase"], "leader_id": party["leader_id"],
            "players": [{k: p.get(k) for k in ("id", "name", "character_id", "class_id", "ready", "alive", "loot", "health", "max_health")} for p in party["players"]],
            "viewer_id": viewer_id, "is_leader": viewer_id == party["leader_id"],
            "viewer_alive": next((p["alive"] for p in party["players"] if p["id"] == viewer_id), False),
            "ready_seconds": max(0, int(party["ready_deadline"] - _now())) if party["ready_deadline"] else None,
            "dungeon_options": party["dungeon_options"], "votes": party["votes"],
            "dungeon_id": party["dungeon_id"], "tile": TILES[party["tile_index"]],
            "exit_gate": {"id": gate["id"], "label": gate["label"], "condition": gate["condition"],
                          "available": gate_available, "reward": gate["reward"]},
            "tile_index": party["tile_index"], "tile_count": len(TILES), "tile_event": party["tile_event"],
            "decision": party["decision"], "combat": party["combat"],
            "active_player_id": (_active_player(party) or {}).get("id"), "log": party["log"],
            "outcome": result}}


def _resolve_votes(party: dict) -> None:
    votes = party["votes"]
    if not party["players"] or any(p["id"] not in votes for p in party["players"]):
        return
    winner = max(party["dungeon_options"], key=lambda d: list(votes.values()).count(d))
    party["dungeon_id"] = winner
    party["phase"] = "exploration"
    _add_log(party, "The party chose " + winner.replace("_", " ") + ".")


def _action(party: dict, player_id: str, action: str, body: dict) -> None:
    _tick(party)
    player = _player(party, player_id)
    if action == "start_ready":
        if player_id != party["leader_id"] or party["phase"] != "forming":
            raise ValueError("only the host can start a ready check")
        _begin_ready(party)
    elif action == "ready":
        if party["phase"] != "ready_check":
            raise ValueError("ready check is not active")
        player["ready"] = bool(body.get("ready", True))
        if all(p["ready"] for p in party["players"]):
            _start_expedition(party)
    elif action == "vote":
        if party["phase"] != "voting":
            raise ValueError("dungeon vote is not active")
        dungeon = _required(body, "dungeon_id", 48)
        if dungeon not in party["dungeon_options"]:
            raise ValueError("dungeon is not one of the current options")
        party["votes"][player_id] = dungeon
        _resolve_votes(party)
    elif action == "advance":
        if party["phase"] != "exploration" or party["combat"]:
            raise ValueError("cannot advance now")
        if player_id != (_active_player(party) or {}).get("id"):
            raise ValueError("wait for your turn")
        if party["decision"]:
            raise ValueError("resolve the current decision first")
        if party["tile_index"] >= len(TILES) - 1:
            raise ValueError("the exit is already reached")
        party["tile_index"] += 1
        party["turn_index"] += 1
        party["tile_event"] = False
        tile = TILES[party["tile_index"]]
        _add_log(party, player["name"] + " advanced to " + tile["name"] + ".")
        if tile["kind"] == "fight":
            party["combat"] = {"enemy": "Grave Watcher", "enemy_hp": 12, "intent": "Heavy strike", "round": 1}
            active = _active_player(party)
            _add_log(party, "Combat begins. " + (active or player)["name"] + " has the first action.")
        elif tile["kind"] == "loot":
            party["decision"] = "loot"
        elif tile["kind"] == "junction":
            party["decision"] = "passage"
    elif action == "decision":
        if player_id != (_active_player(party) or {}).get("id") or not party["decision"]:
            raise ValueError("no decision is waiting for your turn")
        choice = _required(body, "choice", 32)
        if party["decision"] == "loot":
            if choice not in ("take", "leave"):
                raise ValueError("choose take or leave")
            if choice == "take":
                player["loot"] += 1
                _add_log(party, player["name"] + " claimed the coffer's shared expedition token.")
            else:
                _add_log(party, player["name"] + " left the coffer unopened.")
            party["task_complete"] = True
        elif party["decision"] == "passage":
            if choice not in ("left", "right"):
                raise ValueError("choose left or right")
            _add_log(party, player["name"] + " chose the " + choice + " passage.")
        party["decision"] = None
        party["turn_index"] += 1
    elif action in ("attack", "guard", "ability"):
        if party["phase"] != "exploration" or not party["combat"]:
            raise ValueError("no fight is active")
        if player_id != (_active_player(party) or {}).get("id"):
            raise ValueError("wait for your turn")
        combat = party["combat"]
        if action == "attack":
            combat["enemy_hp"] -= 4
            _add_log(party, player["name"] + " struck the Grave Watcher for 4.")
        elif action == "ability":
            class_id = player.get("class_id", "knight")
            if class_id == "cleric":
                restored = min(5, player["max_health"] - player["health"])
                player["health"] += restored
                combat["enemy_hp"] -= 3
                _add_log(party, player["name"] + " used Mending Light: healed " + str(restored) + " and dealt 3.")
            elif class_id == "rogue":
                combat["enemy_hp"] -= 5
                _add_log(party, player["name"] + " used Shadowstep: dealt 5 and avoided the strike.")
            else:
                combat["enemy_hp"] -= 6
                _add_log(party, player["name"] + " used Shield Break: dealt 6.")
        else:
            _add_log(party, player["name"] + " guarded against the telegraphed strike.")
        if combat["enemy_hp"] <= 0:
            for participant in party["players"]:
                if participant["alive"]:
                    participant["loot"] += 1
            party["combat"] = None
            party["boss_defeated"] = True
            party["tile_event"] = True
            _add_log(party, "The Grave Watcher fell. The path forward is clear.")
            party["turn_index"] += 1
        else:
            if action != "guard" and not (action == "ability" and player.get("class_id") == "rogue"):
                damage = 8 if combat["intent"] == "Heavy strike" else 5
                player["health"] = max(0, player["health"] - damage)
                _add_log(party, "The Grave Watcher hit " + player["name"] + " for " + str(damage) + ".")
                if player["health"] == 0:
                    player["alive"] = False
                    player["death_cause"] = "Grave Watcher"
                    player["death_room"] = TILES[party["tile_index"]]["id"]
                    _add_log(party, player["name"] + " fell and is now spectating.")
            combat["intent"] = "Strike" if combat["intent"] == "Heavy strike" else "Heavy strike"
            combat["round"] += 1
            _add_log(party, "The enemy turn resolves automatically; " + combat["intent"] + " is telegraphed.")
            party["turn_index"] += 1
            if not any(p["alive"] for p in party["players"]):
                _finish(party, "failed")
    elif action == "extract":
        if party["phase"] != "exploration" or party["tile_index"] != len(TILES) - 1 or party["combat"]:
            raise ValueError("the party has not reached the safe exit")
        gate = EXIT_GATES.get(party["dungeon_id"], {"id": "normal", "label": "Clear Route", "condition": None, "reward": 0})
        if gate["condition"] and not party.get(gate["condition"], False):
            raise ValueError("the " + gate["id"] + " exit gate is sealed: " + gate["label"] + " condition not met")
        party["gate_id"] = gate["id"]
        _finish(party, "extracted")
        _add_log(party, "The party extracted together with " + str(party["outcome"]["loot"]) + " loot tokens.")
    elif action == "retreat":
        if party["phase"] != "exploration" or party["combat"]:
            raise ValueError("retreat is only available between encounters")
        if player_id != (_active_player(party) or {}).get("id"):
            raise ValueError("wait for your turn")
        _finish(party, "retreated")
        _add_log(party, player["name"] + " called for a retreat.")
    elif action == "leave":
        if not player["alive"]:
            player["departed"] = True
            _add_log(party, player["name"] + " left while spectating; the death record is preserved.")
            return
        party["players"] = [p for p in party["players"] if p["id"] != player_id]
        party["votes"].pop(player_id, None)
        if not party["players"]:
            party["phase"] = "closed"
            if party["id"] in RANDOM_QUEUE:
                RANDOM_QUEUE.remove(party["id"])
        elif player_id == party["leader_id"]:
            party["leader_id"] = party["players"][0]["id"]
        if party["phase"] == "voting":
            _resolve_votes(party)
        elif party["phase"] == "ready_check" and all(p["ready"] for p in party["players"]):
            _start_expedition(party)
        _add_log(party, player["name"] + " left the party.")
    else:
        raise ValueError("unsupported party action")


class Handler(SimpleHTTPRequestHandler):
    server_version = "DarkDungeonLoopback/0.1"

    def log_message(self, format, *args):
        print("[loopback] " + (format % args))

    def _json(self, status: int, payload: dict):
        raw = json.dumps(payload, separators=(",", ":")).encode("utf-8")
        self.send_response(status)
        self.send_header("Content-Type", "application/json; charset=utf-8")
        self.send_header("Cache-Control", "no-store")
        self.send_header("Content-Length", str(len(raw)))
        self.end_headers()
        self.wfile.write(raw)

    def _body(self):
        length = min(int(self.headers.get("Content-Length", "0")), 16384)
        return json.loads(self.rfile.read(length) or b"{}")

    def do_GET(self):
        parsed = urlparse(self.path)
        if parsed.path == "/api/state":
            try:
                query = parse_qs(parsed.query)
                code, player_id = query.get("party_id", [""])[0], query.get("player_id", [""])[0]
                with LOCK:
                    party = _party(code)
                    _tick(party)
                    if player_id in party.get("expired_players", ()):
                        self._json(200, {"ok": False, "error": "ready_expired", "party_id": code})
                        return
                    _player(party, player_id)
                    result = _snapshot(party, player_id)
                self._json(200, result)
            except LookupError:
                self._json(404, {"ok": False, "error": "party_not_found", "party_id": code})
            except (KeyError, ValueError) as exc:
                self._json(404, {"ok": False, "error": str(exc) or "party not found"})
            return
        return super().do_GET()

    def do_POST(self):
        parsed = urlparse(self.path)
        try:
            body = self._body()
            with LOCK:
                if parsed.path == "/api/party":
                    mode = body.get("mode")
                    if mode not in ("invite", "random"):
                        raise ValueError("mode must be invite or random")
                    if mode == "random":
                        player_id = _required(body, "player_id", 64)
                        for queued in list(RANDOM_QUEUE):
                            _tick(PARTIES[queued])
                        for existing in PARTIES.values():
                            if existing["mode"] != "random" or existing["phase"] not in ("matchmaking", "ready_check"):
                                continue
                            _tick(existing)
                            if any(p["id"] == player_id for p in existing["players"]):
                                self._json(200, _snapshot(existing, player_id))
                                return
                    party = _new_party(body, mode)
                    if mode == "random":
                        candidate = next((PARTIES[c] for c in RANDOM_QUEUE if c in PARTIES and PARTIES[c]["phase"] == "matchmaking" and len(PARTIES[c]["players"]) < MAX_PLAYERS), None)
                        if candidate:
                            candidate.get("expired_players", set()).discard(player_id)
                            candidate["players"].append(party["players"][0])
                            candidate["created_at"] = min(candidate["created_at"], _now())
                            del PARTIES[party["id"]]
                            party = candidate
                        if party["id"] not in RANDOM_QUEUE:
                            RANDOM_QUEUE.append(party["id"])
                    result = _snapshot(party, body["player_id"])
                elif parsed.path == "/api/join":
                    party = _party(_required(body, "code", 8))
                    player_id = _required(body, "player_id", 64)
                    if party["mode"] != "invite" or party["phase"] != "forming":
                        raise ValueError("invite party is no longer open")
                    if len(party["players"]) >= MAX_PLAYERS:
                        raise ValueError("party is full")
                    if any(p["id"] == player_id for p in party["players"]):
                        raise ValueError("player already joined")
                    max_health = max(1, min(60, int(body.get("max_health", 20))))
                    party["players"].append({"id": player_id, "name": _clean(body.get("name", "Delver"), 32), "character_id": _clean(body.get("character_id", "local"), 64), "class_id": _clean(body.get("class_id", "knight"), 24).lower(), "ready": False, "alive": True, "loot": 0, "health": max(1, min(max_health, int(body.get("health", max_health)))), "max_health": max_health, "death_cause": None, "death_room": None})
                    result = _snapshot(party, player_id)
                elif parsed.path == "/api/action":
                    party = _party(_required(body, "party_id", 8))
                    player_id = _required(body, "player_id", 64)
                    _action(party, player_id, _required(body, "action", 24), body)
                    result = _snapshot(party, player_id)
                else:
                    self._json(404, {"ok": False, "error": "unknown endpoint"})
                    return
            self._json(200, result)
        except LookupError:
            self._json(404, {"ok": False, "error": "party_not_found", "party_id": body.get("party_id") or body.get("code")})
        except (KeyError, ValueError, TypeError, json.JSONDecodeError) as exc:
            self._json(400, {"ok": False, "error": str(exc) or "invalid request"})


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--host", default="127.0.0.1")
    parser.add_argument("--port", type=int, default=8765)
    parser.add_argument("--directory", default=".", help="directory containing the HTML5 bundle")
    args = parser.parse_args()
    os.chdir(args.directory)
    Handler.directory = os.getcwd()
    server = ThreadingHTTPServer((args.host, args.port), Handler)
    print(f"Dark Dungeon loopback is serving {Handler.directory} at http://{args.host}:{args.port}")
    server.serve_forever()


if __name__ == "__main__":
    main()
