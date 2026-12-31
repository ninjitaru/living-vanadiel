#!/usr/bin/env python3
"""Writes scripts/globals/adventurers/gear_sources.lua: every known way to get each piece of equipment.

Reads monster drops, shop stock, quest rewards and crafting recipes. Run it again after any of those change:

    python3 tools/build_gear_sources.py
"""

import re
from collections import defaultdict
from pathlib import Path

import yaml

ROOT = Path(__file__).resolve().parent.parent
OUTPUT = ROOT / "scripts/globals/adventurers/gear_sources.lua"

# Per item, so the file stays small. Drops are sorted by how often they fall.
MAX_DROPS = 3
MAX_SHOPS = 3
MAX_QUESTS = 2

CRAFTS = ["Wood", "Smith", "Gold", "Cloth", "Leather", "Bone", "Alchemy", "Cook"]


def read(path):
    return (ROOT / path).read_text(encoding="utf-8", errors="replace")


def read_enum(path):
    return {name: int(value) for name, value in re.findall(r"^\s+(\w+)\s*=\s*(\d+)", read(path), re.M)}


def rows(path, table):
    """The values of every INSERT in a dump, as raw strings."""
    for line in read(path).splitlines():
        match = re.match(rf"INSERT INTO `{table}` VALUES \((.*)\);", line)
        if match:
            yield [value.strip("'") for value in re.findall(r"'(?:[^'\\]|\\.)*'|[^,]+", match.group(1))]


def lua_string(text):
    return "'" + text.replace("\\", "\\\\").replace("'", "\\'") + "'"


def number(value):
    return f"{value:.1f}".rstrip("0").rstrip(".")


def zone_name(folder):
    return folder.lower().replace("-", "_").replace("[", "").replace("]", "")


class Sources:
    def __init__(self):
        self.zones = {name.lower(): value for name, value in read_enum("scripts/enum/zone.codegen.lua").items()}
        self.items = read_enum("scripts/enum/item.lua")
        self.gear = {int(row[0]) for row in rows("sql/item_equipment.sql", "item_equipment")}
        self.names = {}
        for row in rows("sql/item_basic.sql", "item_basic"):
            if int(row[0]) in self.gear:
                self.names[row[2]] = int(row[0])

        self.rates = {
            name: int(value) / 10
            for name, value in re.findall(r"^  (\w+):\s+(\d+)", read("data/enums/drop_rate.yaml"), re.M)
        }
        self.npcs = {}
        self.found = defaultdict(lambda: defaultdict(list))

    def npc_position(self, zone, name):
        if zone not in self.npcs:
            path = ROOT / "data/zones" / zone / "npcs.yaml"
            entries = {}
            if path.exists():
                data = yaml.load(path.read_text(encoding="utf-8"), Loader=yaml.CSafeLoader) or {}
                for npc in (data.get("npcs") or {}).values():
                    if npc.get("script") and npc.get("at"):
                        entries.setdefault(npc["script"], npc["at"])
            self.npcs[zone] = entries
        return self.npcs[zone].get(name)

    def rate(self, chance):
        if isinstance(chance, str):
            return self.rates[chance]
        return float(chance or 0)

    def drops_of(self, template):
        """Yields (item name, chance in percent)."""
        for drop in (template.get("loot") or {}).get("drops") or []:
            chance = self.rate(drop.get("chance"))
            if "item" in drop:
                yield drop["item"], chance
            choices = drop.get("one_of")
            if isinstance(choices, list):
                for item in choices:
                    yield item, chance / len(choices)
            elif isinstance(choices, dict):
                total = sum(choices.values()) or 1
                for item, weight in choices.items():
                    yield item, chance * weight / total

    def read_drops(self):
        for path in sorted((ROOT / "data/zones").glob("*/mobs.yaml")):
            zone_id = self.zones[path.parent.name]
            data = yaml.load(path.read_text(encoding="utf-8"), Loader=yaml.CSafeLoader) or {}
            levels = defaultdict(list)
            scripts = {}
            for spawn in (data.get("spawns") or {}).values():
                # The same rule as the atlas: it must have somewhere to appear
                placed = spawn.get("region") or spawn.get("regions") or spawn.get("at") not in (None, [1.0, 1.0, 1.0])
                if placed and spawn.get("level"):
                    template_name = spawn.get("template") or spawn["script"]
                    levels[template_name].append(spawn["level"])
                    # The name it goes by on a running server
                    scripts.setdefault(template_name, spawn.get("script") or template_name)

            for name, template in (data.get("templates") or {}).items():
                if name not in levels:
                    continue

                spawn_types = (template.get("attributes") or {}).get("spawn", {}).get("type") or []
                if "scripted" in spawn_types:
                    continue

                low = min(level[0] for level in levels[name])
                high = max(level[-1] for level in levels[name])
                notorious = "notorious" in (template.get("type") or [])
                for item, chance in self.drops_of(template):
                    item_id = self.names.get(str(item))
                    if item_id and chance > 0 and high > 0:
                        shown = template.get("display_name") or name
                        self.found[item_id]["drops"].append((notorious, -chance, zone_id, shown, scripts[name], low, high))

    def read_shops(self):
        stock = re.compile(r"\{\s*xi\.item\.(\w+)\s*,\s*(\d+)")
        for path in sorted((ROOT / "scripts/zones").glob("*/npcs/*.lua")):
            text = path.read_text(encoding="utf-8", errors="replace")
            if not re.search(r"xi\.shop\.(general|nation)\(", text):
                continue

            zone = zone_name(path.parent.parent.name)
            position = self.npc_position(zone, path.stem)
            if not position:
                continue

            for item, price in stock.findall(text):
                item_id = self.items.get(item)
                if item_id in self.gear:
                    self.found[item_id]["shops"].append((int(price), self.zones[zone], path.stem, position))

    def read_quests(self):
        quest_ids = {}
        area = None
        for line in read("scripts/globals/quests.lua").splitlines():
            match = re.match(r"^    \[xi\.quest\.area\[xi\.questLog\.(\w+)\]\]", line)
            if match:
                area = match.group(1)
            match = re.match(r"^\s+(\w+)\s*=\s*(\d+)", line)
            if match and area:
                quest_ids[(area, match.group(1))] = int(match.group(2))

        for path in sorted((ROOT / "scripts/quests").glob("**/*.lua")):
            text = path.read_text(encoding="utf-8", errors="replace")
            quest = re.search(r"Quest:new\(xi\.questLog\.(\w+),\s*xi\.quest\.id\.(\w+)\.(\w+)\)", text)
            if not quest:
                continue

            items = set()
            reward = re.search(r"quest\.reward\s*=\s*\{(.*?)^\}", text, re.S | re.M)
            if reward:
                block = re.search(r"\bitem\s*=\s*(\{.*?\}|xi\.item\.\w+)", reward.group(1), re.S)
                if block:
                    items.update(re.findall(r"xi\.item\.(\w+)", block.group(1)))
            for call in re.findall(r"giveItem\(player,\s*(.*?)\)", text, re.S):
                items.update(re.findall(r"xi\.item\.(\w+)", call))

            giver = re.search(r"\[xi\.zone\.(\w+)\]\s*=\s*\{\s*(?:--[^\n]*\s*)*\['(\w+)'\]", text)
            if not giver:
                continue

            key = (quest.group(1), quest.group(3))
            if key not in quest_ids:
                continue

            title = re.search(r"^-- (?!-)(.+?)\s*$", text, re.M).group(1)
            fame = re.search(r"getFameLevel\([^)]*\)\s*>=\s*(\d+)", text)
            level = re.search(r"getMainLvl\(\)\s*>=\s*(\d+)", text)
            wants = []
            for trade in re.findall(r"tradeHas(?:Exactly)?\(trade,\s*(.*?)\)\s*(?:then|and)", text, re.S):
                for item in re.findall(r"xi\.item\.(\w+)", trade):
                    if item in self.items and self.items[item] not in wants:
                        wants.append(self.items[item])

            entry = (
                quest.group(1),
                quest_ids[key],
                title,
                giver.group(2),
                self.zones[giver.group(1).lower()],
                int(fame.group(1)) if fame else 0,
                int(level.group(1)) if level else 0,
                wants[:3],
            )
            for item in sorted(items):
                item_id = self.items.get(item)
                if item_id in self.gear:
                    self.found[item_id]["quests"].append(entry)

    def read_recipes(self):
        for row in rows("sql/synth_recipes.sql", "synth_recipes"):
            if row[1] != "0":
                continue

            skill, craft = max((int(row[3 + index]), craft) for index, craft in enumerate(CRAFTS))
            item_id = int(row[21])
            if item_id in self.gear:
                self.found[item_id]["craft"].append((skill, craft))

    def write(self):
        lines = [
            "-----------------------------------",
            "-- Written by tools/build_gear_sources.py. Do not edit.",
            "-- Every known way to get each piece of equipment.",
            "-----------------------------------",
            "-- drop:  { zone, monster, name in the zone data, lowest level, highest level, chance in percent, notorious }",
            "-- shop:  { price, zone, npc, x, y, z }",
            "-- quest: { quest log, quest id, title, npc, zone, fame needed, level needed, { items to trade } }",
            "-- craft: { craft, skill }",
            "return",
            "{",
        ]
        for item_id in sorted(self.found):
            ways = self.found[item_id]
            parts = []

            drops = []
            for notorious, chance, zone, shown, name, low, high in sorted(ways["drops"])[:MAX_DROPS]:
                drops.append(
                    f"{{ {zone}, {lua_string(shown)}, {lua_string(name)}, {low}, {high}, {number(-chance)}, {str(notorious).lower()} }}"
                )
            if drops:
                parts.append(f"drops = {{ {', '.join(drops)} }}")

            shops = []
            for price, zone, npc, position in sorted(ways["shops"], key=lambda shop: shop[:3])[:MAX_SHOPS]:
                place = ", ".join(number(value) for value in position[:3])
                shops.append(f"{{ {price}, {zone}, {lua_string(npc)}, {place} }}")
            if shops:
                parts.append(f"shops = {{ {', '.join(shops)} }}")

            quests = []
            for log, quest_id, title, npc, zone, fame, level, wants in ways["quests"][:MAX_QUESTS]:
                wanted = "{ " + ", ".join(map(str, wants)) + " }" if wants else "{}"
                quests.append(
                    f"{{ xi.questLog.{log}, {quest_id}, {lua_string(title)}, {lua_string(npc)}, {zone}, {fame}, {level}, {wanted} }}"
                )
            if quests:
                parts.append(f"quests = {{ {', '.join(quests)} }}")

            if ways["craft"]:
                skill, craft = min(ways["craft"])
                parts.append(f"craft = {{ '{craft}', {skill} }}")

            if parts:
                lines.append(f"    [{item_id}] = {{ {', '.join(parts)} }},")

        lines.append("}")
        OUTPUT.parent.mkdir(parents=True, exist_ok=True)
        OUTPUT.write_text("\n".join(lines) + "\n", encoding="ascii")

        counts = {
            way: sum(1 for ways in self.found.values() if ways.get(way))
            for way in ("drops", "shops", "quests", "craft")
        }
        print(f"{len(self.found)} items: {counts}")


def main():
    sources = Sources()
    sources.read_drops()
    sources.read_shops()
    sources.read_quests()
    sources.read_recipes()
    sources.write()


if __name__ == "__main__":
    main()
