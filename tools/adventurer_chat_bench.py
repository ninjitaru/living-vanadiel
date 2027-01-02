"""
Plays talks with adventurers through the real server code and writes down what they answer, so that somebody can judge it.

    python tools/adventurer_chat_bench.py talks.json out.json          # only their written lines, costs nothing
    python tools/adventurer_chat_bench.py talks.json out.json --ai     # with the real AI, costs tokens

talks.json: [{"id": "A01", "where": "party" or "tell", "lines": ["what the player says", ...]}, ...]
With "job": "THF", "level": 25 and "zone": "BASTOK_MARKETS" the player is that.
Give --databases a list of test databases to run several at once. Never use the one of a real server.
"""

import argparse
import concurrent.futures
import glob
import json
import os
import re
import subprocess
import tempfile
import threading
import time

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
REPLY_TOKENS = 200


class Counter:
    """Stands in for the budget, so that tests do not use up the day of a real server. It has a limit of its own."""

    def __init__(self, limit):
        self.limit = limit
        self.read = self.written = self.calls = self.stopped = 0
        self.lock = threading.Lock()

    def left(self):
        with self.lock:
            return self.limit - self.read - self.written

    def add(self, _kind, calls=0, tokens_in=0, tokens_out=0, stopped=0):
        with self.lock:
            self.calls += calls
            self.read += tokens_in
            self.written += tokens_out
            self.stopped += stopped


def answer_all(folder, budget, model, done):
    """Plays the part of adventurer_ai.py, with files instead of a table."""
    import anthropic  # pylint: disable=import-error,import-outside-toplevel
    import adventurer_ai as ai  # pylint: disable=import-error,import-outside-toplevel

    client = anthropic.Anthropic(max_retries=0, timeout=15)
    seen = set()

    def one(path):
        with open(path, encoding="utf-8", errors="replace") as file:
            scene = re.sub(
                r"\bT\d{6,}", "Robin", file.read()
            )  # Test players have no real name
        reply = ai.answer(client, budget, model, REPLY_TOKENS, "party", scene)
        target = path[:-4] + ".answer"
        with open(target + ".part", "w", encoding="ascii", newline="") as file:
            file.write(reply)
        os.replace(target + ".part", target)

    with concurrent.futures.ThreadPoolExecutor(8) as pool:
        while not done.is_set():
            for path in glob.glob(os.path.join(folder, "*.ask")):
                if path not in seen:
                    seen.add(path)
                    pool.submit(one, path)
            time.sleep(0.05)


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("talks")
    parser.add_argument("out")
    parser.add_argument("--ai", action="store_true")
    parser.add_argument("--model", default="claude-haiku-5-5")
    parser.add_argument(
        "--limit", type=int, default=500000, help="tokens for all of it"
    )
    parser.add_argument("--databases", default="xidb_test")
    args = parser.parse_args()

    with open(args.talks, encoding="utf-8") as file:
        talks = json.load(file)

    databases = args.databases.split(",")
    with tempfile.TemporaryDirectory() as folder:
        folder = folder.replace("\\", "/")
        with open(folder + "/talks.txt", "w", encoding="ascii", newline="\n") as file:
            for talk in talks:
                for line in talk["lines"]:
                    player = f"{talk.get('job', '-')} {talk.get('level', '-')} {talk.get('zone', '-')}"
                    file.write(f"{talk['id']}\t{talk['where']}\t{player}\t{line}\n")

        budget, done = Counter(args.limit), threading.Event()
        helper = threading.Thread(
            target=answer_all, args=(folder, budget, args.model, done)
        )
        if args.ai:
            helper.start()

        runs = []
        for number, database in enumerate(databases, 1):
            env = dict(
                os.environ,
                XI_NETWORK_SQL_DATABASE=database,
                XI_RUN_BENCHMARKS="1",
                XI_CHAT_DIR=folder,
                XI_CHAT_PART=f"{number}/{len(databases)}",
                XI_CHAT_AI="1" if args.ai else "0",
            )
            program = os.path.join(
                ROOT, "xi_test.exe" if os.name == "nt" else "xi_test"
            )
            command = [
                program,
                "--keep-going",
                "--seed",
                "7",
                "--log",
                f"log/chat-bench-{number}.log",
                "--file",
                "adventurer_chat",
            ]
            runs.append(
                subprocess.Popen(
                    command,
                    cwd=ROOT,
                    env=env,
                    stdout=subprocess.PIPE,
                    stderr=subprocess.STDOUT,
                )
            )

        with concurrent.futures.ThreadPoolExecutor(len(runs)) as pool:
            outputs = list(
                pool.map(
                    lambda run: run.communicate()[0].decode("utf-8", "replace"), runs
                )
            )
        done.set()
        if args.ai:
            helper.join()

        for run, text in zip(runs, outputs):
            if run.returncode:
                print(text[-3000:])

        result = []
        for talk in talks:
            path = f"{folder}/{talk['id']}.said"
            if not os.path.exists(path):
                print(f"{talk['id']} has no answers")
                continue
            with open(path, encoding="utf-8", errors="replace") as file:
                for row in file.read().splitlines():
                    parts = row.split("\t")
                    keys = (
                        "talk",
                        "number",
                        "who",
                        "source",
                        "raw",
                        "topic",
                        "player",
                        "answer",
                    )
                    about = {
                        key: talk[key]
                        for key in ("where", "job", "level", "zone")
                        if key in talk
                    }
                    result.append(dict(zip(keys, parts), **about))

    with open(args.out, "w", encoding="utf-8") as file:
        json.dump(result, file, indent=1)
    asked = sum(1 for row in result if row["source"] == "ai")
    print(
        f"{len(result)} answers, {asked} went to the AI. {budget.calls} calls, {budget.read} tokens read, {budget.written} written."
    )


if __name__ == "__main__":
    main()
