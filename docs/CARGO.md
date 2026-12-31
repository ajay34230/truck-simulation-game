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

Not built here: realistic goods, cover cloth, tank model and sounds (realism phase); water as a career job (free drive only); loading and unloading scenes (group D).
