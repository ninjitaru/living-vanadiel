# What is not the real game

This fork is for one person, so some things are made up or made easier on purpose. This page lists all of them, so nobody
takes them for how Final Fantasy XI works. "Real" means the official game.

**The rule:** whoever adds something that the official game does not have, or changes a number of it, adds a row here in the
same commit. In data files such a thing also gets the comment `Not in the real game`.

The list was made on 2 January 2027 from everything that differs from LandSandBoat at commit `34a6af0e5e`.

## Monsters and what they drop

| Here | Real | Where, and how to turn it off |
|---|---|---|
| Eleven strong monsters stand in Escha - Ru'Aun and come back after 10 minutes | Players call them with items that cost silt | `ESCHA_HUNT_RESPAWN = 0` in `settings/main.lua` takes away all of this table. Adventurers then stop talking about it |
| Their places, and their HP of 60,000 to 120,000 | Other places and HP | `escha_hunts.lua`, `data/zones/escha_ruaun/mobs.yaml` |
| They give 50 to 150 Domain Points | Domain Points come from Domain Invasion, which this server does not have | `escha_hunts.lua` |
| **Seven rare materials drop from them, see below** | They do not have these | `data/zones/escha_ruaun/mobs.yaml` |

They do drop Eschite Ore in the real game. We only chose the chances, and did not find out whether Kouryu has it there.

| Material | Here from |
|---|---|
| Sealord Skin | Pakecet |
| Staghorn Coral | Genbu |
| Belladonna Sap | Seiryu |
| Scarletite Ingot | Suzaku |
| Ormolu Ingot | Byakko |
| Serica Cloth | Ark Angel MR |
| Penelope's Cloth | Ark Angel EV |
| One of the seven, always | Kouryu |

In the real game they come mostly from Legion, Voidwatch, Provenance and events. On this server they were only in the chests of
the A.M.A.N. Trove, each in about 1 of 75.

The chance is 15%, and 45% with `DROP_RATE_MULTIPLIER = 3.0`.

## Chances and waiting

| Here | Real | Setting |
|---|---|---|
| Everything drops 3 times as often | 1 | `DROP_RATE_MULTIPLIER` in `settings/map.lua` |
| Nothing that can drop is rarer than 10% | No lowest chance | `DROP_RATE_MINIMUM` in `settings/map.lua` |
| A rare monster appears 5 times as often instead of a normal one | 1 | `NM_LOTTERY_CHANCE` in `settings/main.lua` |
| No rare monster stays away for more than 30 minutes | Up to several days | `NM_RESPAWN_MAX` in `settings/map.lua` |

Adventurers tell the true chance, with these settings.

## Dying

| Here | Real | Setting |
|---|---|---|
| You get up where you fell after 10 seconds to 2 minutes, with full HP and MP | You wait for a raise or go back to your home point, and are weak for a while | `REVIVE_IN_PLACE` in `settings/main.lua` |
| No EXP is lost | You lose some | The same |
| You get up away from monsters, or hidden from them | No such help | `REVIVE_PROTECTION` |
| A battle that is an instance does not end when everyone is down | It fails after three minutes | `REVIVE_IN_PLACE` |

## Crafting

| Here | Real | Setting |
|---|---|---|
| A failed craft gives back everything, also the crystal | The crystal is gone, and often some of the rest | `CRAFT_RETURN_MATERIALS` in `settings/map.lua` |
| 1 in 10 crafts is a critical success: five times as many, or equipment with big bonuses | There is none. High quality results are real | `CRAFT_CRITICAL_CHANCE` in `settings/map.lua` |
| Adventurers succeed at least 95 times in 100 | Depends on the skill | `synthutils.cpp` |

## Fighting

| Here | Real | Setting |
|---|---|---|
| The best equipment makes skillchains and magic bursts up to 4.7 times as strong | Only a few items add to them, and much less | `ENABLE_CHAIN_BONUS` in `settings/main.lua` |
| Bars and chat lines show what links and what it adds | The game only shows the result | `ENABLE_SKILLCHAIN_HELP`, or `!chains off` |

How skillchains link, and how much they do without that equipment, is from LandSandBoat. We did not change it.

## Adventurers

They are all made up: the people, what they say, and everything in `scripts/globals/adventurers/`. They use real items, quests,
routes and recipes. These are the rules that they do not share with players:

| Here | Real |
|---|---|
| They change job anywhere, and fight at your level in your party without losing anything | A Mog House for the job, and Level Sync with its limits |
| Some own an ultimate weapon or other equipment of the highest level from the start, by luck. They did not earn it, and there may be no way to get it here. They wear it from level 99, and never give it away. An ultimate weapon grows with them by itself, from its first stage at level 75 or 80. `ADVENTURER_HEIRLOOM_CHANCE` and `ADVENTURER_HEIRLOOM_CHANCE_UNIQUE` in `settings/main.lua`, 0 for none | You earn every piece |
| They lend themselves gear for a job they have nothing for, signed "Borrowed" | You wear what you own |
| While nobody is near they gain levels, gil, merits, Sparks, Domain Points and sometimes armor by the hour | You have to play |
| They offer a shortcut to the zone next to where you want to go | You travel |
| They pass the guild's tests by themselves | You bring the item |
| The women have the clothes they like to show. They did not buy or win them | You show what you own |
| A tell reaches them in any zone, also when they are not in the world | The other one has to be online |

Also made up: their age, family, home and dreams, the folk tales they tell, and that the Tarutaru want no romance. What they say about
the history and the peoples of Vana'diel follows the real story, in our own words.

`ENABLE_ADVENTURERS = false` in `settings/main.lua` removes them.

## Not made up, though it may seem so

- Abjurations, the cursed pieces and who lifts the curse.
- Imperial Tea Leaves from harvesting, the monsters called with an abyssite, and Fafnir called with Honey Wine.
- Freya's Tear from Olla Grande and Kunwu Ore from Ouryu. Durium Ore from the gold chests in Abyssea.
- The A.M.A.N. Trove and the silver vouchers.

These come from LandSandBoat, which tries to copy the real game. Its numbers can still be off.

## Real, but missing here

Legion, Voidwatch, Provenance and Domain Invasion. That is why the materials above had almost no source.
