# Mountain career, garage and journey saves

## Career state

`MountainEconomy` retains the first version's coin balance, selected contract, owned trucks, legacy upgrade baseline and control/quality preferences. A version-two config adds XP, total distance/cargo/time/coins, recent delivery history (80 latest items), lifetime achievements, vehicle condition, paint colors, independent component levels and run preferences. Existing v0.1 saves migrate safely; the old `complete()` reward formula and `upgrade()` API remain callable.

A new career begins with the Trail Pickup and 400 coins. Career level thresholds are 250 XP, 750 XP, 1,500 XP and progressively higher. Completion logs include contract and truck, cargo condition, distance, time, fuel, damage, delivered reward, XP and the reward breakdown. Rewards account for cargo integrity, damage, fuel, clean-delivery bonus, delivery-time bonus, and the run's locked difficulty/simulation multiplier; valid delivery completion must be within 35 metres of the configured contract endpoint when a journey ID is used. Quick Drive is a practice mode: it must never call career delivery rewards.

Upgrade components are engine, brakes, suspension, tyres, fuel capacity, cargo capacity and durability; each tops out at level five. An old all-component upgrade level is a compatibility baseline, while new individual upgrades add to a specific component without altering the others. Custom paint accepts a six-digit RGB hexadecimal color, normalizes it to lowercase, and requires ownership. A sale yields 62% of the vehicle's base value plus 25% of actual upgrade investments, less a damage-based discount, then resets the sold truck's upgrades and appearance. The free starter is never sellable. Repairs cost according to damage and vehicle value and require sufficient coins. Vehicle damage is persistent and cannot be reduced by recording a lower condition; the explicit repair function clears it.

`career_data()` supplies a UI-ready dictionary of current level, XP, next threshold, XP progress, stats, recent history, and all milestones (unlocked state included). `truck_catalog()` returns base/current cargo capacity, owned state, color, available palette, damage, condition, sale/repair prices, and the component level/price maps. `upgrade_stats(i)` supplies the effective levels plus color for the truck subsystem.

## JourneyStore

A separate `JourneyStore` (RefCounted) manages three local slots, numbered 0–2 internally and displayed 1–3. The canonical snapshot dictionary includes:

- Required: `phase` (`pickup`, `drive`, `quick`, `quick_drive`), `truck_id`, `journey_id`, `distance_m`, `run_rules`, and delivery `contract_idx`. Quick Drive uses -1 for the contract.
- Run rules must include `difficulty`, `fuel_sim`, `vehicle_damage`, `cargo_damage`, `traffic_density`, `steering_assist`, `reward_multiplier`. They are preserved as the locked rules for the run.
- Optional: destination, fuel, damage, cargo condition/weight, lateral offset, signed speed, elapsed and active time, heading error, camera mode, headlights, rollover, paused, free orbit, recovery checkpoint, simulation multiplier, and bounded JSON-native `quick_config`.
- A journey identifier is 8–96 ASCII alphanumeric characters (hyphens, colons, underscores allowed). Completed journey IDs are recorded in career state and cannot award coins again, even if an earlier journey snapshot is copied into another slot.

Snapshots have a versioned envelope, SHA-256 integrity digest and saved timestamp. Malformed fields, mismatched contract cargo/distance, out-of-range numbers, invalid phases/ID, unexpected types, corrupt digest, oversize files and unsupported versions are rejected. Writes use a temporary file and rename replacement; failed validation leaves existing slots intact. `load_snapshot(slot)` returns a normalized dictionary or empty dictionary; `has_valid(slot)` verifies integrity and all fields; `slot_info()` provides status/title/timestamp/route progress for each slot.

Export/import operates through the app's local data folder (`user://mountain_journey_exchange_1.json`, etc.). `export_slot(slot)` copies a verified envelope to its matching exchange path and `import_slot(slot)` verifies that exchange file before restoring it. On desktop users can copy the files between app data folders; Android's app sandbox limits direct file-manager access. This is a local offline exchange workflow, not cloud sync or a native Android share picker. The checksum detects accidental corruption; the app is not designed as a tamper-resistant online economy.

Career reset clears progression, coins, XP, garage upgrades, history, milestones and completed journey IDs while keeping device preferences. The main game should separately delete all journey slots after explicit confirmation.

## Validation

Godot 4.8 headless, isolated user-data directory: checked first-run reset, truck purchase, individual vs legacy upgrade independence, six-digit paint validation, non-decreasing recorded damage, paid repair, default reward compatibility, duplicate ID refusal, incomplete-route refusal, save/reload, and resale protection for the starter. Checked journey slot save/reload, rules preservation, local export/delete/import, invalid snapshot rejection without overwrite, Quick Drive configuration round trip, malformed-file status and slot deletion. All 19 checks passed. These are logic/persistence checks, not Android-device performance or OS share-dialog validation.
