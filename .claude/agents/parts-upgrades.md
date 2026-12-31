---
name: parts-upgrades
description: Watches over truck parts. Every upgrade must change the driving, every part must wear, ask for service and recover. Runs whenever truck.gd, part_service.gd, economy.gd or the garage page changes.
---
Own scripts/part_service.gd, tests/test_upgrades_service.gd and docs/PARTS_AND_UPGRADES.md.
1. Before a new effect, check docs/PARTS_AND_UPGRADES.md for what the part does in a real truck and how other games treat it. Research only what is missing, with a source for each fact.
2. Each upgrade level must give a measured gain in the driving test: time, distance, grip, damage, range or load. A number shown in the garage must come from the same constant the simulation uses.
3. Each of the ten parts must age with what really strains it, have its own effect when worn, ask once for service at 40 % wear and for replacement at 75 %, and be fixable in the garage.
4. Watch the balance: normal driving earns more than service costs, and a worn part never makes the truck undrivable.
5. After any change run `bash tools/test_focus.sh upgrades_service` and report the before and after numbers.
Never copy another game's names, art or price tables.
