#!/usr/bin/env python3
"""Writes scripts/globals/adventurers/learned.lua: when each job learns what, the weapon skills, how dangerous each zone is, and
how the game shortens the names of items.

Reads the data of abilities, traits, spells, weapon skills and monsters. Run it again after any of those change:

    python3 tools/build_learned.py
"""

import re
from collections import defaultdict
from pathlib import Path

import yaml

ROOT = Path(__file__).resolve().parent.parent
OUTPUT = ROOT / "scripts/globals/adventurers/learned.lua"


def load(path):
    return yaml.load((ROOT / path).read_text(encoding="utf-8"), Loader=yaml.CSafeLoader)


def level_of(value):
    """Either a level, or a level with the expansion it came with."""
    if isinstance(value, dict):
        value = value.get("level")
    return value if isinstance(value, int) and 0 < value <= 99 else None


def learned():
    """[name] = { job: level }"""
    found = defaultdict(dict)

    def add(name, job, level):
        level = level_of(level)
        if level:
            found[name.replace("_", " ")][job] = min(
                level, found[name.replace("_", " ")].get(job, 99)
            )

    for job, abilities in load("data/abilities.yaml").items():
        if len(job) == 3 and isinstance(abilities, dict):
            for name, ability in abilities.items():
                if isinstance(ability, dict):
                    add(name, job, ability.get("level"))

    for name, trait in load("data/traits.yaml")["traits"].items():
        for job, ranks in (trait.get("jobs") or {}).items():
            levels = (
                [level_of(level) for level in ranks.values()]
                if isinstance(ranks, dict)
                else [level_of(ranks)]
            )
            if any(levels):
                add(name, job, min(level for level in levels if level))

    for name, spell in load("data/spells.yaml")["spells"].items():
        for job, level in (
            (spell.get("jobs") or {}).items()
            if isinstance(spell.get("jobs"), dict)
            else []
        ):
            add(name, job, level)

    return found


def weapon_skills():
    for group in load("data/weapon_skills.yaml").values():
        if isinstance(group, dict):
            for name, skill in group.items():
                if (
                    isinstance(skill, dict)
                    and skill.get("skillchain")
                    and skill.get("jobs")
                    and skill.get("skill")
                ):
                    yield name, skill


def short_names():
    """(name in the bags of players, item id) where it is not the full name"""
    for line in (ROOT / "sql/item_basic.sql").read_text(encoding="utf-8").splitlines():
        row = re.match(
            r"INSERT INTO `item_basic` VALUES \((\d+),\d+,'([a-z0-9_]+)','([a-z0-9_]+)'",
            line,
        )
        if row and re.sub(r"^[a-z]+_of_", "", row[2]) != re.sub(
            r"^[a-z]+_of_", "", row[3]
        ):
            yield row[3].replace("_", " "), int(row[1])


def dangers():
    """[zone id] = { level of the strongest usual monsters that attack by themselves }"""
    zones = {}
    for line in (
        (ROOT / "scripts/enum/zone.codegen.lua")
        .read_text(encoding="utf-8")
        .splitlines()
    ):
        parts = line.split("=")
        if len(parts) == 2 and parts[1].strip().rstrip(",").isdigit():
            zones[parts[0].strip().lower()] = int(parts[1].strip().rstrip(","))

    for path in sorted((ROOT / "data/zones").glob("*/mobs.yaml")):
        data = (
            yaml.load(path.read_text(encoding="utf-8"), Loader=yaml.CSafeLoader) or {}
        )
        templates = data.get("templates") or {}
        levels = []
        for spawn in (data.get("spawns") or {}).values():
            template = templates.get(spawn.get("template") or spawn.get("script")) or {}
            attributes = template.get("attributes") or {}
            kinds = (attributes.get("spawn") or {}).get("type") or []
            if (
                spawn.get("level")
                and (attributes.get("behaviors") or {}).get("aggressive")
                and not template.get("type")
                and "scripted" not in kinds
                and path.parent.name in zones
            ):
                levels.append(spawn["level"][-1])
        # A few strong ones in a corner do not make a dangerous road
        if len(levels) >= 5:
            levels.sort()
            yield zones[path.parent.name], levels[len(levels) * 3 // 4]


def main():
    lines = [
        "-----------------------------------",
        "-- Written by tools/build_learned.py. Do not edit.",
        "-- levels: when each job learns an ability, a trait or a spell.",
        "-- skills: { name, id, weapon, skill needed, { jobs } } of each weapon skill that can make a skillchain.",
        "-- short: what players call an item, when that is not its full name.",
        "-- danger: the level of most monsters in a zone that attack by themselves.",
        "-----------------------------------",
        "return",
        "{",
        "    levels =",
        "    {",
    ]
    found = learned()
    for name in sorted(found):
        jobs = ", ".join(
            f"{job.upper()} = {level}" for job, level in sorted(found[name].items())
        )
        lines.append(
            f"        ['{name}'] = {{ {jobs} }},".replace(
                "['" + name + "']", "['" + name.replace("'", "\\'") + "']"
            )
        )
    lines += ["    },", "", "    skills =", "    {"]
    count = 0
    for name, skill in sorted(weapon_skills(), key=lambda entry: entry[1]["id"]):
        jobs = ", ".join(f"'{job.upper()}'" for job in skill["jobs"])
        lines.append(
            f"        {{ '{name.replace('_', ' ')}', {skill['id']}, '{skill['skill']}', {skill.get('level') or 0}, {{ {jobs} }} }},"
        )
        count += 1
    lines += ["    },", "", "    short =", "    {"]
    for name, item in short_names():
        lines.append(f"        {{ '{name}', {item} }},")
    lines += ["    },", "", "    danger =", "    {"]
    zones = sorted(dangers())
    for zone, level in zones:
        lines.append(f"        [{zone}] = {level},")
    lines += ["    },", "}"]
    OUTPUT.write_text("\n".join(lines) + "\n", encoding="ascii", newline="\n")
    print(
        f"{len(found)} things to learn, {count} weapon skills, {len(zones)} dangerous zones"
    )


if __name__ == "__main__":
    main()
