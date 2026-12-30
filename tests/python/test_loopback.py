import unittest
import json
import threading
from urllib.error import HTTPError
from urllib.request import Request, urlopen

from server import loopback


class LoopbackPartyTests(unittest.TestCase):
    def setUp(self):
        with loopback.LOCK:
            loopback.PARTIES.clear()
            loopback.RANDOM_QUEUE.clear()

    def create_invite(self):
        with loopback.LOCK:
            return loopback._new_party({"player_id": "p1", "name": "Host"}, "invite")

    def test_invite_ready_vote_explore_fight_and_extract(self):
        with loopback.LOCK:
            party = self.create_invite()
            party["players"].append({"id": "p2", "name": "Guest", "character_id": "hero2", "ready": False, "alive": True, "loot": 0, "health": 20, "max_health": 20, "death_cause": None, "death_room": None})
            loopback._action(party, "p1", "start_ready", {})
            self.assertEqual(party["phase"], "ready_check")
            loopback._action(party, "p1", "ready", {"ready": True})
            loopback._action(party, "p2", "ready", {"ready": True})
            self.assertEqual(party["phase"], "voting")
            destination = party["dungeon_options"][0]
            loopback._action(party, "p1", "vote", {"dungeon_id": destination})
            loopback._action(party, "p2", "vote", {"dungeon_id": destination})
            self.assertEqual(party["phase"], "exploration")
            loopback._action(party, "p1", "advance", {})
            self.assertEqual(loopback._active_player(party)["id"], "p2")
            loopback._action(party, "p2", "decision", {"choice": "left"})
            loopback._action(party, "p1", "advance", {})
            loopback._action(party, "p2", "decision", {"choice": "take"})
            loopback._action(party, "p1", "advance", {})
            self.assertIsNotNone(party["combat"])
            self.assertEqual(loopback._active_player(party)["id"], "p2")
            loopback._action(party, "p2", "ability", {})
            loopback._action(party, "p1", "ability", {})
            self.assertIsNone(party["combat"])
            self.assertEqual([p["loot"] for p in party["players"]], [1, 2])
            loopback._action(party, "p2", "advance", {})
            loopback._action(party, "p2", "extract", {"gate_id": "task"})
            self.assertEqual(party["phase"], "complete")
            self.assertEqual(party["outcome"]["result"], "extracted")

    def test_turn_and_vote_validation(self):
        with loopback.LOCK:
            party = self.create_invite()
            party["players"].append({"id": "p2", "name": "Guest", "character_id": "h2", "ready": False, "alive": True, "loot": 0, "health": 20, "max_health": 20, "death_cause": None, "death_room": None})
            loopback._begin_ready(party)
            for p in party["players"]:
                loopback._action(party, p["id"], "ready", {"ready": True})
            loopback._action(party, "p1", "vote", {"dungeon_id": party["dungeon_options"][0]})
            with self.assertRaisesRegex(ValueError, "not one of the current options"):
                loopback._action(party, "p2", "vote", {"dungeon_id": "unknown"})
            loopback._action(party, "p2", "vote", {"dungeon_id": party["dungeon_options"][0]})
            with self.assertRaisesRegex(ValueError, "wait for your turn"):
                loopback._action(party, "p2", "advance", {})

    def test_random_party_starts_when_full(self):
        with loopback.LOCK:
            first = loopback._new_party({"player_id": "p1"}, "random")
            second = loopback._new_party({"player_id": "p2"}, "random")
            first["players"].append(second["players"][0])
            first["players"].extend([
                {"id": "p3", "name": "Third", "character_id": "h3", "ready": False, "alive": True, "loot": 0, "health": 20, "max_health": 20, "death_cause": None, "death_room": None},
                {"id": "p4", "name": "Fourth", "character_id": "h4", "ready": False, "alive": True, "loot": 0, "health": 20, "max_health": 20, "death_cause": None, "death_room": None},
            ])
            loopback._tick(first)
            self.assertEqual(first["phase"], "ready_check")
            self.assertEqual(len(first["players"]), 4)

    def test_invite_ready_timeout_reopens_lobby(self):
        with loopback.LOCK:
            party = self.create_invite()
            party["players"].append({"id": "p2", "name": "Guest", "character_id": "h2", "ready": False, "alive": True, "loot": 0, "health": 20, "max_health": 20, "death_cause": None, "death_room": None})
            loopback._begin_ready(party)
            loopback._action(party, "p1", "ready", {"ready": True})
            party["ready_deadline"] = -1
            loopback._tick(party)
            self.assertEqual(party["phase"], "forming")
            self.assertEqual([p["id"] for p in party["players"]], ["p1", "p2"])
            self.assertFalse(any(p["ready"] for p in party["players"]))

    def test_random_ready_timeout_restarts_matchmaking(self):
        with loopback.LOCK:
            party = loopback._new_party({"player_id": "p1"}, "random")
            party["phase"] = "ready_check"
            party["ready_deadline"] = -1
            party["players"][0]["ready"] = True
            loopback._tick(party)
            self.assertEqual(party["phase"], "matchmaking")
            self.assertIn(party["id"], loopback.RANDOM_QUEUE)
            self.assertFalse(party["players"][0]["ready"])

    def test_departing_voter_cannot_decide_dungeon(self):
        party = self.create_invite()
        for pid in ("p2", "p3"):
            party["players"].append(dict(party["players"][0], id=pid))
        loopback._start_expedition(party)
        first, second = party["dungeon_options"]
        loopback._action(party, "p1", "vote", {"dungeon_id": first})
        loopback._action(party, "p1", "leave", {})
        loopback._action(party, "p2", "vote", {"dungeon_id": second})
        self.assertEqual(party["phase"], "voting")
        loopback._action(party, "p3", "leave", {})
        self.assertEqual(party["dungeon_id"], second)
        self.assertEqual(party["leader_id"], "p2")

    def test_skipping_coffer_does_not_seal_chapel_exit(self):
        with loopback.LOCK:
            party = self.create_invite()
            party["phase"] = "exploration"
            party["dungeon_id"] = "drowned_chapel"
            party["tile_index"] = 2
            party["decision"] = "loot"
            loopback._action(party, "p1", "decision", {"choice": "leave"})
            party["tile_index"] = len(loopback.TILES) - 1
            loopback._action(party, "p1", "extract", {})
            self.assertEqual(party["outcome"]["gate_id"], "task")
            self.assertEqual(party["outcome"]["loot"], 0)

    def test_leaving_after_death_preserves_immediate_result(self):
        with loopback.LOCK:
            party = self.create_invite()
            party["players"].append({"id": "p2", "name": "Guest", "character_id": "h2", "class_id": "knight", "ready": False, "alive": True, "loot": 0, "health": 20, "max_health": 20, "death_cause": None, "death_room": None})
            fallen = party["players"][0]
            fallen.update(alive=False, health=0, death_cause="Grave Watcher", death_room="ambush")
            loopback._action(party, "p1", "leave", {})
            snapshot = loopback._snapshot(party, "p1")["party"]
            self.assertIn(fallen, party["players"])
            self.assertEqual(snapshot["outcome"]["player_results"][0]["outcome"], "dead")
            self.assertEqual(snapshot["outcome"]["player_results"][0]["cause"], "Grave Watcher")

    def test_ability_effect_depends_on_class(self):
        with loopback.LOCK:
            party = self.create_invite()
            party["players"][0]["class_id"] = "rogue"
            party["phase"] = "exploration"
            party["combat"] = {"enemy": "Grave Watcher", "enemy_hp": 12, "intent": "Heavy strike", "round": 1}
            loopback._action(party, "p1", "ability", {})
            self.assertEqual(party["combat"]["enemy_hp"], 7)
            self.assertEqual(party["players"][0]["health"], 20)
            self.assertTrue(any("Shadowstep" in line for line in party["log"]))

    def test_exit_gates_require_task_and_boss_completion(self):
        with loopback.LOCK:
            party = self.create_invite()
            party["phase"] = "exploration"
            party["tile_index"] = len(loopback.TILES) - 1
            party["dungeon_id"] = "drowned_chapel"
            party["boss_defeated"] = False
            party["task_complete"] = False
            with self.assertRaisesRegex(ValueError, "task exit gate is sealed"):
                loopback._action(party, "p1", "extract", {})
            party["dungeon_id"] = "catacombs"
            with self.assertRaisesRegex(ValueError, "boss exit gate is sealed"):
                loopback._action(party, "p1", "extract", {})
            party["boss_defeated"] = True
            loopback._action(party, "p1", "extract", {})
            self.assertEqual(party["outcome"]["gate_id"], "boss")


class LoopbackHttpTests(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        with loopback.LOCK:
            loopback.PARTIES.clear()
            loopback.RANDOM_QUEUE.clear()
        loopback.Handler.directory = str(__import__("pathlib").Path(__file__).resolve().parents[2])
        cls.server = loopback.ThreadingHTTPServer(("127.0.0.1", 0), loopback.Handler)
        cls.thread = threading.Thread(target=cls.server.serve_forever, daemon=True)
        cls.thread.start()
        cls.base = "http://127.0.0.1:" + str(cls.server.server_address[1])

    @classmethod
    def tearDownClass(cls):
        cls.server.shutdown()
        cls.server.server_close()
        cls.thread.join(timeout=2)

    def call(self, path, body=None):
        if body is None:
            request = Request(self.base + path, method="GET")
        else:
            data = json.dumps(body).encode("utf-8")
            request = Request(self.base + path, data=data, headers={"Content-Type": "application/json"}, method="POST")
        with urlopen(request, timeout=2) as response:
            return json.loads(response.read().decode("utf-8"))

    def test_random_retry_timeout_and_replacement(self):
        def queue(pid):
            return self.call("/api/party", {"mode":"random", "player_id":pid})["party"]
        code = queue("q1")["id"]
        self.assertEqual(len(queue("q1")["players"]), 1)
        queue("q2")
        queue("q3")
        self.assertEqual(queue("q4")["phase"], "ready_check")
        for pid in ("q2", "q3", "q4"):
            self.call("/api/action", {"party_id":code,"player_id":pid,"action":"ready"})
        with loopback.LOCK:
            loopback.PARTIES[code]["ready_deadline"] = -1
        expired = self.call("/api/state?party_id=" + code + "&player_id=q1")
        self.assertEqual(expired["error"], "ready_expired")
        state = self.call("/api/state?party_id=" + code + "&player_id=q2")["party"]
        self.assertEqual(state["phase"], "matchmaking")
        self.assertEqual(state["leader_id"], "q2")
        self.assertFalse(any(p["ready"] for p in state["players"]))
        replacement = queue("q5")
        self.assertEqual(replacement["id"], code)
        self.assertEqual(replacement["phase"], "ready_check")

    def test_missing_session_is_distinct_404(self):
        request = Request(self.base + "/api/state?party_id=99999&player_id=gone", method="GET")
        with self.assertRaises(HTTPError) as error:
            urlopen(request, timeout=2)
        self.assertEqual(error.exception.code, 404)
        payload = json.loads(error.exception.read().decode("utf-8"))
        error.exception.close()
        self.assertEqual(payload["error"], "party_not_found")
        self.assertEqual(payload["party_id"], "99999")

    def test_json_create_join_ready_and_poll(self):
        host = self.call("/api/party", {"mode": "invite", "player_id": "http-host", "name": "Host", "character_id": "knight"})
        code = host["party"]["code"]
        guest = self.call("/api/join", {"code": code, "player_id": "http-guest", "name": "Guest", "character_id": "rogue"})
        self.assertEqual(len(guest["party"]["players"]), 2)
        host = self.call("/api/action", {"party_id": code, "player_id": "http-host", "action": "start_ready"})
        self.assertEqual(host["party"]["phase"], "ready_check")
        self.call("/api/action", {"party_id": code, "player_id": "http-host", "action": "ready", "ready": True})
        guest = self.call("/api/action", {"party_id": code, "player_id": "http-guest", "action": "ready", "ready": True})
        self.assertEqual(guest["party"]["phase"], "voting")
        polled = self.call("/api/state?party_id=" + code + "&player_id=http-host")
        self.assertEqual(polled["party"]["phase"], "voting")

    def test_two_clients_play_shared_dungeon_and_extract_loot(self):
        host = self.call("/api/party", {"mode": "invite", "player_id": "e2e-host", "name": "Host", "character_id": "knight"})["party"]
        code = host["code"]
        self.call("/api/join", {"code": code, "player_id": "e2e-guest", "name": "Guest", "character_id": "rogue"})

        def act(player, action, **fields):
            return self.call("/api/action", {"party_id": code, "player_id": player, "action": action, **fields})["party"]

        act("e2e-host", "start_ready")
        act("e2e-host", "ready", ready=True)
        party = act("e2e-guest", "ready", ready=True)
        option = "drowned_chapel"
        act("e2e-host", "vote", dungeon_id=option)
        party = act("e2e-guest", "vote", dungeon_id=option)
        self.assertEqual(party["phase"], "exploration")

        party = act("e2e-host", "advance")
        self.assertEqual(party["decision"], "passage")
        self.assertEqual(party["active_player_id"], "e2e-guest")
        act("e2e-guest", "decision", choice="left")
        party = act("e2e-host", "advance")
        self.assertEqual(party["decision"], "loot")
        party = act("e2e-guest", "decision", choice="take")
        self.assertEqual(party["players"][1]["loot"], 1)
        party = act("e2e-host", "advance")
        self.assertIsNotNone(party["combat"])
        self.assertEqual(party["active_player_id"], "e2e-guest")
        with self.assertRaises(HTTPError) as error:
            act("e2e-host", "attack")
        error.exception.close()
        act("e2e-guest", "attack")
        act("e2e-host", "ability")
        party = act("e2e-guest", "ability")
        self.assertIsNone(party["combat"])
        party = act("e2e-host", "advance")
        self.assertEqual(party["tile"]["kind"], "exit")
        party = act("e2e-host", "extract")
        self.assertEqual(party["phase"], "complete")
        self.assertEqual(party["outcome"]["result"], "extracted")
        self.assertEqual(party["outcome"]["loot"], 3)
        self.assertEqual(len(party["outcome"]["player_results"]), 2)
        self.assertEqual(party["outcome"]["player_results"][1]["loot"], {"sealed_idol": 2})
        self.assertEqual(party["outcome"]["player_results"][0]["gold_reward"], 10)
        self.assertEqual(party["outcome"]["player_results"][0]["health"], 15)
        self.assertEqual(party["outcome"]["player_results"][1]["health"], 12)
        self.assertEqual(party["outcome"]["player_results"][0]["max_health"], 20)
        self.assertEqual(party["outcome"]["player_results"][0]["operation_id"], code + ":e2e-host")

    def test_dead_player_can_spectate_terminal_failure(self):
        created = self.call("/api/party", {"mode": "invite", "player_id": "dead-player", "name": "Fallen", "character_id": "fragile", "max_health": 1})["party"]
        code = created["code"]

        def act(action, **fields):
            return self.call("/api/action", {"party_id": code, "player_id": "dead-player", "action": action, **fields})["party"]

        act("start_ready")
        ready = act("ready", ready=True)
        party = act("vote", dungeon_id=ready["dungeon_options"][0])
        self.assertEqual(party["phase"], "exploration")
        act("advance")
        act("decision", choice="left")
        act("advance")
        act("decision", choice="leave")
        act("advance")
        party = act("attack")
        self.assertEqual(party["phase"], "failed")
        self.assertFalse(party["players"][0]["alive"])
        self.assertFalse(party["viewer_alive"])
        self.assertEqual(party["outcome"]["player_results"][0]["outcome"], "dead")
        self.assertEqual(party["outcome"]["player_results"][0]["health"], 0)
        spectated = self.call("/api/state?party_id=" + code + "&player_id=dead-player")["party"]
        self.assertEqual(spectated["phase"], "failed")


if __name__ == "__main__":
    unittest.main()
