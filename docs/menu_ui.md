# Section 21 front menu

> Simple menu (v0.6): the first level is DRIVE, Jobs, Garage, Profile, Settings. Other pages are tabs; docs/MENU_INVENTORY.md section C lists where each one is. Shared look, icons, touch size and text lookup are in `scripts/menu_kit.gd`. `back` is a new action for the screen arrow, Android back, Escape and controller B (`main.gd` `_go_back`). `start_contract` and `quick_start` accept `replace_oldest`. Focus works for keyboard and controller. Where the text below differs, this note is right.

`scripts/front_menu.gd` is a native Godot CanvasLayer (no duplicated 3D viewport or external assets). The menu is sized for the 960×540 landscape canvas. The garage reveals the existing 3D truck in its center panel; selecting a truck thumbnail emits a preview action so the game controller changes the actual truck model.

## API

- `show_home(data)`, `show_page(page,data)`, `show_pause(data)`, `show_completion(data)`, `hide_menu()`
- `show_feedback(text)`, `set_text_size(index)`: compact / normal / large
- Signal `request(action: String, payload: Dictionary)` connects to the game controller.

Pages: home; career; contracts; map/world_map; garage; quick_drive/quick; achievements; profile; help; credits/privacy; delivery_details; truck_status. Settings opens the separate implemented settings overlay using the signal.

## Action payloads

| Action | Payload |
|---|---|
| navigate | page |
| continue | optional slot (default game selects valid saved journey) |
| new_game | confirmed after destructive-action dialog |
| quick_start | truck, start (meters), cargo_kg, traffic, fuel, damage |
| start_contract | index |
| select_truck / preview_truck / buy_truck / repair_truck | index |
| sell_truck | index, confirmed |
| upgrade_component | index, component (engine, brakes, suspension, tyres, fuel, cargo_capacity, durability) |
| color_truck | index, color (catalog palette hex) |
| difficulty | index (Easy, Normal, Hard, Simulation) |
| settings / resume / save_journey / recover / next_contract / garage | empty dictionary |
| restart_delivery / abandon / exit | confirmed |
| main_menu | confirmation when invoked from pause |

The front end uses the economy catalog for capacity, upgrade prices, condition, repair/resale prices and paint palette. Locked vehicles can be previewed without paying; the purchase action remains separate. Contract start buttons are disabled when the current truck cannot carry their cargo. Quick Drive uses only owned vehicles, start checkpoints 0/2500/5800m, cargo mass within capacity, daytime, traffic, fuel and damage options. Realistic/night modes and other regions are not advertised as playable.

The career view consumes real XP thresholds/progress, statistics, achievements and delivery history; the completion view shows success or failure, actual reward and XP, bonus/penalty breakdown, duration, fuel use, cargo and vehicle condition, performance and links to next contract, garage or main menu. The world map draws actual supplied route points and labels schematic checkpoints. In-game subpages return to the pause menu.

## Verification

Godot 4.8 headless syntax and runtime smoke tests exercised every page, all three text sizes, a locked-truck preview signal, successful/failed completion, and button viewport bounds at 960×540. No offscreen non-scrolling buttons were found in those cases. Physical Android display/touch usability is not measured by this test. A separate safe-area helper is integrated by the game controller.
