#!/usr/bin/env python3
"""Writes scripts/globals/adventurers/top_gear.lua: the best equipment in the game, whether or not this server has a way to get
it. Some adventurers own a piece of it from the start, see heirlooms.lua.

Run it again after item_equipment.sql changes:

    python3 tools/build_top_gear.py
"""

import build_chain_bonus as bonus  # pylint: disable=import-error

OUTPUT = bonus.ROOT / "scripts/globals/adventurers/top_gear.lua"
HIGHEST = 99
ITEM_LEVEL = 119


def main():
    # Nothing that takes up other slots too, like a suit with its own trousers: it would push off what they wear there
    equipment = [
        item
        for item in bonus.rows("item_equipment")
        if int(item[2]) == HIGHEST and int(item[9]) == 0
    ]
    found = [item for item in equipment if int(item[3]) >= ITEM_LEVEL]

    # Necklaces, belts, earrings, rings and capes have hardly any of that item level
    covered = {int(item[8]) for item in found if "earring" not in item[1]}
    found += [
        item
        for item in equipment
        if int(item[3]) < ITEM_LEVEL
        and not any(int(item[8]) & slots for slots in covered)
    ]

    # The ultimate weapons are in ultimates.lua, for the main hand only
    ids = sorted(
        int(item[0])
        for item in found
        if item[1].split("_+")[0] not in bonus.ULTIMATE_NAMES
    )
    lines = [
        "-----------------------------------",
        "-- Written by tools/build_top_gear.py. Do not edit.",
        "-- Equipment of level 99 with item level 119, or without one for the slots that have none. No ultimate weapons.",
        "-----------------------------------",
        "return",
        "{",
    ]
    for start in range(0, len(ids), 16):
        lines.append(
            f"    {', '.join(str(number) for number in ids[start:start + 16])},"
        )

    lines += ["}", ""]
    OUTPUT.write_text("\n".join(lines), encoding="utf-8", newline="\n")
    print(f"{len(ids)} pieces")


if __name__ == "__main__":
    main()
