# Parts and upgrades: real trucks, other games, our numbers

Researched 2026-12-31. [n] = source at the end. "Not found" = no source read in this pass; do not treat it as zero.
"Judgement" = a game-design number with no source. Our numbers come only from `scripts/part_service.gd`; `truck.gd` was not read.
Real figures are for heavy (Class 8) trucks, so they are only a guide for smaller ones.

## Upgrades (level 5 = maximum)

| Upgrade | Real effect | Other games | Ours at level 5 | Verdict |
|---|---|---|---|---|
| engine | Tuning alone: up to +20 % power, up to +30 % torque, 2–15 % less fuel (tuner's own maximum claims) [1]. Turbo or engine swap: not found | SnowRunner: more power for loads and hills, but more fuel used [2]. Truckers of Europe 3: engine and gearbox upgrades give more power for hard terrain [3] | Power +60 %, speed +17.5 % (0.12 and 0.035 a level) | Keep. More than a tune, closer to a bigger engine. The two match each other: 1.6^(1/3) = 1.17 if air drag dominates |
| brakes | Stopping distance from 96.6 km/h, loaded, dry: discs on all axles −20 %, discs on steer axle −12 %, larger steer drums −10 % [4]. Fade and retarder: not found | Upgrade effect: not found | Force +55 % (0.11). Ideal distance −35 % if tyres do not limit it | Adjust: 0.07 (force +35 %, ideal distance −26 %). An exact match to discs is 0.05 (−20 %) |
| tyres | Size of grip, compound, rolling-resistance and load gains: not found | SnowRunner: tyre type (highway, all-terrain, off-road, mud, chains) decides handling on each surface [2] | Grip +25 % (0.05) | Keep. No evidence for another number |
| suspension | Size of roll and load-sag gains: not found | SnowRunner: raised suspension clears rocks and deeper water but tips more easily [2] | Bump shock −38 % (0.12) | Keep 0.12, add less body roll: 4 % a level (judgement) |
| durability | Size of reinforcement gain: not found | Truckers of Europe 3: a chassis swap can add power and stability [3] | Crash damage −38 % (0.12) | Keep |
| fuel_capacity | Not found | SnowRunner lists a tank as a frame add-on; the page gives no effect [2] | Range +50 % (0.10) | Keep |
| cargo_capacity | Not found | Not found | Load +50 % (0.10) | Keep. More load already adds tyre, gearbox, suspension and chassis wear |

## Wearing parts

"Ours" = km until 40 % wear (service) on a smooth level road: half load, half engine load, no cornering, no upgrades.
Our intervals are deliberately compressed, so compare the order of the parts, not the kilometres.

| Part | Real life | Driver notices | Ours | Verdict |
|---|---|---|---|---|
| tyres | Km: not found. Replace at 4/32 in (3.2 mm) tread on steer axle, 2/32 in (1.6 mm) on drive and trailer [5] | Uneven wear [5]. ETS2: less traction and handling, worst in the wet and on gravel [6] | 77 km; bends, load and rough roads add more | Keep 0.40. Wet penalty: suggestion 3 |
| brakes | No fixed interval, depends on duty: motorway or town [5]. Km: not found | Uneven pads or shoes, air leaks, heat damage [5] | About 180 empty stops from 80 km/h; load and hills add more | Keep 0.0009. Wear by heat, not by km, fits the real pattern |
| engine | Oil filter each 24,000–80,000 km [5]. Rebuild near 1,207,000 km, sooner in harsh use [7] | Overheating is a warning sign [5]. ETS2: less power, stalls, some gears lost [6] | 293 km | Keep 0.13. "Service" = oil and filters, "replace" = rebuild |
| transmission | Fluid and filter on the maker's schedule [7]. Km for gearbox or clutch: not found | Clutch: slips under load, grinding, burning smell [5]. ETS2: less power, some gears lost [6] | 366 km, less with gear changes (0.006 % each) | Keep 0.08 |
| suspension | Dampers: no fixed distance, inspect at each service [5] | Worse ride, uneven tyre wear, steering vibration [5] | 280 km | Keep 0.11. Tyre link: suggestion 4 |
| steering | No fixed distance; tie-rod ends and king pins are commonly replaced [5] | Vibration, looseness [5] | 667 km | Keep 0.06 |
| chassis | Not found | ETS2: crashes damage it; the truck tips more easily in hard turns [6] | 1,026 km | Keep 0.03 |
| bodywork | Not found | ETS2 cabin: crashes damage it; electrical faults follow [6] | 2,667 km | Keep 0.015 |
| fuel_system | Fuel filters on a schedule similar to oil filters [5] | Neglected filters: more fuel used, shorter engine life [5] | 800 km, so far later than the engine | Adjust: 0.05 to 0.12 (333 km, close to the engine) |
| cargo_platform | Not found | ETS2 trailers: only the wheels wear with distance [6] | 1,250 km | Keep 0.04 |

Cost: the ETS2 wiki reports about €625 for each 1 % of damage [6]. Our `price()` also grows in a straight line with wear, times 1.6 from 75 %. Keep.

## Suggestions, best first

Check `truck.gd` first: an effect in 3, 4 or 5 may already exist there.

1. `BRAKE_FORCE` 0.11 to 0.07. Level 5 is still clearly felt, but nearer to the best measured real gain.
2. `fuel_system` rate 0.05 to 0.12, so fuel filters come due about when engine oil does.
3. Worn tyres lose 1.5 times as much grip in rain or on gravel as on dry asphalt (factor is judgement).
4. Worn suspension wears tyres faster: tyre wear × (1 + 0.25 × suspension wear / 100) (0.25 is judgement).
5. Suspension upgrade also cuts body roll by 4 % a level, 20 % at level 5, and shows it in the garage note (judgement).
6. Service leaves 3 % permanent wear each time, up to 15 %; replacement clears it (numbers are judgement). ETS2 1.49 also separates permanent wear from damage [6].

## Not found in this pass

- Km life of tyres, brake linings, clutch, dampers and steering parts; brake fade; retarder effect; tyre grip and suspension gains.
- Upgrades or wear in Universal Truck Simulator, Hill Climb Racing and MudRunner; anything specific to American Truck Simulator.
- SnowRunner damage rules; wear and service in Truckers of Europe 3 (its guide does not cover them); ETS2 wear thresholds and km rates.

## Sources

1. https://alttune.com/trucks (seller's claims)
2. https://www.gamepressure.com/snowrunner/vehicle-adaptation/z1d53e
3. https://www.levelwinner.com/truckers-of-europe-3-beginners-guide-tips-tricks-strategies/
4. https://www.nhtsa.gov/sites/nhtsa.dot.gov/files/doths809700.pdf
5. https://www.rushtruckcenters.com/blog/2026/2/what-are-the-most-commonly-replaced-truck-parts
6. https://trucksimulator.wiki.gg/wiki/Damage (community wiki)
7. https://www.fleetmaintenance.com/in-the-bay/article/53058171/servicing-and-warranties-for-older-trucks

## Decided for v0.6 (coordinator)
- Taken: brake force 8 % per level (was 11), fuel system wears 0.12 % per km (was 0.05), worn tyres lose half as much grip again on wet or loose ground, worn suspension wears tyres up to 25 % faster.
- Left for group B: stiffer springs that cut body roll, and permanent wear that service cannot remove.

## Coming with branch v0.8-service-centres (not joined)

Every upgrade shows on the truck and can be bought at a workshop on the road. `scripts/truck_parts.gd` there hangs parts on named attachment points: `roof`, `front_top`, `cab_half`, `cab_back`, `nose`, `bumper`, `chassis`, `tank`, `stack_x`. **Every new realistic truck needs these points** (PLAN.md P06.11, P17B.4). Grip of worn tyres on soft or wet ground never falls below 0.45 there. Full page: docs/SERVICE_CENTRES.md on that branch.
