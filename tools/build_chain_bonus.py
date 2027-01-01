#!/usr/bin/env python3
"""Writes scripts/globals/chain_bonus_items.lua: how much each weapon and piece of armor adds to skillchains and magic
bursts. The best weapons of every five levels get one, the best armor a little, and ultimate weapons the most.

What is best comes from the same points the adventurers go by, in scripts/globals/adventurers/gear.lua. Run it again
after items, those points or gear_sources.lua change:

    python3 tools/build_chain_bonus.py
"""

import re
from collections import defaultdict
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
GEAR = ROOT / "scripts/globals/adventurers/gear.lua"
SOURCES = ROOT / "scripts/globals/adventurers/gear_sources.lua"
OUTPUT = ROOT / "scripts/globals/chain_bonus_items.lua"

# Percent for the best weapon: this at level 1 to 5, and this much more with every five levels
FIRST_STEP = 10
EACH_STEP = 6
ARMOR_SHARE = 0.035

# (part of the best score, part of its bonus)
TIERS = [(0.999, 1.0), (0.93, 0.6), (0.87, 0.3)]

# Percent for an ultimate weapon by level. The ones of item level 119 go from the first to the last of these.
ULTIMATE = {75: 150, 80: 165, 85: 180, 90: 195, 95: 210}
ULTIMATE_99 = [230, 250]
ULTIMATE_119 = (260, 290, 370)

ULTIMATE_NAMES = """
spharai mandau excalibur ragnarok guttler bravura apocalypse gungnir kikoku amanomurakumo mjollnir claustrum
yoichinoyumi annihilator
conqueror glanzfaust yagrush laevateinn murgleis vajra burtgang liberator aymur carnwenhan gastraphetes kogarasumaru
nagi ryunohige nirvana tizona death_penalty kenkonken terpsichore tupsimati idris epeolatry
verethragna twashtar almace caladbolg farsha ukonvasara redemption rhongomiant kannagi masamune gambanteinn
hvergelmir gandiva armageddon
godhands aeneas sequence lionheart tri-edge chango anguta trishula heishi_shorinken dojikiri_yasutsuna tishtrya
khatvanga fail-not fomalhaut
varga_purnikawa mpu_gandring caliburnus helheim spalirisos laphria foenaria gae_buide dokoku kusanagi lorg_mor
opashoro pinaka earp
""".split()

RANGED = {"ARCHERY", "MARKSMANSHIP"}
WEAPON_SLOTS = 0b111
SHIELD_SLOT = 1

# Those who cast for magic bursts, and with what
NUKERS = {"BLM", "RDM", "SCH", "GEO", "WHM"}
CAN_BURST = NUKERS | {"NIN", "BLU", "DRK", "SMN", "RUN"}


def read(path):
    return path.read_text(encoding="utf-8", errors="replace")


def enum(name):
    return {key: int(value) for key, value in re.findall(r"^\s+(\w+)\s*=\s*(\d+)", read(ROOT / name), re.M)}


def rows(table):
    for line in read(ROOT / f"sql/{table}.sql").splitlines():
        match = re.match(rf"INSERT INTO `{table}` VALUES \((.*?)\);", line)
        if match:
            yield [value.strip("'") for value in re.findall(r"'(?:[^'\\]|\\.)*'|[^,]+", match.group(1))]


def read_points():
    """{ kind: { mod id: points } } and { job: (kind, { skill name: factor }) } from gear.lua."""
    text = read(GEAR)
    mods = enum("scripts/enum/mod.codegen.lua")
    wants = {}
    block = text[text.index("local wants =") : text.index("local skill = xi.skill")]
    for kind, body in re.findall(r"    (\w+) =\n    \{(.*?)\n    \},", block, re.S):
        wants[kind] = {mods[mod]: float(points) for mod, points in re.findall(r"xi\.mod\.(\w+)\s*\]\s*=\s*(-?[\d.]+)", body)}

    jobs = {}
    for job, kind, body in re.findall(r"\[xi\.job\.(\w+)\] = \{ '(\w+)',\s*[\d.]+,\s*\{(.*?)\} \}", text):
        jobs[job] = (kind, {name: float(factor) for name, factor in re.findall(r"skill\.(\w+)\]\s*=\s*([\d.]+)", body)})

    return wants, jobs


class Item:
    def __init__(self, row):
        self.id = int(row[0])
        self.name = row[1]
        self.level = int(row[2])
        self.power = max(self.level, int(row[3]))
        self.jobs = int(row[4])
        self.slots = int(row[8])
        self.skill = 0
        self.speed = 0.0
        self.mods = {}

    @property
    def step(self):
        return max(self.power - 1, 0) // 5

    def score(self, points, matter=0.0):
        return sum(value * points.get(mod, 0) for mod, value in self.mods.items()) + self.speed * 600 * matter

    def suits(self, job_id):
        return self.jobs >> (job_id - 1) & 1


def read_items():
    items = {int(row[0]): Item(row) for row in rows("item_equipment")}
    for row in rows("item_weapon"):
        item = items.get(int(row[0]))
        if item:
            item.skill = int(row[2])
            damage, delay = int(row[10]), int(row[9])
            # Both fists hit, on top of what bare hands do
            damage = (damage + 3 + item.level / 3) * 2 if item.skill == 1 else damage
            item.speed = damage / delay if delay else 0

    for row in rows("item_mods"):
        item = items.get(int(row[0]))
        if item:
            item.mods[int(row[1])] = item.mods.get(int(row[1]), 0) + int(row[2])

    return items


def rate(found, candidates, obtainable, score, column, share):
    """Gives the best of every five levels their bonus. An item keeps the highest it gets for any job."""
    steps = defaultdict(list)
    for item in candidates:
        steps[item.step].append((score(item), item))

    before = 0
    for step in sorted(steps):
        # Those with no known way to get them only count when they beat everything. They must not push the others out.
        top = max(points for points, _ in steps[step])
        best = max((points for points, item in steps[step] if item.id in obtainable), default=top)
        if best <= 0 or best < before * 0.95:
            continue

        before = max(before, best)
        for points, item in steps[step]:
            goal = best if item.id in obtainable else top
            part = next((part for least, part in TIERS if points >= goal * least), 0)
            bonus = round((FIRST_STEP + EACH_STEP * step) * part * share)
            if bonus > 0:
                found[item.id][column] = max(found[item.id][column], bonus)


def rate_ultimates(found, items, job_ids):
    stages = defaultdict(list)
    for item in items.values():
        if item.name in ULTIMATE_NAMES:
            stages[item.name].append(item)

    missing = set(ULTIMATE_NAMES) - set(stages)
    assert not missing, f"no such weapon: {missing}"
    for versions in stages.values():
        by_power = defaultdict(list)
        for item in sorted(versions, key=lambda entry: entry.id):
            by_power[item.power].append(item)

        for power, group in by_power.items():
            for index, item in enumerate(group):
                if power >= 119:
                    first, before_last, last = ULTIMATE_119
                    part = index / max(len(group) - 2, 1)
                    bonus = last if index == len(group) - 1 else round(first + (before_last - first) * part)
                elif power == 99:
                    bonus = ULTIMATE_99[min(index, 1)]
                else:
                    bonus = ULTIMATE[power]

                casts = any(item.suits(job_ids[job]) for job in CAN_BURST)
                found[item.id] = [bonus, bonus if casts else 0]


def main():
    wants, jobs = read_points()
    job_ids = enum("scripts/enum/job.codegen.lua") if (ROOT / "scripts/enum/job.codegen.lua").exists() else enum("scripts/enum/job.lua")
    skill_file = "scripts/enum/skill.codegen.lua"
    skill_ids = enum(skill_file if (ROOT / skill_file).exists() else "scripts/enum/skill.lua")
    items = read_items()
    obtainable = {int(value) for value in re.findall(r"^    \[(\d+)\]", read(SOURCES), re.M)}
    ordinary = [item for item in items.values() if item.name not in ULTIMATE_NAMES and item.level > 0]
    found = defaultdict(lambda: [0, 0])

    for job, (kind, skills) in jobs.items():
        mine = [item for item in ordinary if item.suits(job_ids[job])]
        for name in skills:
            weapons = [item for item in mine if item.skill == skill_ids[name] and item.slots & WEAPON_SLOTS and item.speed > 0]
            points = wants["archer" if name in RANGED else "fighter"]
            rate(found, weapons, obtainable, lambda item: item.score(points, 1), 0, 1)
            if job in NUKERS:
                # Any weapon will do for a caster. What counts is the magic on it.
                magic = [item for item in weapons if item.score(wants["nuker"]) > 0]
                rate(found, magic, obtainable, lambda item: item.score(wants["nuker"]), 1, 1)

        for slot in range(4, 16):
            armor = [item for item in mine if item.slots >> slot & 1]
            if kind in ("fighter", "tank", "archer"):
                rate(found, armor, obtainable, lambda item: item.score(wants[kind]), 0, ARMOR_SHARE)
            elif job in NUKERS:
                rate(found, armor, obtainable, lambda item: item.score(wants["nuker"]), 1, ARMOR_SHARE)

    rate_ultimates(found, items, job_ids)
    lines = [
        "-----------------------------------",
        "-- Written by tools/build_chain_bonus.py. Do not edit.",
        "-- [item] = { level, percent more skillchain damage, percent more magic burst damage }",
        "-----------------------------------",
        "return",
        "{",
    ]
    for item_id in sorted(found):
        skillchain, burst = found[item_id]
        lines.append(f"    [{item_id}] = {{ {items[item_id].level}, {skillchain}, {burst} }}, -- {items[item_id].name}")

    lines.append("}")
    OUTPUT.write_text("\n".join(lines) + "\n", encoding="utf-8")
    print(f"{len(found)} items")


if __name__ == "__main__":
    main()
