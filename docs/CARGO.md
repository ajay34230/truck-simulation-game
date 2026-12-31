# Cargo rules (v0.7)

All values are game estimates. Code: `scripts/cargo_manifest.gd` (rules, no nodes), `scripts/cargo_body.gd` (plain picture), `main.gd` (buttons and timed work), `truck.gd` (weight). Test: `tests/test_cargo_care.gd`.

| Part | Rule |
|---|---|
| Holding | friction + tie-down strength x tension, in g. Food: untied 0.42, rope 0.56, net 0.66, straps 0.78, chains 0.90, container 1.22 |
| Loosening | falls with metres, roughness, hard bumps and sliding, toward a floor (rope 35%, net 45%, straps 50%, chains 70%). Asks for tightening below 70%. A load tightened again holds longer |
| Sliding | starts when braking, turning or a slope push harder than the holding value. Outward in a turn, forward under braking. Hitting the headboard breaks goods |
| Falling | past 83 cm aside; at most 16 piles on the road, goods at one place share a pile; at most three throws in one rollover |
| Weight | the shifted load moves the centre of gravity, wheel loads and the tipping point |
| Liquid | only the part-full tank surges (worst near two thirds, about 0.6 Hz sideways). Hard hits and rollovers leak; leaked liquid is gone |
| Rain | open goods soak by weather and kind of goods, damaged first, then ruined. A tied cover keeps out 97%, less when loose. A wet deck holds less |
| Work | truck stopped: tighten 3 s (5 s with restacking), cover 4 s. Driving off stops it. Items over 50 kg stay where they slid; Recover centres them |
| Pay | fixed fee + full pay for good items + 40% for damaged. Nothing usable: no pay. Hiring a container for goods that do not normally travel in one costs 8% |
| Saves | new fields are optional, so v0.6 saves load tight, dry and uncovered |

Not built here: realistic goods, cover cloth, tank model and sounds (realism phase); water as a career job (free drive only); people and forklifts at the depot (realism phase).

# Loading and delivery (group D)
`scripts/dock.gd` holds the rules, `main.gd` moves the weight and pays, `front_menu.gd` shows the plan. Test: `tests/test_delivery.gd`; pictures: `tools/shoot_delivery.gd`.
1. Stop in the green zone: within 16 m, 2 m of its middle, straight, still. Backing in counts. A short line says what is wrong.
2. The plan shows goods, items, weight, the truck's total weight and how many bridges on the way are too weak.
3. Loading takes 4 to 14 s. The weight grows item by item. Driving off stops it and leaves the goods at the depot.
4. Goods come aboard untied (tension 0.4). TIE DOWN takes 3 s; whoever drives off without it has a loose load.
5. At the end the receiver checks (2.5 s), says how many are good, damaged and missing, then unloads. Payment happens once, after the last item.

## Trips with several stops
A job may carry `stops`, in driving order: `[{"name","s","action","items"}]`. `action` is "deliver" (default) or "collect"; `items` may be left out, then what is left is shared evenly. The last stop gets everything still aboard and the job is paid there, once.
- Fuel tanker or feed truck: load at the depot, deliver at each stop. Milk round: the first stops collect, the last one delivers; the truck leaves the depot empty.
- `cargo_manifest.gd` keeps goods aboard, handed over, waiting and lost apart, so the sum never changes. `totals()` is the bill for the pay function.
- A saved trip keeps `stop_index` and these counts. `s` is metres along today's road; a road network must translate its places in `Dock.stops()` and `_dock_block()`.
Test: `tests/test_delivery_stops.gd`.
