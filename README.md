# Truck Simulation Game: Beyond Roads

An original offline truck delivery game for Android, made with Godot 4.8 in a plain low-poly look. Ten regions with ten side roads each, joined by tunnels you drive through without a loading screen, random missions with their own weather and hour, eight trucks, upgrades that really change the driving and show on the truck, service centres to drive into, Indian traffic, English and Hindi.

> **Working on it, or using an AI for that? Start with [HANDOFF.md](HANDOFF.md).** Newest work: branch `v0.7-before-realism`, 2026-12-31, finished and tested on a computer; a test app is with the owner, nothing of it is published. Next comes the realistic look, step by step.

## Play

**On a phone:** the last public version is v0.5, much older than this branch: [app file](https://github.com/ajay34230/truck-simulation-game/releases/download/v0.5-beyond-roads/Truck_Simulation_Game_Beyond_Roads_v0.5.apk), [release page](https://github.com/ajay34230/truck-simulation-game/releases/tag/v0.5-beyond-roads). Android 7.0 or newer, 56 MB.

**On a computer:** open `project.godot` in Godot 4.8 stable and press F5.

| Key | Does | Key | Does |
|---|---|---|---|
| W or Up | gas | E | action, turn round, bypass |
| S or Down | brake | C | camera |
| A, D or Left, Right | steer | L | headlights |
| Space | handbrake | H | horn |
| Esc | pause | R | recover |
| X | forward or reverse | | |

Right mouse drag looks around. On a phone: a small stick to look around (double tap looks at the road again), wheel, buttons or tilting the phone (Settings, Controls), with pedals on the right.

## How a mission goes

Pick one of three offers, drive to the pickup, stop in the marked zone, watch or skip the loading, tie the load down, drive to the stops with the way arrows, unload and get paid for what arrives in good condition. Pay follows weight, distance and time. Empty tank or broken truck: call roadside help for coins. Coins buy trucks, bodies, upgrades, service and hired drivers.

**Service centres:** every region has some beside the road. Drive in, the door closes, pick repairs, tyres, paint or upgrades, and drive out with the work done. Pause, Find service centre shows the way.

## For developers

| Page | Holds |
|---|---|
| [HANDOFF.md](HANDOFF.md) | branches, install, tests, open work, the owner's rules |
| [AGENTS.md](AGENTS.md) | rules for every AI that works here |
| [PROJECT_STATUS.md](PROJECT_STATUS.md) | what is in the game and how it was checked |
| [PHASE_QUEUE.md](PHASE_QUEUE.md) | the work list with evidence |
| [KNOWN_ISSUES.md](KNOWN_ISSUES.md) | faults, limits, what no phone has seen |
| [TEST_RESULTS.md](TEST_RESULTS.md), [PERFORMANCE_REPORT.md](PERFORMANCE_REPORT.md) | numbers |
| [docs/ASSET_LICENSES.md](docs/ASSET_LICENSES.md) | where every model and sound comes from |
| [docs/knowledge_graph.json](docs/knowledge_graph.json) | code map |
| [docs/HISTORY.md](docs/HISTORY.md) | older texts, v0.3 to v0.6 |

Tests: `bash tools/test_focus.sh all`. Android package: [docs/ANDROID_BUILD.md](docs/ANDROID_BUILD.md).
