# Living adventurers

Status: partly built. [next-steps.md](next-steps.md) lists what works today.

This fork is a personal study project. The goal is a world that feels alive for one person: other
adventurers walk around your zone, follow their own goals, join your party, do quests with you,
and remember you.

It is based on LandSandBoat. The notes below come from reading the code at commit `34a6af0e5e`.
Statements marked "to check" have not been confirmed.

What we made up or made easier is listed in [not-the-real-game.md](not-the-real-game.md).

## What we decided

| Topic | Decision |
|---|---|
| Base | Fork of LandSandBoat |
| Reference | XI: Forever Offline (GPL-3.0) |
| What an adventurer is | A real character with a pretend connection |
| Quests | Real quest progress and rewards, with cutscenes skipped |
| Away from the player | Logged out, then caught up when you meet again |
| AI chat | Optional, with a fixed budget, and never in control of the game |

## The main idea

An adventurer is a normal character in the database, with its own account, level, gear and quests.
What it lacks is a game client. The server creates a session for it and feeds it the same packets
a client would send.

This means most game rules already apply to it. A party invite is a normal party invite, and a
quest reward is a normal quest reward.

An adventurer is always in one of three states:

| State | When | What runs |
|---|---|---|
| Away | No player in its zone | Nothing. Only database rows exist |
| Nearby | Shares a zone with a player | Walking, hunting, talking |
| Party | In your party | Following, fighting, helping with quests |

## Personality and jobs

Both are chosen when an adventurer is created, and then kept:

- **Five traits from 0 to 100:** courage, kindness, curiosity, patience and sociability.
- **A race**, and a favourite and a second job. The special ones have jobs that go well together, so every nation has
  someone to heal, someone for the front and someone to support. All others get the job that the fewest people have. That
  way each of the 22 jobs has 6 or 7 people.

| Trait | What it changes |
|---|---|
| Courage | Hunts more often, accepts harder monsters, rests less |
| Kindness | Cures others sooner |
| Curiosity | Explores more often |
| Patience | Waits up to twice as long for an idle player |
| Sociability | Friendlier lines |

Each job has its own level and progresses through normal EXP. An adventurer changes job when that
helps. Unlike a player, it does not need a Mog House for this.

In your party they fill what is missing, in this order:

| Place | From how many people | Best first |
|---|---|---|
| Healer | 1 | White mage, scholar, red mage |
| In front | 3 | Paladin, rune fencer, ninja. Below level 30 a warrior |
| Backer | 4 | Black mage, geomancer, bard, corsair, dancer |
| Helper, who also heals | 5 | Red mage, scholar, summoner, white mage |
| Damage | 6 | Dragoon, then all others |

Someone whose favourite job fits the free place keeps it, so a bard stays a bard. The order of the backers and of damage
comes from our own fights, see part 9 of [next-steps.md](next-steps.md). The other 16 jobs are open from level 30, or to
those who like them best. Whenever someone comes or leaves, they look again at what is missing.

From level 18 everyone has a support job at half their level. They choose it for the situation: a warrior behind a paladin
is part samurai, and a black mage without a healer nearby is part white mage. They bring a job at the level of their best
one, but not above yours. This is a deliberate shortcut: without it, a full party often had no healer.

### After level 75

`growth.lua`. Merit points begin at 75 and job points at 99, as for players. Each job has its own list of what to spend them
on first. While nobody is around they earn 1.5 merits and 4 job points an hour.

## Knowing the world

`src/map/adventurers/atlas.cpp` answers three questions from the zone data files:

- **Where do monsters live?** Only outdoor areas and dungeons count, never cities.
- **Where should I hunt?** The closest zone on foot with at least 15 ordinary monsters from three
  levels below to one level above its own.
- **How do I get there?** The exits to take, zone by zone.

It can also find the closest zone with a certain monster, which quests will need.

### Getting around

`scripts/globals/adventurers/travel.lua` plans every trip and always takes the fastest way. It
compares the time for:

| Way | They need |
|---|---|
| Walking | Nothing |
| Ferry or airship | Gil, and the pass for some |
| Rented chocobo | Level 20 and gil |
| Home point | To have been there, and gil |
| Survival guide | To have been at both, and gil |
| Outpost | The supply run, and gil |
| Teleport spell | A white mage of the right level, and the gate crystal |
| Cavernous maw | To have used it |

They unlock home points, survival guides and gate crystals by visiting a zone. They pay for each trip.
Warp, Escape, waypoints, runic portals, Unity and Abyssea are only explained, never used.

A chocobo or mount is shown only in zones that allow one. When nobody can see the trip, it is a
database row that moves on after the time each part takes.

Zone data does not say that a cliff or a locked gate splits a zone. `walks.lua` holds the walking
distance from each way in to each exit, measured on the navmeshes, and which locked door a walk passes.
`travel.lua` knows what opens each door. Nobody is sent through a door they cannot open, and unseen
trips avoid them too. If you ask for such a place, they say what you still need.

They move as fast as a real player: 5 yalms per second, 8 when riding, and a little faster when they
fall behind you. Cutscenes that start on entering a zone are skipped at once.

## Gear

`scripts/globals/adventurers/gear.lua` gives each item points for what a job needs: strength and
accuracy for fighters, mind and cure potency for healers, and so on. Weapons also count damage,
delay and how well the job knows that weapon.

**Best** means the highest points among items that:

- the job can wear at its level
- come from a known monster, shop, guild, quest, battlefield, chest, casket or craft that its level can
  manage.

| Way | What they do |
|---|---|
| Shop, guild, common monster | Get it themselves |
| Sparks of Eminence | Trade them for it themselves, or tell you who has it and how many you have. They earn 400 an hour |
| Domain Points, rare materials | From the strong monsters in Escha - Ru'Aun. They buy from Zurim and have curses lifted, or tell you what you lack. They earn 10 an hour |
| A.M.A.N. Trove, item level 119 | Get something from it about every 12 days. Tell you how to get in |
| Quest | Do it themselves if it is one of the 23 in `quest_steps.lua`. Tell you about the others |
| Craft | Make it, or ask on the notice board |
| Chest | Tell you, and offer to farm the key together |
| Battlefield, casket, rare monster | Tell you |
| Materials from fishing, gathering or a monster that has to be called | Tell you where, and what to bring |

What they do with it:

- Every 5 levels, and after changing job, they shop or hunt for upgrades. They give up on an item
  after 30 minutes and try again two hours later.
- They check what they carry about every 15 seconds and wear the best of it.
- They sell what they have outgrown when they visit a shop.
- Alone they take all loot. In your party they leave anything that suits you.
- **Borrowed gear.** Someone who takes another job for your party has nothing to wear for it. They borrow ordinary
  equipment of their level: from shops, guilds, common monsters and crafters of about that level. It is signed
  "Borrowed", so they never give, trade or sell it, and it is gone after the party.

## Crafting

Everyone has a favourite craft. The rules are in `crafting.lua` and `work.lua`.

- **Getting better.** They pick a cheap recipe a bit above their skill, buy or hunt what it takes, and
  make a few. Their success rate is at least 95%. In a city they pass the guild's rank test by themselves.
- **Crystals** come from monsters, so what they have decides what they can make.
- **The notice board.** Whoever lacks something puts it there. Others with a spare one, or the skill to
  make it, hand it over and get paid. If you asked, it comes to your delivery box.
- **For you.** Ask "can you make me an ash lumber?" They list what they need, take it in a trade, make it
  and hand it over. If it is beyond their skill, they pass it on to someone who can.
- **Teaching.** Ask "teach me cooking". They say what to make next, where everything is sold, and offer
  to help gather it.

Two rules differ from the original game, for everyone:

- A failed craft gives back all ingredients and the crystal (`CRAFT_RETURN_MATERIALS`).
- 1 in 10 successful crafts is a critical success (`CRAFT_CRITICAL_CHANCE`). Things you use up come
  out five times. Gear gets three big bonuses, and a weapon more damage too: 4 points at level 1, 16 at
  level 75. These are the augments the game already has.

## Talking

You do not need a party to talk to them. They understand keywords in say, party chat and tells, also from a stranger. One of them
answers: the one you name, then one in your party, then the closest within 20 yalms. Within 8 yalms they also say so when they do
not understand a question. **A tell reaches them anywhere,** even when they are in a zone without players. Friends come when you
call. Others answer your question, but want to meet first.

| You say | They do |
|---|---|
| "how do I get to Kazham?" | Explain your fastest way, and a faster one you could unlock |
| "any quest for me?", or a quest by name | Say who gives it, what they want, and the reward |
| "where can I get a scale mail?" | Say who sells or drops it, or which quest gives it |
| "what gear should I upgrade?" | Name your three biggest upgrades |
| "what is the best weapon for my class?", "best weapon at level 50?" | The best for that level that you can get, an easier one, and the next to look forward to |
| "and at max level?", "best ultimate weapon for a samurai?" | What players name first, whether it can be finished here, which one you can really build and how it begins, and the best without one |
| "where to level?", "where do I get the best exp?" | The closest good place for your level, the page of the Field Manual or Grounds Tome there, and an offer to go together. At your level limit, the quest that raises it. At 99, merit and job points |
| "what should I do now?", "I am new", "help" | One thing each to get stronger, for your gear and for the story |
| "which quests matter most?" | The story, a support job, the next level limit and your artifact armor |
| "I am lost", "where am I?" | Where you are, and the way to your home town |
| "what are you doing?" | What it is really doing at the moment |
| "how do airships work?" | Explain that way to travel |
| "farm" | Suggest a monster to hunt together |
| "can you make me an ash lumber?" | Make it, or find someone who can |
| "teach me cooking" | Say what to make next |
| "be my friend", "where are my friends?" | Remember you, or list them |
| "what is my next mission?", "mission 2-3", "how do I unlock paladin?" | Say what it takes, and offer to do it with you |
| "do you remember when we met?", "what are we?" | Tell what really happened between you |
| "where were we?" | Go on with what you two left unfinished |
| "join me" | Join your party |
| "yes", "no", "stop" | Answer an offer, or end a plan |

These general answers are in `advice.lua`. **Ultimate weapons** come from `ultimates.lua`, written by `tools/build_ultimates.py`. It
follows every step of each weapon through the scripts and the drops. On this server the 13 relic weapons can be built up to level
99, and Verethragna, Almace and Kannagi up to 90. Mythic, aeonic, ergon and prime weapons, and every stage of item level 119, can
not. Which weapon is named first for a job is an opinion of players, not a result of our tests: there is no list that everybody
agrees on.

**Spelling mistakes are fine.** `words.lua` counts how many letters are wrong, missing, extra or swapped,
and allows more of them in longer words. Common English words are never taken for a mistake, so "hear" is
not "gear". When in doubt they ask "Do you mean Baghnakhs?".

### Chatting about anything else

Talk to them like to another player: gear, quests, the story, the weather, life, jokes, travel, crafting, food, romance, cheeky
things, wishes, themselves, and how you feel. It works with a first line out of nowhere and with "why?", "you too?" or "tell me
more" after their answer.

| File | What it does |
|---|---|
| `persona.lua` | Makes up a life for each one, always the same: age, family, hobby, food, dream, fear, humour, taste |
| `chatter_lines.lua` | About 500 kinds of things somebody can say, each with answers for outgoing and for quiet ones |
| `chatter.lua` | Finds the line that fits, fills it in, and remembers what the two of you are talking about |
| `advice.lua`, `talk.lua` | The facts: gear, quests, places, recipes. Only when it is really a question for them |

- **They do not repeat themselves.** Each has several answers, and a reason or a story behind most.
- **The mood stays.** After bad news there are no jokes and no quest tips for a while.
- **They ask later** how your exam or your trip went.
- **When somebody is in danger,** nothing is a joke. They always get the same serious answer, which names a crisis line. It
  never depends on the AI model.
- **Under 18 means friends only.** Who mentions it gets friendship, also later and also from a partner. The Tarutaru keep to
  friendship with everybody.
- **Cheeky is fine, explicit is not.** They turn it down with a joke, then firmly.
- **Out loud they stay quiet when another player is near** who could be meant. A hello always gets an answer.

Written lines can only cover what somebody thought of. What they are not sure about goes to the AI model, see Chat below. Without
it they use the closest line or a short "Oh? Tell me more!", and that shows.

### What they start by themselves

In your party they also start by themselves, at most every 90 seconds and once per item:

- **A gift.** Something tradable they do not wear and that is better than yours. It comes through the
  normal trade window. They keep what they are wearing.
- **A tip.** Something they wear that would suit you, with how to get it.
- **Farming.** An offer to hunt the monster that drops it. They follow you there, find the monster
  and lead the way.

If a zone is more than 3 zones away, they offer a shortcut. It puts you and the adventurers in your
party in the zone next to it, right at the zone line. It does not go to places that need a key item
you lack.

## Together and apart

| Situation | What it does |
|---|---|
| In your party | Follows, joins your fights, heals, rests |
| You are idle for 5 to 10 minutes | Says goodbye, leaves the party, does its own errand |
| You are in another zone for 30 seconds | The same |
| You agreed to travel or farm together | Follows you to other zones for up to an hour |
| On its own | Gets better gear, hunts, explores or crafts, and chooses again every 10 minutes |
| It loses a fight | Leaves that monster alone and picks easier ones for 15 minutes. After three losses it tries another zone |

All of this is fixed rules. It uses no AI model and no tokens.

**Battlefields.** When you sign up at the entrance, those in your party who are there come in with you, under the same level
limit. They fight, and leave with you. If the battlefield is full, they say so and wait outside.

- **Shields.** They save weapon skills or magic while a boss is immune to them. If nothing works, they tell you what has to
  fall first, and attack that (`arena.lua`).
- **When you are down,** they fight on.
- **Between rounds,** they tell you what to touch to go on.

## Getting closer

`company.lua` and `bonds.lua` keep what there is between you and each of them.

| You are | From |
|---|---|
| Strangers, then acquaintances | Meeting |
| Companions | 15 trust |
| Friends, good friends, close friends | Being friends, then 60 and 150 trust |
| Partners | Close friends, when you ask and they agree |

- **Trust grows** by time in a party, quests, fights won, help, gifts and kind words. The same kind word only counts now
  and then.
- **They remember 40 things** about each player, the newest first: fights, quests, levels, gifts, and what you left
  unfinished. They only ever bring up what really happened.
- **Friends write first.** They welcome you after a long time, tell you real news such as a new level, and suggest to go on
  with what you left unfinished. The closer, the more often: every 6 hours for a friend, every half hour for a partner. All of
  them together write at most once every 20 minutes (`ADVENTURER_FIRST_WORDS`, 0 turns it off).
- **Partners** stay sweet and innocent. You can go back to being friends.

## Who lives there

There are 150 (`ADVENTURER_COUNT`): 34 special ones and 116 others, all in `people.lua`. They are created
one at a time while you play the first time.

**Three of four are women:** 113 women and 37 men. In a world that began before this rule, those that no player has met yet change
their name and look once. Who knows a player stays as they are, so an old world can be a little off.

**Women also dress by looks.** They fight in the gear with the best stats, and show an outfit they like over it, which is what
players do with `/lockstyle` (`style.lua`). Each has a taste: elegant, cute, eastern, outdoors, dark, or proud of the armor of
their job. They change it every week, and only wear what one of their jobs could wear. Stats never change.

- **Special ones** have a fixed personality and a home, for example Saltbeard in Valkurm Dunes. You meet
  them there first. After that they travel too, and come home 4 times in 10.
- **At most 12 per zone** (`ADVENTURERS_PER_ZONE`). Those in your party do not count.
- **Everyone moves on.** Every 15 to 60 minutes they go to another hunting ground or city that suits their
  level. One level takes 4 hours plus 24 minutes per level they have, about as fast as someone who plays
  three hours a day. When you meet, they also have the gil, craft skill and gear for that time.
- **Friends** wait for you: they get at most 3 levels ahead of you. Call them with `/tell Name come` or
  `!call Name`, wherever they are. `!friends` lists them.
- They greet you by how long it has been.

## Revive in place

This fork has `REVIVE_IN_PLACE` on by default. The dead get up where they fell with full HP and MP, and lose no EXP. This
applies to players and adventurers. The first wait is 10 seconds, and each further death in a row
adds 10, up to 2 minutes. After 10 minutes alive the count starts again.

An instance normally fails three minutes after everyone in it dies. With this on, that no longer
happens, because everyone gets up first.

**Nobody gets up next to danger.** The server looks for monsters that would attack right away. If there
are any, the player gets up at the nearest place none of them notices, 20 to 220 yalms away. If there is
no such place, they get up where they fell with Gestation, an effect from the game that hides them from
every monster for two minutes (`REVIVE_PROTECTION`). They can not act either, and can cancel it.

## Level and EXP

The game has no limit for levels in a party, but EXP is worked out from the highest level in it. Anyone
below that gets less, and much less from 8 levels on. So an adventurer above you fights at your level
while you are together (`syncLevel` in `adventurers.lua`). Everybody gets full EXP, and what it earns
goes to its real level, which it has again when you part. Friends stay at most 3 levels ahead.

This is not the Level Sync of the game, which needs level 10 and takes away buffs and TP.

## More to find

This fork is for one person, so it is more generous than the original game:

| Setting | Here | Original |
|---|---|---|
| Chance of a drop (`DROP_RATE_MULTIPLIER`) | 3 times | 1 |
| Lowest chance of a drop (`DROP_RATE_MINIMUM`) | 10% | none |
| Chance that a rare monster appears instead of a normal one (`NM_LOTTERY_CHANCE`) | 5 times | 1 |
| Longest wait for a rare monster (`NM_RESPAWN_MAX`) | 30 minutes | up to several days |

They are in `settings/map.lua` and `settings/main.lua`.

## Skillchains and magic bursts

- **Level:** a skillchain is level 1 to 4. Level 4 is a second Light or Darkness, and nothing links after it.
- **Links:** every further one in a row does more, and the server counts to 5. The most is level 4 on the
  fifth, 2.7 times the damage of the last hit, which takes six weapon skills.
- **Time:** wait 3 seconds after a weapon skill. The first has 10 seconds to link, then 9, 8 and so on.
- **Magic burst:** a spell of the skillchain's element that finishes while it is open does about twice
  the damage.

### Equipment makes them stronger

The rules of skillchains stay as they are. Equipment adds to the damage instead (`chain_bonus.lua`):

| What | More damage | Level 4 on the fifth link |
|---|---|---|
| Nothing special | 0% | 2.7 times |
| Best weapon at level 1 to 5 | +10% | 3.0 |
| Best weapon at 50 | +64% | 4.4 |
| Best weapon at 75 | +94% | 5.2 |
| Ultimate weapon at 75 | +150% | 6.8 |
| Best weapon of item level 119 | +148% | 6.7 |
| Ultimate weapon at 99, then 119 | +230% to +290% | 8.9 to 10.5 |
| Last stage of an ultimate weapon | +370% | 12.7 |

- Best is per job and weapon type, in every five levels. Those close to it get 60% or 30% of its bonus.
- The best armor adds 1% to 5% a piece. Of weapons only the best one counts. +370% is the most in total.
- A critical success in crafting adds 8% to 32% on a weapon and a quarter of that on armor. The game shows
  these on the item. It can not show the others, so `!chains` lists them.
- **Who counts:** the one who closes, and the one who casts the burst.
- **Magic bursts** of casters get the same. Without equipment a burst only grows by 0.1 times with every link, up
  to about 2.4 times. It does not grow with the damage of the skillchain.
- `tools/build_chain_bonus.py` decides which items have it. `ENABLE_CHAIN_BONUS` turns it off.

### What adventurers do

They look at the whole fight (`tactics.lua`), not at the biggest number. Every second they work out how long the
monster will live with each choice, from what really happened so far: damage, HP lost, TP gained, and what each
weapon skill did. The choices are everyone at once, a skillchain with those who are ready, or waiting up to 45
seconds for a longer one. The one that ends the fight first wins, and nobody may fall before that.

- **The best order** (`chains.lua`). They find the order of weapon skills that does the most damage in total, with
  everyone's equipment. With the right weapon skills that is level 4 on the fifth. Without a weapon skill that has
  Light or Darkness of its own, the best they can do ends at level 3.
- **Breaking one off.** When a strong hit ends the fight now, or when nothing links any more.
- **Healing first.** They only put off a cure when their own hit or burst ends the fight well before anyone
  falls. Two healers do not cure the same one, and cures fit what is missing, because MP decides long fights.
- **Bursts.** Casters save their MP for them, and take the spell that does the most and still lands in time. If one
  kills, they take the cheapest that does. When nobody can cure any more, they use everything.
- **With you.** They leave your turn to you, but not for longer than 15 seconds.
- **Teaching.** They say what they open with, what you should use, when, and what that gives. After three
  times they are brief. Ask "how do skillchains work?" for an explanation with a pair for the two of you.

Every player also gets help on the screen (`skillchain_help.lua`), alone too. Bars show how long to wait, which
of your weapon skills links, what it makes and how much it adds, and what a burst is worth. Chat
lines say the same, and why one did not work. Choose with `!chains on`, `bars`, `chat` or `off`.
The server can not change the menus of the game, so it can not be shown inside the weapon skill list.

### Who does what in a fight

With three or more members everyone has a place. Two people fight side by side.

- **In front** (`roles.lua`, `abilities.lua`). The paladin uses Provoke and Flash whenever they are ready, cures itself and
  others to keep the attention of the monster, and uses Sentinel, Rampart, Shield Bash and Invincible when it is hurt. The
  others wait 4 seconds before they start. A second warrior only provokes when the monster goes for a mage.
- **Fighters** stand behind or beside the monster, because a breath hits everyone in front of it. One that the monster
  turns to stops hitting until the paladin has it back, and steps away below 55% HP.
- **At the back** (`magic.lua`). Mages stay 12 to 19 yalms away, where they see the monster and reach the paladin. They sit
  down when there is nothing to do, and get up when someone needs them.
- **Healers** keep up Protect, Shell, Haste, Refresh and Regen, and take away what hurts the most first. Against a monster that
  casts, they raise the barrier against its element. A black mage cures too once both healers are low on MP.
- **Stopping spells.** Stun and Shield Bash are kept for spells that hit everyone or take long to cast.
- **Attention.** Before a big spell, a black mage works out whether the monster would turn to them, and waits if so.

- **What each job is for** (`plays.lua`, `pets.lua`). Lists of rules: on whom, when and what, and the first that fits is used.
  Trusts work in a similar way, but these also see what the others do, so two bards do not sing the same song. There are
  songs, rolls, geomancy, runes, dances, shadows, stances, pets, blue magic, bows and guns.
- **Keeping others asleep.** A second monster that attacks is put to sleep by whoever can, bards first.
- **The ability of two hours** is used once in a fight with a boss, after the one in front has its attention. Those that save a
  life wait until they have to.
- **Battlefields** (`arena.lua`). They know whom to beat first where that matters, and say so. Before something that hits
  everyone at a known percent of its HP, they stop until everyone has healed, and ask you to stop as well.

Someone who can not reach you, for example after you dropped from a ledge, turns up next to you after 12 seconds. In a fight the same
happens to someone who can not get to the monster that you stand next to.

## Creating a pretend player

The test runner already does this, so it is the first code to study:

1. `TestChar::create` in `src/test/test_char.cpp` adds an account and saves a new character.
2. `CLuaSimulation::spawnPlayer` in `src/test/lua/lua_simulation.cpp` adds an `accounts_sessions`
   row and creates a `MapSession`.
3. `sendZonePackets` in `src/test/lua/helpers/lua_client_entity_pair_packets.cpp` loads the
   character, then sends the login and zone transition packets.

The live server adds problems the tests do not have:

- **Timeouts.** `MapSessionContainer::cleanupSessions` marks a session as disconnected after 5
  seconds of silence, and removes it after `MAX_TIME_LASTUPDATE` (60 seconds by default). We must
  refresh the session with `tapLastUpdate`.
- **Outgoing packets.** The server queues packets for every character. No client will collect them,
  so we must read what we need and empty the queue. The test runner does this in
  `TestChar::clearPackets`.
- **Character IDs.** Monsters and NPCs use IDs from `0x01000000` (16,777,216) up. The test runner
  starts at 20,000,000, which is inside that range. XI: Forever Offline reports that the client
  treats such IDs as NPCs and will not invite them. Keep adventurer IDs below `0x01000000`.
- **Account safety.** Nobody should be able to log in as an adventurer. Give each account a random
  password and a status that is not `NORMAL`, which `auth_session.cpp` rejects.
- **Core code, not a module.** C++ modules are only built into `xi_map`, not `xi_test`, so they
  cannot be tested without the game. They also have no route to the sessions. The C++ code is in
  `src/map/adventurers/`, with three small calls from the core: start, stop and zone tick.
- **Stopping the server.** `~Application` stops the logging before the characters are cleared out,
  which crashed when one was online. `MapApplication` now clears them out first.

## Main parts

| Part | Job | Language |
|---|---|---|
| Session layer | Create, refresh and remove pretend connections | C++ |
| Director | Choose who is in your zone, and log out the rest | C++ and Lua |
| Behaviour | Walk, hunt, rest, follow, fight | Lua decisions, C++ movement |
| Quest runner | Do quest steps without cutscenes | Lua |
| Catch-up | Turn time away into progress and memories | Lua |
| Chat | Keywords first, an AI model later | Lua, plus a separate program |

C++ lives in `src/map/adventurers/`. Keep changes to other core files small, so that updates from
LandSandBoat stay easy. Lua can live in `modules/` where that works.

## Party

- You invite an adventurer as you would any player. It answers with the normal accept packet
  (`0x074`).
- It decides using its mood, level, current goal and friendship with you.
- Trusts can share the party. `scripts/globals/trust.lua` lets the party leader call them, but not
  within 120 seconds of a member joining.
- When you change zone, party members follow a few seconds later.

## Quests without cutscenes

Quest scripts have two halves. `onTrigger` picks a cutscene, and `onEventFinish` applies the
result. For an adventurer we skip the part between them:

1. Walk to the quest giver and trigger it.
2. Do not play the event. Answer it with the option that moves the quest forward.
3. Do the real work: defeat the monster, or collect and trade the items.
4. Return, finish the last event, and receive the real reward.

The correct option differs per quest, so each supported quest has a short recipe in `quest_steps.lua`. All
23 were found by trying the 164 gear quests with their own scripts. If a step fails, the adventurer drops
the quest instead of getting stuck.

You can help each other:

- **They help you.** Ask "help me with The Seamstress", or "can we do a quest together?". They give you what
  they can spare, hunt the rest with you, lead you to everyone in turn and tell you what to do there.
- **You help them.** Now and then they ask for help with something a quest of their own needs.
- **Which ones.** The 23 quests in `quest_steps.lua`. `together` in there has every step and how to tell
  that it is done, so they also notice when you did one alone. Say "next" if they missed it.

### The big stories

They know the way through what matters most: the missions of the three nations, Rise of the Zilart, Chains of Promathia, and the
quests for jobs, artifact gear, weapon skills, level limits and the best earrings. For all other quests they only give advice.

Nobody wrote these steps down. `story.lua` reads the quest scripts themselves:

1. It makes a pretend copy of you. The copy answers from your real character, and keeps every change to itself.
2. It tries everything those scripts react to: talking, trading, fighting, walking in, every answer in a scene.
3. It looks for the shortest way to the end. This stops after 0.15 seconds, then it tries once more in another order.
4. If there is no way, it pretends you have a higher level, another job, more fame and so on, until there is one. The
   difference is what you still need.

`guide.lua` puts the steps into words, and `helping.lua` leads you: gather the items, travel, walk ahead to the person or
monster, and say what to do there. Whenever something about you changes, it looks again. So it does not matter in which order
you do things, or whether you did some of it alone.

They also know what is easy to miss: which of several ways into an area is the right one, that a door has to be passed, that
another quest of the same person comes first, when to wait or leave, and how many merit points a level limit costs.

A few steps are in other scripts, such as a quiz or 35 monsters within an hour. Those are written down in `elsewhere` at the
top of `story.lua`.

## Catching up on real time

When the last player leaves the zone, the adventurer is saved with the time and logged out. When
you could meet again, the server works out what happened in between.

Example: Mira was hunting in Valkurm Dunes at level 18. You return 9 hours later.

1. Read the time away. Ignore short breaks, and cap long ones at 7 days.
2. Split the time using her routine: 5 hours hunting, 3 resting, 1 travelling.
3. Work out the result: level 20, one quest step done, now in Jeuno.
4. Save two or three events, such as "nearly died to a goblin".
5. She can tell you about them.

Rules:

- The result is calculated once and saved, so asking twice gives the same story.
- Random choices use a saved seed, which makes problems easy to repeat.
- Progress is slower than real play, so friends do not outgrow you too fast.
- An adventurer in your party never catches up. It lives in real time.

## Saved data

| Table | Holds |
|---|---|
| `adventurers` | Character ID, personality, errand, trip, home, when last seen |
| `adventurer_bonds` | For each player: friend or not, times met, trust, when last met |

Levels, items and quest progress stay in the normal character tables.

## Chat

Written lines come first, and an AI model only gets what is left. The cheapest way that works wins:

| Step | Who | Cost |
|---|---|---|
| 1. Written lines and facts, when it is clear what is meant. Spelling mistakes included | Lua | Free |
| 2. Leave out what needs no answer, such as "lol" | Lua | Free |
| 3. Sort what is left: a question about the game, or just chat? | Claude | About 1,000 tokens |
| 4. A question about the game goes back to step 1 in clear words | Lua | Free |
| 5. Chat is answered in the same call as step 3 | Claude | Nothing extra |

- **One call for both.** A separate model for sorting would have to read the message first, and the chat model would read it
  again. It would also need a second account and a second budget.
- **The facts come from the game.** The model never explains a quest or an item. It can only pick from a list of routes, and
  pass on the job, the level or the place from the question.
- **Nobody waits for it.** `tools/adventurer_ai.py` is a separate program. They talk through a table in the database. After 12
  seconds they use a written line.
- **The budget is fixed:** 50,000 tokens a day and 1,000,000 in any 30 days. When it is used up, they use written lines until
  tomorrow. The worst case of a call is set aside before it starts, so the limit holds.
- **Everything is counted** by day and kind. `!aibudget` shows it in the game.
- **What is sent to Anthropic:** what you typed, your character's name, level and zone, how close you are, and shared memories,
  and the last three things you two said. Nothing is sent unless you start the program.

## Limits

All zones share one main thread, which updates every 0.4 seconds. Slow work there freezes the
whole world.

- Adventurers only run in zones with a player.
- At most 12 per zone.
- Each one makes about one decision per second, spread out so they do not all think at once.
- Slow work, such as AI replies, never runs on the main thread.
- Log the average and worst time spent on adventurers from the first milestone.

## Milestones

1. **One adventurer.** It logs in with a pretend connection, appears in your zone, walks around and
   accepts a party invite. It stays connected for an hour and logs out cleanly.
2. **Saving and catching up.** It logs out when you leave, and has a believable story when you
   return.
3. **Useful in a party.** It follows you between zones, fights and understands keywords.
4. **Quests.** It finishes one simple quest alone, one with your help, and helps with one of yours.
5. **AI chat.** It answers naturally and remembers past conversations.
6. **More of them.** Up to 10 per zone, with measured cost.

Each milestone is playable by itself. The first four do not need an AI model.

## Testing

- Add `xi_test` cases for rules that need no client: catch-up results, goals and quest recipes.
- Check with the real client: whether the adventurer looks right, can be invited, and shows
  correctly in the party list.

## Credits and licences

- **LandSandBoat** (GPL-3.0): the base of this fork.
- **XI: Forever Offline** (GPL-3.0): a reference. Its server is based on an older, level 75 fork,
  so its code may not fit directly. If we adapt any, credit it in that file.
  https://github.com/Hurami89/xi-forever-offline-server
- **lsb-bots**: ideas only. It had no licence file when checked in December 2026, so do not copy
  its code. https://github.com/lenonk/lsb-bots

## Open questions

- Which movement method looks smooth in the client: position packets or the server's own
  pathfinding?
- Which quests should be supported first?
- What happens if an adventurer dies while you are away from it?
