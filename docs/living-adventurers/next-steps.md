# Next steps

Start here when you continue on another computer. Read [design.md](design.md) for the full idea.

## Where things stand

- [x] Study LandSandBoat and similar projects
- [x] Choose the approach: real characters with a pretend connection
- [x] Create this fork and the `living-adventurers` branch
- [x] Build and test milestone 1 on the Mac, without the game (part 2)
- [ ] Set up the gaming PC (part 1)
- [ ] Check milestone 1 in the real game on the PC

Milestone 1 is written and works without the game. Nobody has seen it in the real game yet. The
Windows setup steps come from the LandSandBoat guides and have not been tried on the PC.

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
  needs.

### Try it in the game

- [ ] Set `ENABLE_ADVENTURERS = true` in `settings/main.lua`, then restart `xi_map`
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
| Private messages and party chat | No. They go through `xi_world`, which `xi_test` does not process |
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

> Read docs/living-adventurers/next-steps.md and design.md, then help me continue from the first
> unticked item.

Tick items off here as you finish them.
