# Next steps

Start here when you continue on another computer. Read [design.md](design.md) for the full idea.

**Keep a record of what we make up.** Everything that the official game does not have is in
[not-the-real-game.md](not-the-real-game.md). Add a row there with every new idea of our own, in the same commit.

## Where things stand

- [x] Study LandSandBoat and similar projects
- [x] Choose the approach: real characters with a pretend connection
- [x] Create this fork and the `living-adventurers` branch
- [x] Build and test milestone 1 on the Mac, without the game (part 2)
- [x] Fight together, go on own errands, travel between zones (part 3)
- [x] Revive in place
- [x] Better gear, fast travel, tips, gifts and farming together (part 4)
- [x] Set up the gaming PC (part 1). The server ran there on 1 January 2027, with an older version
- [ ] Check it in the real game on the PC
- [x] Crafting, quests for gear, spelling mistakes, friends, 150 people (part 5)
- [x] Catching up on time away, and remembering the player
- [x] Find the best number of adventurers
- [x] Quests together, skillchains, level sync and a safer revive (part 6)
- [x] A tank, places for everyone and borrowed gear, so a party wins boss fights (part 7)
- [x] More drops, missions and battlefields together, friendship, and AI chat with a fixed budget (part 8)
- [x] All 22 jobs, support jobs, level 99, merits, sparks gear (part 9)
- [x] Strong monsters in Escha - Ru'Aun, abjurations, Domain Points, the Sahagin Key (part 10)
- [x] General questions: best weapon, where to level, what to do next (see Talking in design.md)
- [x] Chat about anything, 113 women and 37 men, and outfits chosen by looks (part 11)
- [x] Try AI chat with a real account, and judge it (part 11). Nobody has chatted inside the game yet
- [ ] Earn an ultimate weapon of item level 119 with a voucher from Escha (part 12, only planned)
- [x] Some adventurers start with ultimate weapons and equipment (part 13)

## Continue here on the PC

The work stopped on the Mac on 2 January 2027, with everything pushed.

**1. Update.** Stop the server first. Part 11 changed C++, so it needs a new build. In PowerShell, in the `living-vanadiel` folder:

```ps
git pull
py -3 .\tools\build.py
py -3 .\tools\dbtool.py update
```

Part 11 itself changes nothing in the database. The last line is for what came before it, and does no harm when there is nothing to do.
Then start the server as always. Your own `settings/main.lua` keeps its old values: compare it with `settings/default/main.lua`.

**2. Set up AI chat** (part 8, "Set up AI chat"), and choose the limit (part 11, "Still to do"). Most free chat needs it.

**3. Play**, and go through the "Try it in the game" lists. Start with part 11. Nobody has checked any of this in the real game yet.

**4. Build the ultimate weapon voucher** (part 12). Decided on 2 January 2027 and only planned. The adventurers who already own ultimate
gear (part 13) are built.

**Good to know**

- These tests fail now and then, or always, and are no reason to stop:

| Test | Why |
|---|---|
| `roe_resets.lua`, "clears daily records at JST midnight" | Failed in every run on 2 January, also without part 11. Not looked into |
| `pathfind_region_tests.cpp`, line 211 | A random test of LandSandBoat. Run it again |
| `adventurers_chains.lua`, "carry out a long skillchain in a party" | Rare, see part 11 |
| `adventurers_plays.lua`, "as BRD, and put a second monster to sleep" | Once, then passed 4 of 4 times. Maybe the monster resisted |

- The PC could not push to GitHub the last time it tried. Sign in there with your own account before you change code.
- No ultimate weapon can be earned up to item level 119 yet. That is the next thing to build, see part 12.

## Part 1: set up the gaming PC

Use a normal Windows build, not Docker. This project changes C++, and a normal build lets you
rebuild and debug more easily. The game and server also share one PC, so the default `127.0.0.1`
address works for both.

### Install

Follow the Windows section of the [Quick Start Guide](../wiki/Quick-Start-Guide.md):

- [ ] Git for Windows
- [ ] Visual Studio 2026 with "Desktop development with C++"
- [ ] MariaDB 10.11, with UTF8 ticked and your own root password
- [ ] Python 3.14, added to PATH

### Download and build

In PowerShell:

```ps
git clone --recursive -b living-adventurers https://github.com/ninjitaru/living-vanadiel.git
cd living-vanadiel
git remote add upstream https://github.com/LandSandBoat/server.git
git remote set-url --push upstream DISABLED
py -3 -m pip install -r tools/requirements.txt
cp settings/default/* settings/
```

- [ ] Put your MariaDB password in `settings/network.lua`. Never commit this file.
- [ ] Build: `py -3 .\tools\build.py`
- [ ] Create the database: `py -3 .\tools\dbtool.py`
- [ ] Start the server: run `dbtool.py` again and choose `l. Launch Server`

`--recursive` also downloads the map meshes. The map server needs them to start.

If you want commits to hide your email, set the GitHub no-reply address in this folder with
`git config user.email`. GitHub shows yours under Settings, Emails.

### Check that the plain server works

Do this before changing any code:

- [ ] `.\xi_test.exe --keep-going --file 'modules'` passes
- [ ] FFXI is installed and fully updated through PlayOnline
- [ ] `xiloader.exe --server 127.0.0.1` can create an account and log in
- [ ] You can create a character and walk around
- [ ] Typing `gm YourName 4` in the `xi_map` window makes you a GM

## Part 2: milestone 1, one adventurer

Goal: one adventurer logs in, appears in your zone, walks around and accepts a party invite.

The code is in `src/map/adventurers/`. It is core code, not a module, because modules are not built
into `xi_test`.

| Part | Where |
|---|---|
| Login, walking, invites, logout, time used | `src/map/adventurers/adventurers.cpp` |
| Which characters are adventurers | `sql/adventurers.sql` |
| On/off switch and logout delay | `settings/default/main.lua`, "LIVING ADVENTURERS" |
| GM commands | `scripts/commands/addadventurer.lua`, `deladventurer.lua` |
| Tests | `scripts/tests/systems/adventurers.lua` |

### Results on the Mac, December 31, 2026

| Check | Result |
|---|---|
| Adventurer tests | All 9 pass. Four of them fail, as they should, when the code is broken on purpose |
| Standard tests | All 2,100 pass |
| Live server with real timers | Stayed online 154 seconds. The server drops silent players after 60 |
| Logout | Left 90 seconds after the last player, as set for that check |
| Time used, 25 adventurers | About 14 us per zone tick once logged in. Worst tick about 5 ms |

- The time covers our code only, not what the server spends on any extra character.
- The live check took minutes, not the full hour listed below.
- `pathfind: a roam leg never crosses out of its region` failed once in about 20 runs. It uses random
  positions and none of our code. If it fails, run it again.
- `tools/headlessxi` cannot enter a zone as it is. Its login packet lacks a checksum the server
  needs, and it says hello only once, sometimes before the server is ready.

### Try it in the game

- [ ] Adventurers are on by default. If you copied `settings/main.lua` before January 2027, set
  `ENABLE_ADVENTURERS = true` there, then restart `xi_map`
- [ ] Stand somewhere open and type `!addadventurer Somename` (GM level 4). Race 1-8 and job 1-6 can
  follow the name
- [ ] Watch it walk, invite it, then leave the zone and come back after three minutes

`!deladventurer Somename` deletes one that is online.

Milestone 1 is finished when:

- [ ] The adventurer looks like a normal player in the game
- [ ] It walks without jumping or sinking into the ground
- [ ] You can invite it, and it shows correctly in the party list
- [ ] It stays connected for one hour
- [ ] It leaves cleanly, and can come back
- [x] The standard tests still pass

## Part 3: together and apart

What an adventurer does is decided in `scripts/globals/adventurers.lua`, about once a second. The
server picks up changes to that file without a restart. See [design.md](design.md) for the rules.

| Tests in `scripts/tests/systems/` | What they check |
|---|---|
| `adventurers_together.lua` (17) | Personality, following, fighting, levels, jobs, leaving, death |
| `adventurers_travel.lua` (6) | Where monsters are, routes, leaving a city to hunt, travelling unseen |
| `revive_in_place.lua` (11) | Waiting times, getting up away from a crowd or hidden in it, full HP and MP, no EXP loss, adventurers too |

### Try it in the game

- [ ] Revive in place is on by default too. An older `settings/main.lua` needs `REVIVE_IN_PLACE = true`
- [ ] Create one in a city with `!addadventurer Somename` and wait. It should leave to hunt
- [ ] Invite one in the wild and fight. It should join in and level up
- [ ] Stop playing for a few minutes. It should say goodbye and leave
- [ ] Die twice. You should wait 10 seconds, then 20

## Part 4: gear, travel and talking

See [design.md](design.md) for the rules.

| Part | Where |
|---|---|
| What is best, and how to get it | `scripts/globals/adventurers/gear.lua` |
| Ways to travel, and the fastest one | `scripts/globals/adventurers/travel.lua` |
| What they say and understand | `scripts/globals/adventurers/talk.lua` |
| What a question is about, and the facts they explain | `question.lua`, `knowledge.lua`, `howto.lua` |
| Where items come from (generated) | `gear_sources.lua`, by `tools/build_gear_sources.py` |
| What jobs learn, dangerous places (generated) | `learned.lua`, by `tools/build_learned.py` |
| Walking distances (generated) | `walks.lua`, by `tools/build_walks.py` |

Run a generator again when its source data changes, for example after a LandSandBoat update. The
walking one needs `g++`, so use the Docker image.

| Tests in `scripts/tests/systems/` | What they check |
|---|---|
| `adventurers_gear.lua` (7) | Wearing, choosing and buying gear, fastest way, blocked exits |
| `adventurers_talk.lua` (21) | Questions, crafting orders, friends, shortcut, staying together, gift by trade, farming |

### Try it in the game

If you already had a database, run `py -3 .\tools\dbtool.py update` first.

- [ ] Ask one "how do I get to Jeuno?" in say, then in party chat
- [ ] Say "yes" to the shortcut. The party should arrive at the zone line with you
- [ ] Ask "what gear should I upgrade?" and accept the farming offer
- [ ] Accept a gift. A normal trade window should open
- [ ] Watch one in a city. It should walk to a shop and change clothes

## Part 5: a living world

See [design.md](design.md) for the rules.

| Part | Where |
|---|---|
| Who lives there | `scripts/globals/adventurers/people.lua` |
| Friends, and time away | `bonds.lua` |
| Getting things, quests, crafting, orders | `work.lua`, `crafting.lua`, `quest_steps.lua` |
| Spelling mistakes | `words.lua` |
| Recipes (generated) | `recipes.lua`, by `tools/build_gear_sources.py` |

| Tests in `scripts/tests/systems/` | What they check |
|---|---|
| `adventurers_words.lua` (7) | Misspelled places, items, quests and keywords, and small talk |
| `unattended_quests.lua` (24) | Every quest they can do, from start to reward |
| `adventurers_life.lua` (7) | 12 per zone, time away, crafting, notice board, locked doors |
| `crafting/fork_rules.lua` | Ingredients back, critical success |

### How many is best?

Measured with `xi_test` in Docker on the Mac. All of them together use this much of each 400 ms server step:

| Adventurers in the world | Awake near you | Time per step |
|---|---|---|
| 12 | 11 | 0.21 ms |
| 50 | 12 | 0.27 ms |
| 150 | 12 | 0.27 ms |
| 300 | 12 | 0.28 ms |

Only those near you cost anything, about 20 MB of memory and no AI tokens. The total is limited by how
crowded the world should feel, not by speed.

One hour of hunting at level 18 in Valkurm Dunes. One or two runs per size, so read it as a trend:

| Party | EXP per hour | Times the player nearly died |
|---|---|---|
| Alone | 2,500 | 83 |
| 2 | 2,000 | 31 |
| 3 | 8,000 | 1 |
| 4 | 8,100 and 11,800 | 2 and 6 |
| 5 | 8,000 and 12,300 | 1 and 0 |
| 6 (a full party) | 8,900 and 12,300 | 0 and 2 |

### Try it in the game

Run `py -3 .\tools\dbtool.py update` and rebuild first.

- [ ] Walk through a city. More people should appear, up to 12
- [ ] Say "be my freind" to one, go to another zone, then `/tell Name come`
- [ ] Ask one to make something, and trade it the ingredients
- [ ] Invite five. You should get a healer, a fighter and a black mage

### Not done yet

- The other gear quests. They only give advice for those. The important ones are done, see part 8
- Moving on while no player is online at all. They catch up when you meet them

## Part 6: quests and skillchains together

See [design.md](design.md) for the rules.

| Part | Where |
|---|---|
| Quests together | `scripts/globals/adventurers/helping.lua`, `quest_steps.lua` |
| Skillchains and magic bursts | `scripts/globals/adventurers/chains.lua` |
| What is best for the whole fight | `scripts/globals/adventurers/tactics.lua` |
| Equipment that makes them stronger | `scripts/globals/chain_bonus.lua`, `tools/build_chain_bonus.py` |
| Help on the screen, for every player | `scripts/globals/skillchain_help.lua`, `!chains` |
| What a skillchain would become | `src/map/lua/lua_skillchain_info.cpp` |
| A safe place to get up | `src/map/utils/safespot.cpp` |

| Tests in `scripts/tests/systems/` | What they check |
|---|---|
| `together_on_quests.lua` (27) | Every step of every quest as a player, one from start to end, helping each other |
| `adventurers_tactics.lua` (10) | Skillchain, hit at once or cure, depending on how the fight will end |
| `chain_bonus.lua` (6) | 2.7 to 12.7 times with the real damage formula, stages, casters, level, switch |
| `adventurers_chains.lua` (9) | The best order against trying all of them, a long one in a real fight, bursts, teaching |
| `skillchain_help.lua` (6) | The same result as the game, bars, chat lines, mistakes, turning it off |

### Is the planning better?

The same party of six in the same fights, before and after they looked at the whole fight. The player only hits with
their weapon, and nobody wears armor.

| Fight | Won before | Won after | Seconds before | Seconds after |
|---|---|---|---|---|
| Level 50, long | 19 of 83 | 34 of 75 | 362 | 324 |
| Level 75, long | 62 of 154 | 34 of 90 | 317 | 318 |
| Level 75, best weapons | 22 of 48 | 22 of 48 | 297 | 297 |
| Level 75, ultimate weapons | 45 of 48 | 47 of 48 | 164 | 145 |
| Level 50, normal | 36 of 36 | 36 of 36 | 95 | 94 |

Casters fell first in most of the hard ones, because nobody used Provoke. Part 7 is about that.

### Try it in the game

- [ ] An older `settings/main.lua` can get `REVIVE_PROTECTION = 120` and `ENABLE_SKILLCHAIN_HELP = true` and
  `ENABLE_CHAIN_BONUS = true`
- [ ] Type `!chains`. It should list what your equipment adds
- [ ] Use a weapon skill. Bars should show up with a wait, then your next weapon skill and its bonus. Nobody
  has seen how they look yet. `!chains chat` turns them off
- [ ] Team up with one above your level. The party list should show it at your level
- [ ] Keep 1000 TP next to one. It should open and tell you what to use
- [ ] Say "help me with The Seamstress" to one near San d'Oria
- [ ] Fall among aggressive monsters. You should get up somewhere quiet

## Part 7: winning boss fights

See "Who does what in a fight" in [design.md](design.md).

| Part | Where |
|---|---|
| Who takes which job, and who is in front | `scripts/globals/adventurers/roles.lua` |
| Job abilities | `scripts/globals/adventurers/abilities.lua` |
| Everything casters do besides damage and cures | `scripts/globals/adventurers/magic.lua` |
| Borrowed gear | `scripts/globals/adventurers/gear.lua` |
| Where to stand | `keepAway` and `takePlace` in `scripts/globals/adventurers.lua` |
| Tests (7) | `scripts/tests/systems/adventurers_roles.lua` |
| Fights to measure it | `scripts/tests/benchmarks/adventurer_fights.lua`, run by `tools/adventurer_fights.sh` |

One player who only hits, and five adventurers who choose their own jobs. Everyone wears ordinary gear of their level.
The monsters are real ones, 3 to 6 levels above the party, and nobody gets up again during a fight.

| Fights | Before | After |
|---|---|---|
| Normal monsters, 9 kinds | 52 of 54 | 144 of 144 |
| Bosses, the 9 used while improving it | 25 of 54 | 142 of 144 |
| Bosses, 9 others it had never met | 44 of 54 | 132 of 144 |

- **The hard ones.** Bloodtear Baldurf 4 of 16, or 19 of 48 over three rounds, and Waraxe Beak 14 of 16. All others were
  won every time.
- **Giants.** Players used to bring more than one party for these, so they are not in the table. Serket 16 of 16,
  Simurgh 14 of 16, King Vinegarroon 0 of 16.
- **Help with skillchains.** When the player also uses the weapon skills they ask for, the party wins just as often: 278 of
  288 bosses either way, measured just before the last small change. Long fights end about 10 to 20% sooner.
- **Luck.** With 16 fights each, one boss can easily be 10% better or worse than it looks here.

### Try it in the game

- [ ] Invite five at level 30 or above. One should say that it changes jobs, and use Provoke
- [ ] Look where they stand in a fight: one in front, fighters behind, mages away from it
- [ ] Jump down a ledge. They should turn up next to you after about 12 seconds

## Part 8: big stories, friendship and AI chat

See [design.md](design.md) for the rules.

| Part | Checked without the game |
|---|---|
| More drops and rare monsters | `generous_rates`, 5 tests |
| The way through missions and important quests | 199 of 201 played from start to end, see below |
| Leading you through one, and saying what is missing | `adventurers_guide`, 14 tests |
| Battlefields | 16 story battlefields, 4 times each, see below |
| Memories, friendship, writing first, partners | `adventurers_bonds` and `adventurers_talk`, 40 tests |
| AI chat and its budget | `tools/test_adventurer_ai.py`, 11 tests against a pretend AI |

### Do they know the way?

A test player did exactly what the adventurers say, for every mission and quest on their list. The test gives the player the
items and levels a story asks for. It does not check how hard the fights are.

| | |
|---|---|
| Played to the end | 199 of 201 |
| Of those, with one step done by hand, such as a quiz or 35 monsters in a day | 14 |
| Stuck at a battlefield that this test player can not fight | 2: The Celestial Nexus and One to be Feared |

Parties of adventurers won both of those battlefields, see the next table. To play them all again, in about two minutes:
`XI_RUN_BENCHMARKS=1 ./xi_test --file together_on_stories`

### Do they win?

One player, who does little, with five adventurers in borrowed gear:

| | Won |
|---|---|
| With the revive of this fork | 64 of 64 |
| When everyone who falls stays down | 55 of 63 |

The hardest without the revive are The Celestial Nexus (0 of 4), Dawn (2 of 4) and the one in Quicksand Caves (2 of 4).

This also found a crash of the original server: it could go down after the last battle of Dawn, when somebody had left. That is
fixed here, in `src/map/zone_entities.cpp`.

### Set up AI chat

Optional. Without it they use their written lines. It costs money: at most 2.5 US cents a day at the prices of January 2027, with the limits in
`settings/main.lua`.

1. `py -3 -m pip install -r tools\requirements-ai.txt`
2. Install the `ant` program from `https://github.com/anthropics/anthropic-cli/releases`, then run `ant auth login`. It needs a
   Claude Console account with credit, which is separate from a claude.ai plan. Setting `ANTHROPIC_API_KEY` works too. Never put a
   key into a file of this project: it is public. If Claude Code says that its own `/login` is expiring or has ended, run `/login`
   before going on, or it can switch to this sign-in without asking, and bill your Console account for it.
3. Start the server, then `py -3 tools\adventurer_ai.py` in a second window.
4. Say something unusual to an adventurer, then type `!aibudget`.

### Try it in the game

- [ ] Run `py -3 .\tools\dbtool.py update` once. It adds the tables for memories and chat
- [ ] An older `settings/main.lua` or `settings/map.lua` keeps its old values. Copy the new ones from `settings/default`:
      `NM_LOTTERY_CHANCE`, `ADVENTURER_FIRST_WORDS`, `ADVENTURER_AI_...`, `DROP_RATE_MULTIPLIER`, `DROP_RATE_MINIMUM` and
      `NM_RESPAWN_MAX`
- [ ] Ask "what is my next mission?" and let one lead you
- [ ] Sign up for a battlefield with a party. They should come in with you
- [ ] Ask "do you remember when we met?" the next day
- [ ] Become friends, log out for a day, and see who writes first
- [ ] Count drops for an evening. Too many? Lower `DROP_RATE_MULTIPLIER`

## Part 9: all jobs, and the highest level

| Part | Where |
|---|---|
| Who takes which place, support jobs | `scripts/globals/adventurers/roles.lua` |
| What each job does in a fight | `plays.lua` and `pets.lua` next to it |
| Merit and job points, sparks | `growth.lua` |
| Whom to fight first in a battlefield, and when to wait | `arena.lua` |
| Food, ammunition, tools | `supplies.lua` |
| Tests | `adventurers_plays` (22), `adventurers_roles` (10), `adventurers_growth` (3), `adventurers_arena` (4) |

### Do they win?

One player who only hits, and five who choose their own jobs, at least 8 fights of each kind. Nobody gets up again in these:

| Fights | Won |
|---|---|
| Normal monsters at 30, 50, 75 and 99, 16 kinds | 128 of 128 |
| Bosses at 30, 50 and 75, 18 kinds | 136 of 144. 7 of the 8 losses were to Bloodtear Baldurf |
| Bosses at 99 with 50,000 to 100,000 HP, 8 kinds: Fafnir, Nidhogg, Behemoth, King Behemoth, Kirin, Cerberus, Khimaira, Tiamat | 63 of 64 |
| Serket and Simurgh at 75 | 14 of 16 |
| Story battlefields, 12 kinds | 104 of 104 |
| One to be Feared | 7 of 8 |
| The Celestial Nexus | 2 of 8 |
| Dawn | 5 of 8 |
| King Vinegarroon | 0 of 8 |

With the revive of this fork, which is how you play:

| Fights | Won |
|---|---|
| Story battlefields, all 16 kinds | 127 of 128 |
| Waraxe Beak and Simurgh | 24 of 24 |
| Bloodtear Baldurf | 13 of 16 |

- **These replace the numbers of parts 7 and 8.** Until part 9 the clock that monsters look at stood still in these fights, so
  some never landed, changed or used their strongest ability. That was a fault of the benchmark, not of the server.
- **King Vinegarroon** is not for six people of level 75. The kills that players wrote about took 15 or more.
- **Random jobs** work too: 208 of 216 over a similar list, without King Vinegarroon. That was before the clock was right.

### What was wrong on the way

- **Shooting needs a clear view**, hitting does not. Behind a rock a corsair fought on without a single shot. They now look for
  a place from where they see the monster.
- **A roll can not be repeated while it lasts.** Whoever stood too far away had to do without it for five minutes. The corsair
  now goes to the middle of those who fight first.
- **Cut off from a fight.** Someone who can not get to the monster, or not see it, is next to you after 12 seconds.

### What we tried

Community advice was the start, and our own fights decided. Won out of 36, at Waraxe Beak, Bloodtear Baldurf and Simurgh, with
a paladin and a white mage in every party:

| The other three | Won |
|---|---|
| Black mage, red mage, dragoon | 33 |
| Geomancer, red mage, dragoon | 29 |
| Black mage, red mage, dark knight | 27 |
| Bard, red mage, dragoon | 25 |
| Black mage, bard, dragoon | 24 |

- Players recommend two supporters. Here a black mage in place of one of them won more.
- Players recommend scholar as the support job of mages. At 75 that took Simurgh from 6 of 6 to 1 of 6, so it starts at 80.
  Between 80 and 99 it was not compared.
- With 12 fights each, one boss can easily be 15% better or worse than it looks here.

### Gear at the highest level

| Source on this server | What it has |
|---|---|
| Sparks of Eminence, in every nation | 468 pieces for all levels, with full sets of item level 117 |
| A.M.A.N. Trove | 294 pieces, 266 of them item level 119. Luck decides which |
| Domain Points (Zurim in Norg) and abjurations | See part 10 |
| Deeds | Nothing for now. The server has the shop but no way to earn these, so nobody recommends it |

Of 3,280 pieces with item level 119, 442 have a known source. It was 57 before part 9 and 323 before part 10.

### Try it in the game

- [ ] Run `py -3 .\tools\dbtool.py update` once. Adventurers from before choose a job again the next time you log in
- [ ] Build a party from people with unusual jobs, and watch what a bard, corsair, summoner and puppetmaster do
- [ ] At level 99, ask one which gear is best for you
- [ ] In a battlefield, see whether they ask you to stop hitting at the right time

To compare parties yourself, set `XI_FIGHTS_PARTY`, see the top of `scripts/tests/benchmarks/adventurer_fights.lua`.

## Part 10: Escha, abjurations and the Sahagin Key

Code: `escha_hunts.lua` (the monsters), `adventurers/escha.lua` (the way there), `gear.lua`, `work.lua` and `talk.lua` (the
rest), `quest_steps.lua` (the key).

### Strong monsters in Escha - Ru'Aun

On retail, players call these with special items. Here they stand there and come back 10 minutes after they fall. They never
attack first. `ESCHA_HUNT_RESPAWN` in `settings/default/main.lua` changes the wait, and 0 takes them away.

| Monster | HP | Eschite Ore (retail rate) | Domain Points for each player there |
|---|---|---|---|
| Pakecet, the five Ark Angels | 60,000 | 15% | 50 |
| Byakko, Genbu, Seiryu, Suzaku | 80,000 | 10% | 75 |
| Kouryu | 120,000 | always | 150 |

- With `DROP_RATE_MULTIPLIER = 3.0` the first two rates are 45% and 30%.
- **The HP, the points and the places are our own choice.** With the HP the server had, about 8,500, each was dead in 40
  seconds. Only one of the real places can be reached on foot, because the portals between the islands cost silt.
- A player with five adventurers, all level 99, won 66 of 66 fights with the new HP, with the fork's revive on. They took 1.5
  to 5.5 minutes.
- Players get there from Misareaux Coast, through the Undulating Confluence. That coast opens with the Chains of Promathia
  mission "The Mothercrystals". Adventurers know the way, say so if you lack the mission, and come along.

### Abjurations

1. Hunt for the ore and the points.
2. Buy the abjuration from Zurim in Norg, for 400 points.
3. Have the cursed piece made. It takes the ore and an older cursed piece. Crafting skill 91 and up.
4. Trade both to Alphollon C Meriard in Northern San d'Oria.

Ask an adventurer where to get one of these, and they say which parts you lack and offer to hunt with you. They do it for
themselves too. While nobody watches they earn 10 points an hour, and get one piece for each abjuration they can pay for.

**All 110 pieces can be finished.** 50 of them take one to four of seven rare materials that were only in the A.M.A.N. Trove, each
in about 1 chest in 75. On retail most of them come from Legion, Voidwatch and Provenance, which this server does not have. So
here the strong monsters drop them. **That is our own idea**, see [not-the-real-game.md](not-the-real-game.md).

| Material | From | Chance, and with this fork's drop rates |
|---|---|---|
| Sealord Skin | Pakecet | 15%, 45% |
| Staghorn Coral | Genbu | 15%, 45% |
| Belladonna Sap | Seiryu | 15%, 45% |
| Scarletite Ingot | Suzaku | 15%, 45% |
| Ormolu Ingot | Byakko | 15%, 45% |
| Serica Cloth | Ark Angel MR | 15%, 45% |
| Penelope's Cloth | Ark Angel EV | 15%, 45% |
| One of the seven | Kouryu | always |

They hunt for the rarest thing you lack first, because the ore comes along, and lead you to the monster that has it. With
`ESCHA_HUNT_RESPAWN = 0` they never recommend this armor. Zurim's own shop adds another 59 pieces of item level 119.

They also know these materials now, and tell you how to get them, but do not go for them alone:

| Material | Where |
|---|---|
| Imperial Tea Leaves | Harvesting in Bhaflau Thickets and Wajaom Woodlands |
| Ethereal Squama, Muculent Ingot, Befouled Silver | Verthandi, Blobdingnag and Lord Ruthven, called with an abyssite |
| Dragon Scales | Fafnir, called with Honey Wine |
| Kukulkan's Skin | Kukulkan in Abyssea - Konschtat, called with three key items |
| Freya's Tear | Olla Grande in the Shrine of Ru'Avitau. Trade Romaeve Spring Water and beat two others first |
| Kunwu Ore | The battle "Ouryu Cometh". It takes a Cloud Evoker, from the battles in Bearclaw Pinnacle and Boneyard Gully |
| Durium Ore | Gold chests in Abyssea - La Theine and Tahrongi |

`tools/build_gear_sources.py` reads these from the scripts: everything that can be gathered (118 items), and the materials of
monsters that have to be called (128) or wait in a battlefield. It leaves out equipment from those monsters, Abyssea's gathering points, digging and
Einherjar.

### The Sahagin Key

It has no entry in the quest log, so it was missing. They know the steps now, also for a second key, when Hurr the Betrayer may
ask for something else. They tell you about the two doors that need a coin, and that the Norg Shell has to be fished. They know
where 87 things can be fished, but do not fish themselves.

### Try it in the game

- [ ] Ask one at level 99 how to get a piece from an abjuration, say yes, and go to Escha - Ru'Aun together
- [ ] See whether the monsters there look right and leave you alone
- [ ] Ask one how to get a Sahagin Key, and do it together. Check whether they get through the coin doors with you
- [ ] Walk up to a stranger and ask "what should I do now?", "where to level?" and "best weapon for my class?". Ask somebody far
      away the same by tell. See whether the answers help

## Part 11: talk about anything, and dress by looks

How it works is in [design.md](design.md), "Chatting about anything else" and "What they start by themselves".

### How good is the chat?

Another Claude wrote player lines without seeing the answers, and judged them from 0 (misses the point) to 2 (like a person). Each
set was used once.

| | First set | Second set | Third set (last, 153 lines) |
|---|---|---|---|
| Written lines alone, all | 0.92 | 0.99 | 0.95 |
| Lines it is sure about and answers by itself | | | 1.45 (33 lines) |
| Lines it would give to the AI chat, answered without it | | | 0.81 (120 lines) |

**So without AI chat about one in three answers misses the point, and with it about 8 in 10 new lines go to the AI.** How good it is
with AI chat on has not been measured.

- **After somebody says they hurt themselves,** the third set got small talk from the second line on. They now stay serious for the
  next answers, also with AI chat on. This and clearer answers to players under 18 were added after the scores.
- **Writing more lines did not help much with new ones.** People say things in too many ways. Most of the gain came from knowing
  when it is unsure, which is what the AI chat is for.
- **A wrong fact is worse than a vague answer.** One word like "belt" or "story" used to set off gear or quest advice. Now it has to
  be a question for them.
- 28 lines were answered by Claude Haiku 5.5 in place of the real AI chat. They sounded natural. Three weak points are now covered in
  the instructions of `tools/adventurer_ai.py`, but that was not tried again.
- An answer takes about 10 ms on the Mac, and now and then up to 200 ms. If the game stutters when you chat, look at `chatter.find`.

### With the real AI

On 2 January 2027, two other Claudes wrote 299 new lines without seeing the project, and others judged the answers without knowing which
came from the AI. The first set was used to find mistakes, the second only for the score at the end.

| | First set (150), before the changes | Second set (149), after them |
|---|---|---|
| Written lines alone | 0.81 | 0.63 |
| With the AI | 1.37 | 1.33 |
| Free chat that the AI answered itself | 1.50 (109 lines) | 1.66 (103 lines) |
| Questions that the AI gave back to the written lines | 0.54 (13 lines) | 0.17 (18 lines) |

The second set is harder, so compare within a column. These judges are also stricter than those of the first three sets.

- **The AI talked about itself all the time.** In 65 of 109 answers it brought up its father's boat, the fog or a pie, because every question
  tells it its whole life. It is now told that these are only for when somebody asks.
- It ended in the middle of a sentence when it wrote too much, also in the middle of "call a crisis line". Now a sentence is left out.
- It did not know what the written lines had just explained. Now it does.
- After the second score, two things changed that it does not show: an answer to somebody whose mother had died, and that the AI says so plainly when
  somebody wants to know whether a program is talking.
- About 2,100 tokens for each answer, so 500,000 tokens are about 240 answers, for about 6 US cents.

### Questions about the game

On the same day, 200 more lines were written, mostly questions about the game, half of them only for the score. Two Claudes judged the old
and the new answers mixed together, without knowing which was which. From 0 to 2:

| | Before | After |
|---|---|---|
| Questions about the game (59) | 0.64 | 1.17 |
| Small talk (30) | 1.97 | 1.87 |
| All (89) | 1.09 | 1.40 |

- They use the job, the level and the place in the question, also in "what about at 50" and "and from Bastok?": `question.lua`
- They explain 85 things, such as the chocobo license or fame: `howto.lua`. Each was looked up in the scripts of this server, because some are
  different here. `learned.lua` says who learns what at which level (generated by `tools/build_learned.py`)
- They name what somebody can really get first, and the better but hard one after it
- They told the chances of drops 3 times too low, because they did not know `DROP_RATE_MULTIPLIER`
- They sent level 10 through places with monsters of level 135. Now they go around, and warn
- After this score, most of the mistakes that the judges found were fixed as well. That is not in the numbers, and needs new lines to measure

To do it again with other lines: `tools/adventurer_chat_bench.py` writes down every answer.

### Still to do

- [ ] Play with AI chat on for an evening
- [ ] Choose the limit. 50,000 tokens a day is only about 40 to 50 answers, so about 50 to 60 lines
      of free chat, and costs at most 2.5 US cents. For long evenings
      try 500,000 a day and 10,000,000 in 30 days: at most 25 cents a day, and 5 US dollars in 30 days. It is
      `ADVENTURER_AI_DAILY_TOKENS` and `ADVENTURER_AI_MONTHLY_TOKENS` in `settings/main.lua`
- [x] Judge it again with AI chat on, with new player lines. See "With the real AI" above. Both sets are used up now
- [x] Better answers about the game. See "Questions about the game" above
- [ ] What they still do not know: arrows and bolts for a level, which monsters can be charmed where, the coffers for artifact armor, and how long
      a monster with a name takes to come back
- [ ] `adventurers_chains.lua`, "carry out a long skillchain in a party", fails now and then, with no skillchain at all. Seen 3 times in
      about 65 runs, and not in 21 runs of the version before. The reason is not known

To add lines, edit `chatter_lines.lua` directly. Its first lines explain the signs.

### Try it in the game

- [ ] Say hello to a stranger and just talk: the weather, food, a bad day, a joke. Then ask "why?" and "and you?"
- [ ] Tell one about an exam tomorrow, and see whether they ask the next day
- [ ] Look at the women in Jeuno. Do their outfits look good, and does a fighting one show hers, too?
- [ ] See whether anybody talks too much, or answers when you meant somebody else

## Part 12: earn an ultimate weapon (planned, not built)

**The goal:** you and your adventurers beat the strong monsters in Escha - Ru'Aun, and that earns a voucher for one finished ultimate
weapon of your choice. It works for every job, and alone with adventurers.

### Why it is needed

The weapons are in the game, with their stats. What LandSandBoat lacks is a way to get them: no quest, monster or shop gives one of
item level 119. By playing you get a relic weapon up to level 99, and Verethragna, Almace and Kannagi up to 90. On the real server
all of them can be finished.

### What is there already

| Part | Where | State |
|---|---|---|
| A moogle that takes a voucher for a finished weapon | `scripts/globals/dealer_moogle.lua`, list 62. Dealer Moogles in Port San d'Oria, Port Bastok, Port Windurst and the Chocobo Circuit | Written by LandSandBoat. **Nobody has tried it here** |
| The voucher, Mog Kupon W-RMEA | Item 9879, `xi.item.MOG_KUPON_W_RMEA`. It can not be traded or sold | There, but nothing gives it |
| Eleven strong monsters, Domain Points and seven rare materials | `scripts/globals/escha_hunts.lua`, part 10 | Works in the tests |
| Zurim in Norg, who takes Domain Points | `scripts/zones/Norg/npcs/Zurim.lua` | Works. He takes no trades yet |
| What adventurers say about ultimate weapons | `advice.ultimate` in `adventurers/advice.lua` | Says that nobody here could finish one. This has to change |

**The rule: adventurers never give you ultimate gear. They teach you the way, and earn it together with you.** Decided on 2 January
2027. It counts for part 13 too, and for close friends and partners.

### First, before writing code

- [ ] In the real game, as a GM: `!additem 9879`, trade it to the Dealer Moogle in Port Bastok, and choose a weapon from each group.
      See whether you get the one you chose.

The game client draws that menu, and the list in `dealer_moogle.lua` must have the same order. No test without the game can show
that. Also look what happens when you close the menu and talk to the moogle again: then it goes by the key item, in another way.
If the menu is wrong and can not be put right, skip the moogle, and let Zurim give the weapon itself: you trade him something that
says which one you want.

### How it should work

1. Be level 99, and collect **one of each of the seven rare materials** and **3,000 Domain Points**.
2. Trade the seven materials to Zurim. He takes the points too, and gives the voucher. His shop menu is drawn by the client, so the
   voucher can not be put in there. That is why it is a trade.
3. Trade the voucher to a Dealer Moogle and choose.

**Why this price.** All eleven monsters together give 750 points, so 3,000 are four rounds, or 44 fights. They took a party 1.5 to 5.5
minutes each in the tests, so about 1 to 4 hours of fighting, without the way and the waiting. With this fork's drop rates the seven
materials take about four rounds as well. It is a first guess: put the points in `settings/default/main.lua` as
`ULTIMATE_VOUCHER_POINTS`, and let 0 turn it off. An abjuration costs 400, for comparison.

### Steps

- [ ] `entity.onTrade` for Zurim: check the level, all seven materials, the points and a free place in the bag **before** taking
      anything. Say in plain words what is missing. Take the points only when the voucher was really given
- [ ] The setting, off at 0, and off too when `ESCHA_HUNT_RESPAWN` is 0, because then nobody can get the materials
- [ ] `advice.ultimate`: explain the three steps, what this player still lacks, and offer to hunt together, like for an abjuration
      (`gear.lua` and `work.lua`). `guide.lua` or `words.lua` should know "voucher", "kupon" and "RMEA"
- [ ] Hunting together goes for the material you lack most, and says how many points are left
- [ ] The materials are needed for abjurations as well. An adventurer warns you before it uses or suggests the last one
- [ ] Adventurers can earn one for themselves, for their favourite job, but **only after you have your first one**. They get 10 points
      an hour while nobody watches, so 3,000 would take them about 12 days
- [ ] Rows in [not-the-real-game.md](not-the-real-game.md), **in the same commit**: the trade with Zurim, its price, and that the
      weapons come from a voucher. On the real server they take months of upgrades, and this voucher is a prize of an event
- [ ] Correct "can not" about ultimate weapons in design.md, under Talking
- [ ] Tests: the trade with everything, with one thing missing, with a full bag, and with the setting at 0. The voucher to the moogle
      for one weapon of each group. What an adventurer answers to "how do I get Excalibur?"

**Bosses may become easy with such a weapon, and that is fine.** It is the reward for a long quest in a world for one player. Decided
on 2 January 2027: do not raise their HP and do not lower the bonus because of it.

### To decide when you get there

- Is 3,000 points right? Play one round first, and see how long it really takes.
- Should a second weapon cost the same? The plan says yes.

## Part 13: some adventurers start with ultimate gear (done)

**The goal:** a few people in the world already own an ultimate weapon or the best equipment, even when their level is far too low to
wear it. Others own none. Luck decides.

### The rule

Roll once for **each equipment slot of each adventurer**:

| Who | Chance for each slot |
|---|---|
| The unique ones with a home, `people.special` in `people.lua` (34 people) | 20% |
| Everybody else (116 people) | 2% |

`gear.slots` in `gear.lua` has 15 slots. This is what comes out on average:

| | Unique ones | Everybody else | Together |
|---|---|---|---|
| Ultimate weapons (main hand) | 7 | 2 | about 9 |
| Pieces in all slots | 102, so 3 each | 35 | about 137 |
| People with at least one piece | 33 of 34 | 30 of 116 | about 63 of 150 |

So nearly every unique one owns something, but only one in five of them the weapon. It will be a little less, because not everybody
can use a ranged weapon or something in the second hand. 20 of the 34 live in a city, and 14 in the wild. The plan gives
all 34 the high chance.

**No limit, only luck.** Decided on 2 January 2027. Do not cap how many own something, how many pieces one can have, or how many have
the same weapon. If somebody rolls a full set, or everybody is lucky, that is fine. The numbers above are only what to expect.

### How it should work

- **Main hand:** the last stage of an ultimate weapon for their favourite job, from `best` in `ultimates.lua`. Ranged slot: the same for
  those whose ultimate weapon is a bow or a gun, otherwise the best of item level 119.
- **Other slots:** of item level 119, or level 99 where a slot has none (rings, earrings). Take one of the three best by `gear.score`
  for the favourite job, by chance, so that they do not all look the same. Most of these have no source on this server, which is fine here.
- **They put it on by themselves** when their level allows it. `gear.wearBest` does that already, and `gear.findJunk` does not sell
  gear above their level. In a party at your level they can not wear it either, when you are lower.
- **They know that they have it.** "My grandmother left me Excalibur. I can not even lift it yet!" A story for each, always the same one,
  like the rest of their life in `persona.lua`.

### Steps

- [x] Roll when an adventurer is created, and **once for those in a world that already exists**. Write down that it was done, for example in
      `adventurer_memories` with player 0. Otherwise everybody gets new rolls at every start
- [x] Mark the items with a signature, like `borrowedName` in `gear.lua` does, so that they are known again after a restart
- [x] **Never give them away**, see the rule in part 12. `gear.findGift` offers you what they do not wear if it is better than yours, and
      some of this can be traded. Also keep it out of selling, trades for crafting and `gear.giveBack`
- [x] When you ask for it ("can I have your Excalibur?", "give me your sword"), they say no in a friendly way, and offer to help you earn
      your own: what it takes, what you still lack, and whether to go now. For a weapon that is the hunt of part 12. For a piece with a
      source here it is that way, from `gear.ways`. For a piece without one they say so honestly, and name the best one you can get
- [x] The two slots of a pair never get the same item. No second hand for a two-handed weapon. Roll the main hand first
- [x] They still look for gear of their level until then. `gear.wishes` and `gear.chooseErrand` must not think that the slot is done
- [x] Settings: `ADVENTURER_HEIRLOOM_CHANCE = 2` and `ADVENTURER_HEIRLOOM_CHANCE_UNIQUE = 20` in `settings/default/main.lua`, 0 for none
- [x] `persona.lua` and `chatter.lua`: the story, and an answer to "what is your best weapon?". `advice.ultimate` may say that it owns one
- [x] A row in [not-the-real-game.md](not-the-real-game.md), **in the same commit**: they did not earn these
- [x] Tests: the share over many rolls, only one roll for each person, nothing given away or sold, also not to a partner who asks, worn at level 99 and not at 50, and
      that it is for their favourite job

### How it was built

`heirlooms.lua`, with the list of the best equipment in `top_gear.lua` (from `tools/build_top_gear.py`). Four things are different from the plan:

- What each one owns is in `char_vars`: `Heirlooms` when they had their chance, `Heirloom<slot>` for each piece. So no signature is needed, and
  nothing is trimmed away like in `adventurer_memories`. With both settings at 0 nobody uses up their chance.
- A piece stays **at home** until their level allows it, and then it is in the bag. So it can not be sold or traded by mistake, takes no space,
  and they look for gear of their level as before.
- **An ultimate weapon grows with them** (decided on 3 January 2027). They carry the stage for their level: 75 or 80, 85, 90, 95 and the
  last one at 99. In a party of a lower level it is the stage for that level. The stages are in `ultimate_stages.lua`, from
  `tools/build_ultimate_stages.py`. Only weapons with early stages are given out, so a Warrior gets Bravura, Conqueror or Ukonvasara. Geomancers
  and Rune Fencers have none of those, and wait for level 99. Armor and accessories wait for 99 too.
- Suits that cover several slots are left out. They pushed off what was worn there.

The roll happens the first time somebody comes into the world. Asked for an ultimate weapon, they tell what `advice.ultimate` knows until the
hunt of part 12 is there.

`XI_FIGHTS_HEIRLOOMS=20 tools/adventurer_fights.sh king` measures fights with it.

**With part 12:** these people have theirs from the start. Everybody else still waits until you have your first voucher.

## Testing without the game

`xi_test` contains a full map server and can create several pretend players. No game client is
needed. It can already:

- place players in a zone, move them, and move time forward
- send and accept party invites
- talk to NPCs, finish events, and check quests, items and key items
- fight and defeat monsters
- show the packets a real client would have received

| What | Without the game? |
|---|---|
| Log in, stay connected, log out | Yes |
| Party invites | Yes |
| Walking and positions | Yes, as numbers. A small script could draw them on a map |
| Quests, items and levels | Yes |
| Catching up on time away | Yes, by moving time forward |
| Nearby chat and keywords | Yes |
| Questions to adventurers in say and party chat | Yes |
| Private messages and party chat between players | No. They go through `xi_world`, which `xi_test` does not process |
| How it looks, moves and animates | No. Needs the real game |
| Whether the real client allows the invite | No. Needs the real game |

There is also a small Python client, `tools/headlessxi/hxiclient.py`. It reaches the login server
but not a zone, see the results above.

## Using the Mac

Milestone 1 was built and tested here with `xi_test` in Docker. The Mac cannot run the game. To do it
again, build the image from `docker/ubuntu.Dockerfile` with `--target staging`. The ready-made image
is for Intel only, and slow on this Mac.

- Use it to write code, run tests and draw walking routes on a map.
- Use the PC for the checks marked "the game".
- Push from one computer and pull on the other. Only the PC needs the game installed.

`dev.docker-compose.yml` is the template for this. To check: its `test` service loads `navmeshes`
but not `ximeshes`, so the second one may need adding.

## Getting LandSandBoat updates

```ps
git fetch upstream
git merge upstream/base
py -3 .\tools\dbtool.py update
py -3 .\tools\build.py
```

Stop the server first. Avoid updating halfway through a milestone.

## Continuing with Claude on the PC

Open Claude Code in the `living-vanadiel` folder and say:

> Read docs/living-adventurers/next-steps.md and design.md, then help me with "Continue here on the PC".

Tick items off here as you finish them.
