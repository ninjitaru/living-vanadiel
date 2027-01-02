"""
Checks that tools/adventurer_ai.py keeps to its budget. It talks to a pretend API on this computer, so it costs nothing.
It uses temporary copies of the tables, so the counts of a real server stay as they are.

    python tools/test_adventurer_ai.py
"""

import json
import threading
import time
import unittest
from http.server import BaseHTTPRequestHandler, HTTPServer

import anthropic  # pylint: disable=import-error

import adventurer_ai as ai  # pylint: disable=import-error

TABLES = ("adventurer_chat", "adventurer_ai_usage", "adventurer_ai_state")
GOOD = {
    "route": "chat",
    "about": "",
    "details": "",
    "say": "Well met, friend\u2019s friend! \u2728",
    "feeling": 1,
    "remember": "likes | fishing",
}


class PretendApi(BaseHTTPRequestHandler):
    counted = 500
    reply = GOOD
    stop = "end_turn"
    status = 200
    asked = []

    def do_POST(self):
        body = json.loads(self.rfile.read(int(self.headers["Content-Length"])))
        api = PretendApi
        if self.path.startswith("/v1/messages/count_tokens"):
            self.send(200, {"input_tokens": api.counted})
            return
        api.asked.append(body)
        if api.status != 200:
            self.send(
                api.status,
                {
                    "type": "error",
                    "error": {"type": "overloaded_error", "message": "busy"},
                },
            )
            return
        self.send(
            200,
            {
                "id": "msg_1",
                "type": "message",
                "role": "assistant",
                "model": body["model"],
                "content": [{"type": "text", "text": json.dumps(api.reply)}],
                "stop_reason": api.stop,
                "stop_sequence": None,
                "usage": {"input_tokens": api.counted, "output_tokens": 40},
            },
        )

    def send(self, status, body):
        data = json.dumps(body).encode()
        self.send_response(status)
        self.send_header("Content-Type", "application/json")
        self.send_header("Content-Length", str(len(data)))
        self.end_headers()
        self.wfile.write(data)

    def log_message(self, *args):
        pass


class AiChat(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.server = HTTPServer(("127.0.0.1", 0), PretendApi)
        threading.Thread(target=cls.server.serve_forever, daemon=True).start()
        cls.client = anthropic.Anthropic(
            api_key="pretend",
            base_url=f"http://127.0.0.1:{cls.server.server_port}",
            max_retries=0,
        )
        cls.database = ai.connect()
        cls.cur = cls.database.cursor()
        for table in TABLES:
            cls.cur.execute(f"CREATE TEMPORARY TABLE pretend_{table} LIKE {table}")
            cls.cur.execute(f"ALTER TABLE pretend_{table} RENAME {table}")

    @classmethod
    def tearDownClass(cls):
        cls.server.shutdown()
        cls.database.close()

    def setUp(self):
        PretendApi.counted = 500
        PretendApi.reply = GOOD
        PretendApi.stop = "end_turn"
        PretendApi.status = 200
        PretendApi.asked = []
        ai.known.clear()
        self.clear()
        self.addCleanup(self.clear)
        self.settings = {
            "ADVENTURER_AI_MODEL": "claude-haiku-5-5",
            "ADVENTURER_AI_DAILY_TOKENS": "2000",
            "ADVENTURER_AI_MONTHLY_TOKENS": "5000",
            "ADVENTURER_AI_REPLY_TOKENS": "200",
        }

    def clear(self):
        for table in TABLES:
            self.cur.execute(f"DELETE FROM {table}")

    def ask(self, ago=0):
        self.cur.execute(
            "INSERT INTO adventurer_chat(charid, playerid, kind, scene, asked) VALUES(1, 2, 'tell', 'Now they say: hm', ?)",
            (int(time.time()) - ago,),
        )
        ai.work(self.cur, self.client, self.settings)
        self.cur.execute(
            "SELECT answer, answered FROM adventurer_chat ORDER BY id DESC LIMIT 1"
        )
        reply, answered = self.cur.fetchone()
        self.assertGreater(answered, 0)
        return reply

    def usage(self):
        self.cur.execute(
            "SELECT COALESCE(SUM(calls), 0), COALESCE(SUM(tokens_in), 0), COALESCE(SUM(tokens_out), 0), COALESCE(SUM(stopped), 0) FROM adventurer_ai_usage"
        )
        return tuple(int(x) for x in self.cur.fetchone())

    def test_answers_and_counts(self):
        self.assertEqual(
            self.ask(), "chat|||1|likes fishing|Well met, friend's friend!"
        )
        self.assertEqual(self.usage(), (1, 500, 40, 0))
        self.assertEqual(PretendApi.asked[0]["max_tokens"], 200)
        self.assertEqual(PretendApi.asked[0]["thinking"], {"type": "disabled"})

    def test_stops_before_the_daily_limit(self):
        answers = [self.ask() for _ in range(6)]
        calls, read, written, stopped = self.usage()
        self.assertEqual((calls, stopped), (3, 3))
        self.assertEqual(
            [bool(x) for x in answers], [True, True, True, False, False, False]
        )
        self.assertLessEqual(read + written, 2000)
        self.assertEqual(len(PretendApi.asked), 3)

    def test_stops_at_the_monthly_limit(self):
        self.cur.execute(
            "INSERT INTO adventurer_ai_usage(day, kind, tokens_in) VALUES(UTC_DATE() - INTERVAL 3 DAY, 'tell', 4500)"
        )
        self.assertEqual(self.ask(), "")
        self.assertEqual(PretendApi.asked, [])

    def test_old_use_does_not_count(self):
        self.cur.execute(
            "INSERT INTO adventurer_ai_usage(day, kind, tokens_in) VALUES(UTC_DATE() - INTERVAL 31 DAY, 'tell', 4900)"
        )
        self.assertNotEqual(self.ask(), "")

    def test_a_long_question_does_not_fit(self):
        PretendApi.counted = 1900
        self.assertEqual(self.ask(), "")
        self.assertEqual(self.usage(), (0, 0, 0, 1))

    def test_no_answer_when_it_is_too_late(self):
        self.assertEqual(self.ask(ago=60), "")
        self.assertEqual(PretendApi.asked, [])

    def test_a_question_about_the_game_is_sorted_once(self):
        PretendApi.reply = {
            "route": "place",
            "about": "Lower Jeuno",
            "details": "",
            "say": "No idea!",
            "feeling": 0,
            "remember": "",
        }
        self.assertEqual(self.ask(), "place|Lower Jeuno||0||")
        self.assertEqual(self.ask(), "place|Lower Jeuno||0||")
        self.assertEqual(len(PretendApi.asked), 1)
        self.cur.execute("SELECT kind, calls FROM adventurer_ai_usage")
        self.assertEqual(self.cur.fetchall(), [("sorted", 1)])

    def test_bad_endings_still_count(self):
        for stop in ("refusal", "max_tokens", "schema_enforcement_failed"):
            PretendApi.stop = stop
            self.assertEqual(self.ask(), "")
        self.assertEqual(self.usage()[0], 3)

    def test_an_error_is_no_answer(self):
        PretendApi.status = 529
        self.assertEqual(self.ask(), "")
        self.assertEqual(self.usage()[0], 0)

    def test_wrong_form(self):
        PretendApi.reply = ["what"]
        self.assertEqual(self.ask(), "")

    def test_long_text_is_cut(self):
        self.assertLessEqual(len(ai.plain("word " * 100, 210)), 213)

    def test_never_denies_to_be_a_program(self):
        for say in (
            "I'm not a program, Robin, I'm Mirelle.",
            "I am one of this world, so no bot here.",
            "Trust me, I'm a real person!",
        ):
            self.assertEqual(ai.honest(say), ai.HONEST)
        for say in (
            "I am played by a program and not by a person.",
            "No, the crabs are not that bad.",
            "I'm not sure. Ask the smith about his machine!",
        ):
            self.assertEqual(ai.honest(say), say)

    def test_long_text_ends_with_a_whole_sentence(self):
        text = "Please tell somebody you trust. " * 10
        self.assertEqual(
            ai.plain(text, 100), " ".join(["Please tell somebody you trust."] * 3)
        )


if __name__ == "__main__":
    unittest.main()
