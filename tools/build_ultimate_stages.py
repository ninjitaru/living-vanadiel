#!/usr/bin/env python3
"""Writes scripts/globals/adventurers/ultimate_stages.lua: which ultimate weapon grows with its owner for each job, and its stage
for each level. heirlooms.lua uses it for those who own one from the start.

Run it again after item_equipment.sql or the favourites in build_ultimates.py change:

    python3 tools/build_ultimate_stages.py
"""

from collections import defaultdict

import build_chain_bonus as bonus  # pylint: disable=import-error
import build_ultimates as ultimates  # pylint: disable=import-error

OUTPUT = bonus.ROOT / "scripts/globals/adventurers/ultimate_stages.lua"
HIGHEST = 99


def main():
    _, kinds = bonus.read_points()
    job_ids = bonus.enum("scripts/enum/job.codegen.lua")
    skills = bonus.enum("scripts/enum/skill.codegen.lua")

    # { name: { level: item } }. The last one of a level is the best, and the last of them all has item level 119.
    stages = defaultdict(dict)
    for item in sorted(
        bonus.read_items().values(), key=lambda entry: (entry.power, entry.id)
    ):
        if item.name in bonus.ULTIMATE_NAMES:
            stages[item.name][item.level] = item

    grows = {name for name, found in stages.items() if min(found) < HIGHEST}
    chosen = {}
    for job, favourites in ultimates.FAVOURITES.items():
        names = [name for name in favourites if name in grows]
        if not names:
            # None of the favourites has a stage below the highest level, so any other of the kind they are best with
            factors = kinds[job][1]
            usable = {
                skills[name]
                for name, factor in factors.items()
                if factor == max(factors.values())
            }
            names = sorted(
                name
                for name in grows
                if stages[name][HIGHEST].suits(job_ids[job])
                and stages[name][HIGHEST].skill in usable
            )

        chosen[job] = names

    lines = [
        "-----------------------------------",
        "-- Written by tools/build_ultimate_stages.py. Do not edit.",
        "-- growing: [job] = the last stage of weapons that have earlier ones. stages: [last stage] = { { level, item } }",
        "-----------------------------------",
        "return",
        "{",
        "    growing =",
        "    {",
    ]
    for job, names in chosen.items():
        if names:
            ids = ", ".join(str(stages[name][HIGHEST].id) for name in names)
            lines.append(f"        [xi.job.{job}] = {{ {ids} }}, -- {', '.join(names)}")

    lines += ["    },", "", "    stages =", "    {"]
    for name in sorted({name for names in chosen.values() for name in names}):
        steps = ", ".join(
            f"{{ {level}, {item.id} }}" for level, item in sorted(stages[name].items())
        )
        lines.append(f"        [{stages[name][HIGHEST].id}] = {{ {steps} }}, -- {name}")

    lines += ["    },", "}", ""]
    OUTPUT.write_text("\n".join(lines), encoding="utf-8", newline="\n")


if __name__ == "__main__":
    main()
