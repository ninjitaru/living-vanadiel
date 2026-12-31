#!/usr/bin/env python3
"""Writes scripts/globals/adventurers/walks.lua: how far each exit of a zone is from each way in, on foot.

Some exits cannot be reached from every way in, which the zone data does not say. This needs the navmeshes and a
finished build. Run it again after zone lines or navmeshes change:

    python3 tools/build_walks.py
"""

import re
import subprocess
import tempfile
from collections import defaultdict
from pathlib import Path

import yaml

ROOT = Path(__file__).resolve().parent.parent
OUTPUT = ROOT / "scripts/globals/adventurers/walks.lua"


def plain(name):
    return re.sub(r"[^a-z0-9]", "", name.lower())


def build_tool(folder):
    headers = next((ROOT / ".cpm-cache/recastnavigation").glob("*/Detour/Include"))
    library = next((ROOT / "build/_deps/recastnavigation-build/Detour").glob("*/libDetour.a"))
    tool = Path(folder) / "measure_walks"
    source = ROOT / "tools/measure_walks.cpp"
    subprocess.run(["g++", "-std=c++20", "-O2", f"-I{headers}", source, library, "-o", tool], check=True)
    return tool


def read_zones():
    """Per zone folder: its exits, and the places where other zones let people in."""
    exits = {}
    arrivals = defaultdict(list)
    for path in sorted((ROOT / "data/zones").glob("*/zone.yaml")):
        zone = path.parent.name
        lines = yaml.safe_load(path.read_text(encoding="utf-8")).get("zonelines") or {}
        exits[zone] = {name: line for name, line in lines.items() if line["to"] != zone}
        for line in exits[zone].values():
            spot = tuple(round(value, 1) for value in line["at"][:3])
            if spot not in arrivals[line["to"]]:
                arrivals[line["to"]].append(spot)

    return exits, arrivals


def main():
    enum = (ROOT / "scripts/enum/zone.codegen.lua").read_text(encoding="utf-8")
    ids = {plain(name): int(value) for name, value in re.findall(r"^\s+(\w+)\s*=\s*(\d+)", enum, re.M)}
    meshes = {plain(path.stem): path for path in (ROOT / "navmeshes").glob("*.nav")}
    exits, arrivals = read_zones()

    zones = [zone for zone in exits if exits[zone] and arrivals[zone]]
    request = []
    for zone in zones:
        mesh = meshes.get(plain(zone), "missing")
        request.append(f"zone {mesh} {len(arrivals[zone])} {len(exits[zone])}")
        request += [" ".join(map(str, spot)) for spot in arrivals[zone]]
        request += [" ".join(map(str, line["from"])) for line in exits[zone].values()]

    with tempfile.TemporaryDirectory() as folder:
        answer = subprocess.run([build_tool(folder)], input="\n".join(request), text=True, stdout=subprocess.PIPE, check=True)

    # When nothing reaches an exit except the way in right next to it, the navmesh misses a door or a lift there
    def fill_gaps(rows):
        for column in range(len(rows[0])):
            if all(row[column] < 30 for row in rows):
                for row in rows:
                    if row[column] == -1:
                        row[column] = -2

        return rows

    answers = iter(answer.stdout.splitlines())
    results = {zone: fill_gaps([[int(value) for value in next(answers).split()] for _ in arrivals[zone]]) for zone in zones}

    text = [
        "-----------------------------------",
        "-- Yalms on foot from each way into a zone to each exit. -1 if there is no way, -2 if unknown.",
        "-- Written by tools/build_walks.py. Do not edit it by hand.",
        "-- [zone] = { { x, y, z, { [exit] = yalms } } }",
        "-----------------------------------",
        "return",
        "{",
    ]
    blocked = 0
    unknown = 0
    unknown_zones = set()
    for zone in sorted(zones, key=lambda name: ids[plain(name)]):
        text += [f"    [{ids[plain(zone)]}] = -- {zone}", "    {"]
        for spot, row in zip(arrivals[zone], results[zone]):
            yalms = []
            for name, value in zip(exits[zone], row):
                yalms.append(f"[{int.from_bytes(name.encode(), 'little')}] = {value}")
                blocked += value == -1
                unknown += value == -2
                if value == -2:
                    unknown_zones.add(zone)

            text.append(f"        {{ {spot[0]}, {spot[1]}, {spot[2]}, {{ {', '.join(yalms)} }} }},")
        text.append("    },")

    text += ["}", ""]
    OUTPUT.write_text("\n".join(text), encoding="utf-8")
    print(f"{len(zones)} zones, {blocked} walks blocked, {unknown} unknown: {sorted(unknown_zones)}")


if __name__ == "__main__":
    main()
