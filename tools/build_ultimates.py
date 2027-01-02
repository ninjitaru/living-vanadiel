#!/usr/bin/env python3
"""Writes scripts/globals/adventurers/ultimates.lua: the ultimate weapons for each job, and how far somebody can take them on
this server. A step counts when what it needs exists here: a trial that can go up, and a monster, shop, craft or NPC for
everything that has to be handed in.

Run it again after magian_data.lua, gear_sources.lua, the relic NPCs or the drops change:

    python3 tools/build_ultimates.py
"""

import re
from functools import cache
from pathlib import Path

import build_chain_bonus as bonus  # pylint: disable=import-error

ROOT = bonus.ROOT
OUTPUT = ROOT / "scripts/globals/adventurers/ultimates.lua"

# What players mostly name first for each job, as a starting point. This is an opinion and no result of this server.
FAVOURITES = {
    "WAR": ["chango", "laphria"],
    "MNK": ["verethragna", "godhands"],
    "WHM": ["yagrush"],
    "BLM": ["laevateinn"],
    "RDM": ["murgleis", "excalibur"],
    "THF": ["twashtar", "vajra"],
    "PLD": ["burtgang"],
    "DRK": ["caladbolg", "foenaria"],
    "BST": ["aymur", "farsha"],
    "BRD": ["carnwenhan"],
    "RNG": ["fomalhaut", "annihilator"],
    "SAM": ["masamune", "dojikiri_yasutsuna"],
    "NIN": ["heishi_shorinken", "kannagi"],
    "DRG": ["trishula", "gungnir"],
    "SMN": ["nirvana"],
    "BLU": ["tizona", "almace"],
    "COR": ["death_penalty", "fomalhaut"],
    "PUP": ["kenkonken", "verethragna"],
    "DNC": ["terpsichore", "twashtar"],
    "SCH": ["tupsimati"],
    "GEO": ["idris"],
    "RUN": ["epeolatry", "lionheart"],
}

# Nobody gathers more of one thing than this. It leaves out 1,500 plates of heavy metal.
MOST = 300


def read_trials(ids):
    """{ id: { needs, gives, before, trade, count, isCounted } } from magian_data.lua."""
    text = re.sub(r"--[^\n]*", "", bonus.read(ROOT / "scripts/globals/magian_data.lua"))
    counted = set()
    for path in (ROOT / "scripts/zones").glob("*/mobs/*.lua"):
        for group in re.findall(
            r"magian\.onMobDeath\([^{)]*set\{([^}]*)\}", bonus.read(path)
        ):
            counted |= {int(number) for number in re.findall(r"\d+", group)}

    def item(body, field):
        match = re.search(
            rf"{field}\s*=\s*\{{.*?itemId\s*=\s*xi\.item\.(\w+)", body, re.S
        )
        return ids[match.group(1)] if match else None

    trials = {}
    for number, body in re.findall(
        r"^    \[(\d+)\] =\s*\{(.*?)^    \},", text, re.S | re.M
    ):
        trade = re.search(r"tradeItem\s*=\s*xi\.item\.(\w+)", body)
        trials[int(number)] = {
            "needs": item(body, "requiredItem"),
            "gives": item(body, "rewardItem"),
            "before": int(re.search(r"previousTrial\s*=\s*(\d+)", body).group(1)),
            "trade": ids[trade.group(1)] if trade else None,
            "count": int(re.search(r"numRequired\s*=\s*(\d+)", body).group(1)),
            "isCounted": int(number) in counted
            or "defeatMob = true" in body
            or "useWeaponskill" in body,
        }

    return trials


def read_drops(ids):
    found = set()
    for path in (ROOT / "data/zones").glob("*/mobs.yaml"):
        for names in re.findall(
            r"^\s*(?:- )?(?:item:|one_of: \[)\s*([^\]\n]+)", bonus.read(path), re.M
        ):
            names = [
                re.sub(r"\W", "_", name.strip().strip("\"'")).upper()
                for name in names.split(",")
            ]
            found |= {ids[name] for name in names if name in ids}

    return found


def read_relics(ids):
    """{ weapon: (the piece it begins with, [everything to hand in]) } from Switchstix and the places that finish them."""
    text = bonus.read(ROOT / "scripts/zones/Castle_Zvahl_Baileys/npcs/Switchstix.lua")
    stages = {}
    for name, body in re.findall(
        r"^    \[xi\.item\.(\w+)\]\s*=\s*\{(.*?)^    \},", text, re.S | re.M
    ):
        stages[ids[name]] = [
            ids[other] for other in re.findall(r"xi\.item\.(\w+)", body)
        ]

    relics = {}
    for path in (ROOT / "scripts/zones").glob("*/npcs/relic*.lua"):
        script = bonus.read(path)
        last = re.search(r"tradeHas\(trade, \{[^}]*xi\.item\.(\w+) \}", script)
        given = re.search(r"giveItem\(player, \{ xi\.item\.(\w+)", script)
        if last and given:
            # The four stages of a weapon have ids one after the other
            end = ids[last.group(1)]
            parts = range(end - 3, end + 1)
            if all(part in stages for part in parts):
                relics[ids[given.group(1)]] = (
                    parts[0],
                    [need for part in parts for need in stages[part]],
                )

    return relics


def main():
    ids = bonus.enum("scripts/enum/item.lua")
    jobs = bonus.enum("scripts/enum/job.codegen.lua")
    skills = bonus.enum("scripts/enum/skill.codegen.lua")
    wants, kinds = bonus.read_points()
    items = bonus.read_items()
    trials = read_trials(ids)
    relics = read_relics(ids)
    known = {
        int(number)
        for number in re.findall(r"^    \[(\d+)\]", bonus.read(bonus.SOURCES), re.M)
    } | read_drops(ids)
    # The goblins in Dynamis sell some of it and change coins into bigger ones
    known |= {
        ids[name]
        for name in re.findall(
            r"xi\.item\.(\w+)", bonus.read(ROOT / "scripts/globals/dynamis.lua")
        )
    }
    sources = dict(
        re.findall(
            r"^    \[(\d+)\] = \{[^\n]*?drops = \{ \{ (\d+),",
            bonus.read(bonus.SOURCES),
            re.M,
        )
    )
    chest = {
        int(number)
        for number in re.findall(
            r"= (\d+),",
            bonus.read(ROOT / "scripts/zones/RuLude_Gardens/npcs/Splintery_Chest.lua"),
        )
    }

    @cache
    def can_do(number):
        trial = trials[number]
        if trial["trade"]:
            isPossible = trial["trade"] in known and trial["count"] <= MOST
        else:
            isPossible = trial["isCounted"]

        return isPossible and (
            can_do(trial["before"])
            if trial["before"]
            else trial["needs"] in chest or trial["needs"] in begun
        )

    begun = {
        weapon
        for weapon, (first, needs) in relics.items()
        if first in known and all(need in known for need in needs)
    }
    for weapon, (first, needs) in sorted(relics.items()):
        missing = [need for need in [first, *needs] if need not in known]
        if missing:
            print(
                "relic without",
                items[weapon].name,
                [name for name, number in ids.items() if number in missing],
            )

    stages = {}
    for item in items.values():
        if item.name in bonus.ULTIMATE_NAMES:
            stages.setdefault(item.name, []).append(item)

    # The highest stage of each that somebody can get, and what it began with
    reach = {}
    for name, versions in stages.items():
        for item in sorted(versions, key=lambda entry: (entry.power, entry.id)):
            ways = [
                number
                for number, trial in trials.items()
                if trial["gives"] == item.id and can_do(number)
            ]
            if ways:
                number = ways[0]
                while trials[number]["before"]:
                    number = trials[number]["before"]

                start = trials[number]["needs"]
                reach[name] = (
                    item,
                    relics[start][0] if start in relics else start,
                    "relic" if start in relics else "trial",
                )
            elif item.id in begun and name not in reach:
                reach[name] = (item, relics[item.id][0], "relic")

    lines = [
        "-----------------------------------",
        "-- Written by tools/build_ultimates.py. Do not edit.",
        "-- [job] = { best = { last stage of what players name first }, reach = { weapon, level, first piece, 'relic' or 'trial', zone of the first piece } }",
        "-----------------------------------",
        "return",
        "{",
    ]
    for job, favourites in FAVOURITES.items():
        kind, factors = kinds[job]
        rated = []
        for item, start, how in reach.values():
            factor = next(
                (
                    value
                    for name, value in factors.items()
                    if skills[name] == item.skill
                ),
                0,
            )
            if item.suits(jobs[job]) and factor:
                rated.append(
                    (item.power, item.score(wants[kind], 1) * factor, item, start, how)
                )

        for name in favourites:
            assert any(
                item.suits(jobs[job]) for item in stages[name]
            ), f"{name} is not for {job}"

        best = ", ".join(
            str(max(stages[name], key=lambda entry: (entry.power, entry.id)).id)
            for name in favourites
        )
        text = ""
        if rated:
            _, _, item, start, how = max(rated, key=lambda entry: entry[:2])
            zone = f", {sources[str(start)]}" if how == "relic" else ""
            text = f", reach = {{ {item.id}, {item.power}, {start}, '{how}'{zone} }}"

        names = ", ".join(favourites) + (
            f"; {max(rated, key=lambda entry: entry[:2])[2].name}" if rated else ""
        )
        lines.append(
            f"    [xi.job.{job}] = {{ best = {{ {best} }}{text} }}, -- {names}"
        )

    lines.append("}")
    OUTPUT.write_text("\n".join(lines) + "\n", encoding="utf-8")
    for name, (item, start, how) in reach.items():
        print(
            name,
            item.power,
            item.id,
            items[start].name if start in items else start,
            how,
        )


if __name__ == "__main__":
    main()
