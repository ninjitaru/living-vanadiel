#!/usr/bin/env python3
"""Writes scripts/globals/adventurers/gear_sources.lua: every known way to get each piece of equipment, and everything
that recipes, quests and chests ask for. Also writes recipes.lua next to it.

Reads monster drops, shops, guilds, quests, battlefields, chests and recipes. Run it again after any of those change:

    python3 tools/build_gear_sources.py
"""

import re
from collections import defaultdict
from pathlib import Path

import yaml

ROOT = Path(__file__).resolve().parent.parent
OUTPUT = ROOT / "scripts/globals/adventurers/gear_sources.lua"
RECIPES = ROOT / "scripts/globals/adventurers/recipes.lua"

# Per item, so the file stays small. Drops are sorted by how often they fall.
MAX_DROPS = 3
MAX_SHOPS = 3
MAX_QUESTS = 2
MAX_GUILDS = 2
MAX_BATTLES = 2
MAX_CHESTS = 3
MAX_CASKETS = 3

# The sparks shop: the same in every nation. Its pages of equipment are 3 to 10.
SPARKS_SHOPS = [("southern_san_doria", "Rolandienne"), ("bastok_markets", "Isakoth"), ("windurst_woods", "Fhelm_Jobeizat")]
SPARKS_PAGES = range(3, 11)

# What a quest checks for in a trade
TRADE = r"tradeHas(?:Exactly)?\(trade,\s*(.*?)\)\s*(?:then|and)"

CRAFTS = ["Wood", "Smith", "Gold", "Cloth", "Leather", "Bone", "Alchemy", "Cook"]


def quest_title(path, text):
    """The title in the first comment, unless that was copied from another quest's file."""
    title = re.search(r"^-- (?!-)(.+?)\s*$", text, re.M).group(1)
    words = path.stem.replace("_", " ")
    tidy = lambda name: re.sub(r"[^a-z0-9]", "", name.lower())
    if tidy(words) in tidy(title) or tidy(title) in tidy(words):
        return title

    return words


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
        self.recipes = [row for row in rows("sql/synth_recipes.sql", "synth_recipes") if row[1] == "0" and row[2] == "0"]
        self.treasure = read("scripts/globals/treasure.lua")
        # The gear, plus everything that is asked for along the way to it
        self.wanted = set(self.gear)
        for row in self.recipes:
            self.wanted.update(int(value) for value in [row[11], *row[13:22]] if value != "0")
        self.wanted.update(self.items[name] for name in re.findall(r"xi\.item\.(\w+_KEY)\b", self.treasure))
        self.wanted.update(quest_item for quest_item in self.quest_items() if quest_item != 65535)
        self.names = {}
        for row in rows("sql/item_basic.sql", "item_basic"):
            if int(row[0]) in self.wanted:
                self.names[row[2]] = int(row[0])

        self.rates = {
            name: int(value) / 10
            for name, value in re.findall(r"^  (\w+):\s+(\d+)", read("data/enums/drop_rate.yaml"), re.M)
        }
        self.npcs = {}
        self.found = defaultdict(lambda: defaultdict(list))

    def quest_items(self):
        for path in (ROOT / "scripts/quests").glob("**/*.lua"):
            text = path.read_text(encoding="utf-8", errors="replace")
            for trade in re.findall(TRADE, text, re.S):
                for name in re.findall(r"xi\.item\.(\w+)", trade):
                    if name in self.items:
                        yield self.items[name]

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
                if item_id in self.wanted:
                    self.found[item_id]["shops"].append((int(price), self.zones[zone], path.stem, position))

    def read_sparks(self):
        pages = re.findall(r"^    \[(\d+)\] = --[^\n]*\n    \{(.*?)^    \},", read("scripts/globals/sparkshop.lua"), re.S | re.M)
        for page, body in pages:
            if int(page) not in SPARKS_PAGES:
                continue

            for cost, item_id in re.findall(r"cost =\s*(\d+), id =\s*(\d+)", body):
                if int(item_id) in self.gear:
                    for zone, npc in SPARKS_SHOPS:
                        position = self.npc_position(zone, npc)
                        self.found[int(item_id)]["sparks"].append((int(cost), self.zones[zone], npc, position))

    def read_trove(self):
        """Chests of the A.M.A.N. Trove. The chance is for one chest of a Mars Orb."""
        orb = re.search(r"MARS =\n.*?tierWeights\s*=\n(.*?)^        \},", read("scripts/globals/aman_trove.lua"), re.S | re.M).group(1)
        weights = {tier: int(weight) for tier, weight in re.findall(r"tiers\.(\w+),\s*weight =\s*(\d+)", orb)}
        total = sum(weights.values())
        weights["IMPOSSIBLE"] = total * 0.002  # Only a rainbow chest has these: about one of ten chests in one visit of fifty
        loot = read("scripts/globals/aman_trove_loot.lua")
        for tier, body in re.findall(r"^    \[xi\.amanTrove\.tiers\.(\w+)\s*\] =\n    \{(.*?)^    \},", loot, re.S | re.M):
            items = re.findall(r"xi\.item\.(\w+)", body)
            for item in set(items):
                item_id = self.items.get(item)
                if item_id in self.gear and weights.get(tier):
                    self.found[item_id]["trove"].append(weights[tier] / total * items.count(item) / len(items) * 100)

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

            title = quest_title(path, text)
            fame = re.search(r"getFameLevel\([^)]*\)\s*>=\s*(\d+)", text)
            level = re.search(r"getMainLvl\(\)\s*>=\s*(\d+)", text)
            wants = {}
            for trade in re.findall(TRADE, text, re.S):
                for item, count in re.findall(r"xi\.item\.(\w+)(?:\s*,\s*(\d+))?", trade):
                    if item in self.items:
                        wants.setdefault(self.items[item], int(count or 1))

            entry = (
                quest.group(1),
                quest_ids[key],
                title,
                giver.group(2),
                self.zones[giver.group(1).lower()],
                int(fame.group(1)) if fame else 0,
                int(level.group(1)) if level else 0,
                list(wants.items())[:3],
            )
            for item in sorted(items):
                item_id = self.items.get(item)
                if item_id in self.gear:
                    self.found[item_id]["quests"].append(entry)

    def read_guilds(self):
        places = {path.stem: path.parent.parent.name for path in (ROOT / "scripts/zones").glob("*/npcs/*.lua")}
        for shop, body in re.findall(r"^    \['([^']+)'\] =\n    \{(.*?)^    \},", read("scripts/data/guild_shops.lua"), re.S | re.M):
            zone = places.get(shop) and zone_name(places[shop])
            position = zone and self.npc_position(zone, shop)
            if not position:
                continue

            for item, initial, most, price in re.findall(r"id = xi\.item\.(\w+),\s*initial = (\d+),\s*maxStock = (\d+),.*?buyMax = (\d+)", body):
                item_id = self.items.get(item)
                if item_id in self.wanted and int(initial) > 0:
                    # The same sum as calcBuyPrice in guild_shops.lua, for a usual day
                    discount = min(150 * int(initial) // (int(most) * 3 // 4), 100)
                    cost = int(price) * (125 - discount) // 125
                    self.found[item_id]["guilds"].append((cost, self.zones[zone], shop, position))

    def read_battlefields(self):
        for path in sorted((ROOT / "scripts/battlefields").glob("*/*.lua")):
            text = path.read_text(encoding="utf-8", errors="replace")
            zone = re.search(r"zoneId\s*=\s*xi\.zone\.(\w+)", text)
            loot = re.search(r"^content\.loot\s*=\s*\{(.*?)^\}", text, re.S | re.M)
            if not zone or not loot:
                continue

            title = re.search(r"^-- (?!-)(.+?)\s*$", text, re.M).group(1)
            level = re.search(r"levelCap\s*=\s*(\d+)", text)
            party = re.search(r"maxPlayers\s*=\s*(\d+)", text)
            entry = re.search(r"requiredItems\s*=\s*\{\s*xi\.item\.(\w+)", text)
            pass_needed = re.search(r"requiredKeyItems\s*=\s*\{\s*xi\.keyItem\.(\w+)", text)
            chances = defaultdict(float)
            for pool in re.findall(r"^    \{(.*?)^    \}", loot.group(1), re.S | re.M):
                entries = [(item, int(weight)) for item, weight in re.findall(r"itemId\s*=\s*xi\.item\.(\w+),\s*weight\s*=\s*(\d+)", pool)]
                total = sum(weight for _, weight in entries) or 1
                for item, weight in entries:
                    chances[item] = max(chances[item], weight / total * 100)

            for item, chance in chances.items():
                item_id = self.items.get(item)
                if item_id in self.wanted and chance > 0:
                    self.found[item_id]["battles"].append(
                        (
                            -chance,
                            self.zones[zone.group(1).lower()],
                            title,
                            int(level.group(1)) if level else 0,
                            int(party.group(1)) if party else 6,
                            self.items.get(entry.group(1), 0) if entry else 0,
                            pass_needed.group(1) if pass_needed else "",
                        )
                    )

    def read_chests(self):
        keys = {
            zone: [chest, coffer]
            for zone, chest, coffer in re.findall(
                r"\[xi\.zone\.(\w+)\s*\] = \{ (?:xi\.item\.)?(\w+),\s*(?:xi\.item\.)?(\w+)\s*\}",
                self.treasure.split("local keyTable")[1].split("local mapTable")[0],
            )
        }
        loot = self.treasure.split("local lootTable")[1]
        for zone, body in re.findall(r"^    \[xi\.zone\.(\w+)\] =\n    \{(.*?)^    \},", loot, re.S | re.M):
            for kind, items in re.findall(r"\[treasureType\.(\w+)\] =\n\s+\{(.*?)^        \},", body, re.S | re.M):
                entries = [(item, int(weight)) for item, weight in re.findall(r"\{ xi\.item\.(\w+),\s*(\d+)", items)]
                total = sum(weight for _, weight in entries) or 1
                key = self.items.get(keys[zone][kind == "COFFER"], 0)
                for item, weight in entries:
                    item_id = self.items.get(item)
                    if item_id in self.wanted and key and weight:
                        self.found[item_id]["chests"].append((-weight / total * 100, self.zones[zone.lower()], kind.lower(), key))

        # The caskets that monsters leave behind
        for zone, body in re.findall(
            r"^    \[xi\.zone\.(\w+)\] =\n    \{(.*?)^    \},", read("scripts/globals/casket_loot.lua"), re.S | re.M
        ):
            items = re.search(r"^        items =\n\s+\{(.*?)^        \},", body, re.S | re.M)
            entries = re.findall(r"itemId = xi\.item\.(\w+),\s*weight =\s*(\d+)", items.group(1)) if items else []
            total = sum(int(weight) for _, weight in entries) or 1
            for item, weight in entries:
                item_id = self.items.get(item)
                if item_id in self.wanted and int(weight):
                    self.found[item_id]["caskets"].append((-int(weight) / total * 100, self.zones[zone.lower()]))

    def read_recipes(self):
        for row in self.recipes:
            skill, craft = max((int(row[3 + index]), craft) for index, craft in enumerate(CRAFTS))
            item_id = int(row[21])
            # A piece that is only the better version of something else counts too
            for result in {item_id, int(row[22])}:
                if result in self.wanted:
                    self.found[result]["craft"].append((skill, craft))

    def write_recipes(self):
        lines = [
            "-----------------------------------",
            "-- Written by tools/build_gear_sources.py. Do not edit.",
            "-- { item, amount, first better item, craft (1 is woodworking, 8 is cooking), skill, crystal, { ingredients }, content, { [craft] = skill } }",
            "-- The last one lists the other crafts it needs.",
            "-----------------------------------",
            "return",
            "{",
        ]
        for row in sorted(self.recipes, key=lambda recipe: int(recipe[0])):
            skills = [int(value) for value in row[3:11]]
            main = max(range(8), key=lambda index: (skills[index], -index))
            others = ", ".join(f"[{index + 1}] = {skill}" for index, skill in enumerate(skills) if skill and index != main)
            ingredients = ", ".join(value for value in row[13:21] if value != "0")
            content = lua_string(row[30]) if row[30] != "NULL" else "nil"
            tail = f", {{ {others} }}" if others else ""
            if tail or content != "nil":
                tail = f", {content}{tail}"
            lines.append(
                f"    {{ {row[21]}, {row[25]}, {row[22]}, {main + 1}, {skills[main]}, {row[11]}, {{ {ingredients} }}{tail} }},"
            )

        lines.append("}")
        RECIPES.write_text("\n".join(lines) + "\n", encoding="ascii")
        print(f"{len(self.recipes)} recipes")

    def write(self):
        lines = [
            "-----------------------------------",
            "-- Written by tools/build_gear_sources.py. Do not edit.",
            "-- Every known way to get each piece of equipment, and what recipes, quests and chests ask for.",
            "-----------------------------------",
            "-- drop:  { zone, monster, name in the zone data, lowest level, highest level, chance in percent, notorious }",
            "-- shop:  { price, zone, npc, x, y, z }",
            "-- quest: { quest log, quest id, title, npc, zone, fame needed, level needed, { items to trade }, { how many } }",
            "-- guild: like a shop, with the usual price",
            "-- battle: { zone, title, level limit, most players, item to trade, key item, chance in percent }",
            "-- chest: { zone, chest or coffer, key, chance in percent }",
            "-- casket: { zone, chance in percent }, left behind by monsters",
            "-- craft: { craft, skill }",
            "-- sparks: like a shop, with the price in Sparks of Eminence",
            "-- trove: the chance in percent to be in one chest of the A.M.A.N. Trove",
            "return",
            "{",
        ]
        for item_id in sorted(self.found):
            ways = self.found[item_id]
            parts = []

            drops = []
            chosen = sorted(set(ways["drops"]))
            # One that beginners can fight as well
            easy = [drop for drop in chosen if not drop[0] and drop[1] <= -5]
            chosen = chosen[:MAX_DROPS] + sorted(easy, key=lambda drop: (drop[6], drop[1]))[:1]
            for notorious, chance, zone, shown, name, low, high in dict.fromkeys(chosen):
                drops.append(
                    f"{{ {zone}, {lua_string(shown)}, {lua_string(name)}, {low}, {high}, {number(-chance)}, {str(notorious).lower()} }}"
                )
            if drops:
                parts.append(f"drops = {{ {', '.join(drops)} }}")

            shops = []
            for price, zone, npc, position in sorted({shop[1:3]: shop for shop in ways["shops"]}.values(), key=lambda shop: shop[:3])[:MAX_SHOPS]:
                place = ", ".join(number(value) for value in position[:3])
                shops.append(f"{{ {price}, {zone}, {lua_string(npc)}, {place} }}")
            if shops:
                parts.append(f"shops = {{ {', '.join(shops)} }}")

            quests = []
            for log, quest_id, title, npc, zone, fame, level, wants in ways["quests"][:MAX_QUESTS]:
                wanted = "{ " + ", ".join(str(item) for item, _ in wants) + " }" if wants else "{}"
                if any(count > 1 for _, count in wants):
                    wanted += ", { " + ", ".join(str(count) for _, count in wants) + " }"
                quests.append(
                    f"{{ xi.questLog.{log}, {quest_id}, {lua_string(title)}, {lua_string(npc)}, {zone}, {fame}, {level}, {wanted} }}"
                )
            if quests:
                parts.append(f"quests = {{ {', '.join(quests)} }}")

            guilds = []
            for price, zone, npc, position in sorted(ways["guilds"], key=lambda shop: shop[:3])[:MAX_GUILDS]:
                place = ", ".join(number(value) for value in position[:3])
                guilds.append(f"{{ {price}, {zone}, {lua_string(npc)}, {place} }}")
            if guilds:
                parts.append(f"guilds = {{ {', '.join(guilds)} }}")

            battles = []
            for chance, zone, title, level, party, item, key_item in sorted(ways["battles"])[:MAX_BATTLES]:
                key_item = f"xi.keyItem.{key_item}" if key_item else 0
                battles.append(f"{{ {zone}, {lua_string(title)}, {level}, {party}, {item}, {key_item}, {number(-chance)} }}")
            if battles:
                parts.append(f"battles = {{ {', '.join(battles)} }}")

            chests = []
            for chance, zone, kind, key in sorted(ways["chests"])[:MAX_CHESTS]:
                chests.append(f"{{ {zone}, {lua_string(kind)}, {key}, {number(-chance)} }}")
            if chests:
                parts.append(f"chests = {{ {', '.join(chests)} }}")

            caskets = [f"{{ {zone}, {number(-chance)} }}" for chance, zone in sorted(ways["caskets"])[:MAX_CASKETS]]
            if caskets:
                parts.append(f"caskets = {{ {', '.join(caskets)} }}")

            sparks = []
            for price, zone, npc, position in sorted(ways["sparks"], key=lambda shop: shop[:3]):
                place = ", ".join(number(value) for value in position[:3])
                sparks.append(f"{{ {price}, {zone}, {lua_string(npc)}, {place} }}")
            if sparks:
                parts.append(f"sparks = {{ {', '.join(sparks)} }}")

            if ways["trove"]:
                parts.append(f"trove = {sum(ways['trove']):.3f}")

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
            for way in ("drops", "shops", "guilds", "quests", "battles", "chests", "caskets", "sparks", "trove", "craft")
        }
        print(f"{len(self.found)} items: {counts}")


def main():
    sources = Sources()
    sources.read_drops()
    sources.read_shops()
    sources.read_guilds()
    sources.read_quests()
    sources.read_battlefields()
    sources.read_chests()
    sources.read_sparks()
    sources.read_trove()
    sources.read_recipes()
    sources.write()
    sources.write_recipes()


if __name__ == "__main__":
    main()
