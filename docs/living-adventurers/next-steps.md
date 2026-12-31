# Next steps

Start here when you continue on another computer. Read [design.md](design.md) for the full idea.

## Where things stand

- [x] Study LandSandBoat and similar projects
- [x] Choose the approach: real characters with a pretend connection
- [x] Create this fork and the `living-adventurers` branch
- [ ] Build and test milestone 1 on the Mac, without the game (part 2)
- [ ] Set up the gaming PC (part 1)
- [ ] Check milestone 1 in the real game on the PC

No game code has been written, and nothing has been built or run yet. The setup steps come from the
LandSandBoat guides and have not been tried on the PC.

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

Do these in order. The last column shows what can check each step.

| # | Task | Check with |
|---|---|---|
| 1 | Add an empty C++ module, `modules/living_adventurers/`, and list it in `modules/init.txt` | Build |
| 2 | Decide how the module reaches the sessions: a small core hook, or its own list | Build |
| 3 | Create one adventurer account and character, with an ID below `0x01000000` | `xi_test` |
| 4 | Block normal logins to that account | `xi_test` or a login attempt |
| 5 | Log it in with a pretend connection when a player enters its zone | `xi_test` |
| 6 | Keep the connection alive, and empty its outgoing packets | `xi_test` |
| 7 | Make it walk between nearby points | `xi_test`, then the game |
| 8 | Accept a party invite after a short pause | `xi_test`, then the game |
| 9 | Log it out cleanly when the last player leaves | `xi_test` |
| 10 | Log the average and worst time spent on it | Server log |

Code to read first:

- `src/test/test_char.cpp`: creates a character
- `src/test/lua/lua_simulation.cpp`, `spawnPlayer`: creates the connection
- `src/test/lua/helpers/lua_client_entity_pair_packets.cpp`, `sendZonePackets`: enters a zone
- `src/map/map_session_container.cpp`, `cleanupSessions`: removes silent players
- `src/map/packets/c2s/0x074_group_solicit_res.cpp`: answers a party invite
- `src/map/utils/moduleutils.h`: what a C++ module can hook into
- `modules/custom/cpp/ah_pagination.cpp`: a working C++ module

Milestone 1 is finished when:

- [ ] The adventurer looks like a normal player in the game
- [ ] It walks without jumping or sinking into the ground
- [ ] You can invite it, and it shows correctly in the party list
- [ ] It stays connected for one hour
- [ ] It leaves cleanly, and can come back
- [ ] The standard tests still pass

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

There is also a small Python client, `tools/headlessxi/hxiclient.py`. It can log in to a running
server, say one line and log out. It ignores what the server sends back, so it only proves that
login works.

## Using the Mac

The plan is to build milestone 1 here first, using `xi_test` in Docker. The Mac cannot run the game.
Once the tests pass and the work is pushed, the Docker files on the Mac can be deleted.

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
