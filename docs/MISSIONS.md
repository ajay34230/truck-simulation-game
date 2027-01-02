# Missions, trucks, money and what happens on the road

## Files

| File | What it does |
| --- | --- |
| `scripts/missions.gd` | Makes, checks and prices jobs. No nodes. `offers()`, `make()`, `validate()`, `missing()`, `pay()`. |
| `scripts/fleet.gd` | The eight trucks, their bodies and the style items, with prices. |
| `scripts/trip_guide.gd` | The way from the truck to the next stop, turns, distance left, closed roads. |
| `scripts/dock_view.gd` | People, crates and the hose at a stop. `scripts/dock.gd` holds the rules. |
| `scripts/road_events.gd` | One event or none per mission: broken-down truck, closed road, check post. |
| `scripts/road_life.gd` | People near places, animals that cross. |
| `scripts/company.gd` | Hired drivers. |
| `scripts/extra_coins.gd`, `scripts/test_tools.gd` | Coins for watching (pretend) and test money; test builds only. |
| `scripts/own_music.gd` | The player's own songs, copied to `user://songs/`. |

## A mission

A plain dictionary: `type, name, cargo, cargo_kg, region, start{region,road,s,side,kind,name},
stops[{..., action: deliver | collect | reload, items}], distance, reward, difficulty`, and where
needed `fast, time_limit_s` (time limit), `climb_kmh, stop_m` (mountain load), `body`, `back`
(second load), `quick`. A save holds the whole job; `validate()` checks and prices it again.

`missing(job, garage)` compares the job with the real numbers of a truck: load, body, speed on the
steepest part, stopping distance downhill and trip time. A job for later is made for one or two
levels more engine and brakes than the best truck has now.

## Missions through tunnels

One of the three offers, and one of two quick sets, leads through a tunnel into another region. `route()`
gives the way over any number of regions, the shorter way round the ring. Usual reach is 3 to 16 km, quick
ones 2.5 to 7 km, and a long haul from level 4 may cross two regions. Pay, time limit, guide, slope and
truck check use the whole way, tunnel included. `make(..., over=true)` asks for such a job.

## Tense moments, the streak and the story (2 January 2027)

The owner, 06:57: "it feels a boring game as I only have to drive from one end to the other... no suspense". Since then
`scripts/trip_drama.gd` puts two to four moments into every mission, by metres driven and from the trip's id (`make_plan()`),
in free driving one about every two kilometres. Each waits until the road and the driver are calm (`_fits()`, `ROOM`).

| Moment | What the player does | Coins |
|---|---|---|
| gang: a black car comes from behind | cover the side it comes on for 45 s (+180), or push it off three times (+300); else it takes 12 % of the goods | 180, 300 |
| brakes fail | let go of the gas and pump the brake seven times | 140 |
| rocks fall (regions 0, 3, 4, 7, 9) | slow down, the right side stays open | 90 |
| rival: a bet with Vikram over 1.1 km | overtake and stay ahead | +300 or -100 |
| ambulance behind | keep left | 110 |
| call: a customer in a hurry | arrive in time | 40 % of the pay |
| parcel from a stranger | the thieves come for it 450 m later | +350 if kept |

**Streak:** close passes (less than 0.95 m), clean kilometres and won moments give points, each one worth more up to five
times; a knock sets it back. The points are paid at the delivery (`settle()`).
**Story:** `scripts/story.gd`, eleven chapters, one for each mission that brought goods (`economy.story`, saved). A call at the
start, a fixed moment on the way, a line on the delivery page. Every text has its Hindi line.
**Screen:** `scripts/drama_card.gd`. The outside camera stands back while somebody is behind (`pull_back()`).
**Tests and tools without a screen** have it switched off (`TripDrama.enabled`); test group trip_drama switches it on.

## Race missions (2 January 2027)

The owner, 07:22: "add missions like more AI players so that it should be like whoever get first get more rewards".
Kind `race` of `Missions.TYPES`, one buyer in the same region, 2.2 to 7 km. One of every three offers is a race, also in the
short jobs (`offers()`, `ctx.want`).

- **Field:** Vikram, Raju, Lakshmi, Balbir and Salim (`scripts/road_race.gd`) stand in front of the yard. When the goods are
  aboard and tied, 3, 2, 1, GO! Whoever drives off earlier starts the race at once.
- **How they drive:** along the way of the mission (`u` = metres on it), slower in bends, corners and uphill; out to the right
  when nobody comes. They take up to 14 % more speed behind the player and up to 22 % less in front, so the field stays together.
  About one in three has a flat tyre once (14 s at the roadside). Skill and grid change with the trip's id.
- **Pay:** plain pay x 0.7, and on top of it 180, 100, 50, 20, 10 or 0 % by place (`PRIZE`). The card shows what the winner gets.
- **Wide roads:** the roads of the way are laid out 12.5 m wide with two lanes each way for the race only
  (`RoadRace.wide_roads()`, `MountainWorld.wide`, set by `main.gd _set_region()`); every other trip finds them as before. Small
  bridges, tunnels and one-lane bridges keep their width, cliff parts have 8.6 m instead of 5.9 m. Ordinary traffic keeps to the
  outer lane. The field starts in two lines and changes lanes to overtake; only where a road is narrow does it still go out to the right.
- **Off in a race:** thieves and other moments, closed roads, story chapters, fines for speed and red lights.
- **Screen:** `scripts/race_board.gd` (place, who is in front and behind), red dots on the small map, the name over the next one.
- **Save:** places and positions are kept (`journeys`, key `race`). Test group: `road_race`.

## Cliff roads of the Himalaya (2 January 2027)

The owner, 13:23: "In Himalayas region make it like one side death drop other side height so that the driving becomes hard".
His answers: back on the road for money after a fall; a few broken barriers; only some long dangerous parts; narrow road,
falling rocks, broken edges, fog, rain and ice.

- **Where:** 22 parts, 7.8 km of 52, listed in `scripts/cliffs.gd` (road, from, to, side of the drop). None at a junction, stop,
  bridge, tunnel or village. `tools/maps/build_land.py` cuts the land from the same list: after a change there run
  `dump_trunks.gd` and `build_land.py ... 0` again.
- **Road:** 5.9 m wide. Rock wall from 0.62 m beside the paving (solid), on the other side about 85 m down.
  Six pieces of rail (5 m each) at the worst bend and the start, two broken edges (0.95 m of paving missing), one patch of ice
  (grip 0.52) in the shade of the wall.
- **Edge:** wheels beyond the firm edge hang down and pull the truck out (`truck.rim`, a warning and a sound); it can be steered
  back. With its middle over the edge it falls (`truck.fall`, 3.3 s), the outside camera stays at the edge.
- **After a fall** (`main.gd _fallen()`): back on the road 14 m before the place, 220 coins (not in free driving), 28 % damage,
  a quarter of the goods lost, one minute.
- **Stones:** on two of three trips they come down the wall in such a part (`trip_drama.gd`), and the way round them leads
  along the drop. Not in races.
- **Weather:** more fog, rain and mist in this region (`weather_manager.gd SKIES`).
- Test group: `cliffs`.

## Weather and hour of a trip

`WeatherManager.mission_weather(journey_id, region, difficulty, hour, fast)` picks from `SKIES`, 3 to 6
kinds a region, some only at certain hours. The kinds in `SEVERE` are kept away from easy and fast jobs.
The hour comes from `TripRules.time_of_day(journey_id)`. Both follow from the trip's id, so saving and
loading changes neither (`tests/test_weather.gd`).

## When the next stop lies behind

`trip_guide.behind(heading)` notices it, and once the truck stands still the action button shows
TURN ROUND. The truck is put facing the other way in its own lane; oncoming traffic is asked to wait first
(`tests/test_turn_round.gd`).

## Money (tools/measure_economy.gd: always the best offer, no extra coins, no hired drivers)

About 1,900 coins and 17 minutes a trip. New trucks in order of buying:

| Truck | Price | Trips | Hours |
| --- | --- | --- | --- |
| Mini Truck | 14,000 | 8 at 12,000, so 9 to 10 | 2.5 |
| Cargo 4x2 | 16,000 | 17 | 4.8 |
| Fuel Tanker | 28,000 | 33 | 9.2 |
| Animal Food Truck | 22,000 | 44 | 12.6 |
| Dairy Truck | 25,000 | 56 | 16 |
| Water Truck | 24,000 | 68 | 19 |
| Summit Hauler | 48,000 | 92 | 26 |

All upgrades cost 12,550 (small trucks), 21,335 (two axles) and 32,630 coins (three axles).
Quick play missions pay a little less a minute than career missions (87 against 113).

A hired driver brings 30 to 42 percent of a job's pay, about 1,000 coins a trip, and works only
while the player drives, so the phone's clock cannot be used to cheat.

## Before a public build

`TestTools.on()` must be false: use a release export, or set `TestTools.PUBLIC` to true. Then the
pretend ads, the coin packs and the test money do not exist (`tests/test_extra_coins.gd`).
`tools/build_android.sh` sets it by itself for a public build: with `PUBLIC_BUILD=true`, or when the
build workflow runs with "publish" ticked. It puts the file back afterwards.

## Playing it through without hands

`tools/play_through.gd` drives whole missions with gas, brake, steering and the action button, from
the menu offer to the pay, and prints one line per mission. `over=1` picks missions through tunnels, `turn=1`
turns round inside each, `save=1` saves half way, `trouble=fuel,repair` empties the tank and breaks the truck on the way. `tools/play_career.gd` plays a new career
(refused job, upgrade, truck, body, driver, roadside help). `tools/play_city.gd` drives for a long time
in the busy city with automatic graphics on. They are slow; the test suites stay the quick check.

## Models that code still builds

The three open trucks (Trail Pickup, Cargo 4x2, Summit Hauler), the cabin seen from inside, the
hose at pumps and dairies, a few kinds of goods without a free model
(tarpaulin, straps, pipes), the houses, trees and rocks of the plain land, road boards, bridge
signs, the tunnels and their mouths. Everything else is a free model.

## Not tested yet

Nothing here has run on a phone: speed with animals and people, the file window for own songs, and
whether the phone's music app keeps playing beside the game.
