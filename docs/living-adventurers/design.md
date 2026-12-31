# Living adventurers

Status: partly built. [next-steps.md](next-steps.md) lists what works today.

This fork is a personal study project. The goal is a world that feels alive for one person: other
adventurers walk around your zone, follow their own goals, join your party, do quests with you,
and remember you.

It is based on LandSandBoat. The notes below come from reading the code at commit `34a6af0e5e`.
Statements marked "to check" have not been confirmed.

## What we decided

| Topic | Decision |
|---|---|
| Base | Fork of LandSandBoat |
| Reference | XI: Forever Offline (GPL-3.0) |
| What an adventurer is | A real character with a pretend connection |
| Quests | Real quest progress and rewards, with cutscenes skipped |
| Away from the player | Logged out, then caught up when you meet again |
| AI chat | Optional, added last, and never in control of the game |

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
- **A race**, and a favourite and a second job. Kind ones lean to healing, brave ones to fighting,
  curious ones to magic.

| Trait | What it changes |
|---|---|
| Courage | Hunts more often, accepts harder monsters, rests less |
| Kindness | Cures others sooner |
| Curiosity | Explores more often |
| Patience | Waits up to twice as long for an idle player |
| Sociability | Friendlier lines |

Each job has its own level and progresses through normal EXP. An adventurer changes job when that
helps, for example to heal a party without a healer. It keeps its job if the other one is too low
for the player's level. Unlike a player, it does not need a Mog House for this.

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
distance from each way in to each exit, measured on the navmeshes. Three exits with a key item or a
one-way drop are listed by hand in `travel.lua`, so other mission locks may still be missing.

They move as fast as a real player: 5 yalms per second, 8 when riding, and a little faster when they
fall behind you. Cutscenes that start on entering a zone are skipped at once.

## Gear

`scripts/globals/adventurers/gear.lua` gives each item points for what a job needs: strength and
accuracy for fighters, mind and cure potency for healers, and so on. Weapons also count damage,
delay and how well the job knows that weapon.

**Best** means the highest points among items that:

- the job can wear at its level
- come from a known monster, shop or quest that its level can manage.

Items that can only be crafted do not count, because nobody can go and get them. If someone carries
one and it is better, it is still worn. Loot from battlefields, chests and scripted monsters is not
in the list either.

What they do with it:

- Every 5 levels, and after changing job, they shop or hunt for upgrades. They give up on an item
  after 30 minutes and try again two hours later.
- They check what they carry about every 15 seconds and wear the best of it.
- They sell what they have outgrown when they visit a shop.
- Alone they take all loot. In your party they leave anything that suits you.

Quests are only suggested to you. They do not do quests for gear yet.

## Talking

They understand keywords in say, party chat and tells. One of them answers: the one you name, then
one in your party, then the closest within 20 yalms.

| You say | They do |
|---|---|
| "how do I get to Kazham?" | Explain your fastest way, and a faster one you could unlock |
| "where can I get a scale mail?" | Say who sells or drops it, or which quest gives it |
| "what gear should I upgrade?" | Name your three biggest upgrades |
| "how do airships work?" | Explain that way to travel |
| "farm" | Suggest a monster to hunt together |
| "yes", "no", "stop" | Answer an offer, or end a plan |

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
| You are idle for 3 to 6 minutes | Says goodbye, leaves the party, does its own errand |
| You are in another zone for 30 seconds | The same |
| You agreed to travel or farm together | Follows you to other zones for up to an hour |
| On its own | Gets better gear, hunts or explores, and chooses again every 10 minutes |

All of this is fixed rules. It uses no AI model and no tokens.

## Revive in place

This fork has `REVIVE_IN_PLACE` on by default. The dead get up where they fell with full HP and MP, and lose no EXP. This
applies to players and adventurers. The first wait is 10 seconds, and each further death in a row
adds 10, up to 2 minutes. After 10 minutes alive the count starts again.

An instance normally fails three minutes after everyone in it dies. With this on, that no longer
happens, because everyone gets up first.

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

The correct option differs per quest, so each supported quest needs a short recipe. Start with a
few simple ones. If a step fails, the adventurer drops the quest instead of getting stuck.

There are two ways to help each other:

- **You help them.** They ask for help with a step of their own quest.
- **They help you.** They join your party and fight. The normal quest script tracks your progress.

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
| `adventurers` | Character ID, personality, routine, home, random seed, last seen time |
| `adventurer_goals` | Current goal, step and progress |
| `adventurer_bonds` | Friendship with each player, and when they last met |
| `adventurer_memories` | Short events with a date and importance |

Levels, items and quest progress stay in the normal character tables.

## Chat

- Keywords come first: `join`, `follow`, `wait`, `help`, `quest` and `bye`.
- An AI model can come later, in a separate program. The game never waits for it.
- The model may only suggest actions from a fixed list. Game code checks each one before running
  it.
- If the reply is late, the adventurer uses a written line.
- Old conversations are shortened into a few memories.

## Limits

All zones share one main thread, which updates every 0.4 seconds. Slow work there freezes the
whole world.

- Adventurers only run in zones with a player.
- Start with 1, then a limit of 10 per zone.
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
