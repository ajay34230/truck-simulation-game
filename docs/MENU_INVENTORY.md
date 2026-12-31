# Menu inventory

Status is decided from what the code does, not from the label.
Works = does what it says. Partly = does less than it says. Placeholder = only a promise or a wrong label.

## A. Before this change (v0.6 checkpoint, commit e1b63b6)

First level: 11 side buttons (Home, Career, Contracts, World map, Garage, Achievements, Profile, Settings, Help, Credits, Exit) plus 4 buttons on Home = 15 choices.

### Pages and actions

| Page / action | Where it was | Action id | Status |
|---|---|---|---|
| Continue journey (newest save) | Home | `continue` | Works |
| New game (reset, with confirm) | Home | `new_game` | Works |
| Quick drive | Home > Quick drive | `quick_start` | Works |
| Quick drive options: truck, region, start, cargo, traffic, weather, time, fuel, damage | Quick drive | `quick_start` payload | Works |
| Next delivery shortcut | Home | `navigate contracts` | Works |
| Career totals, XP bar, delivery history | Career | - | Works |
| Difficulty | Career, Settings | `difficulty` | Works |
| Job list and start | Contracts | `start_contract` | Works |
| Choose a job without starting | no button | `select_contract` | Partly: handler with no button |
| Change truck | Contracts > Garage | `navigate garage` | Works |
| World map region | World map | `map_region` | Partly: shows the road, no way to drive there |
| World map checkpoints | World map | - | Placeholder: same invented stops at 33% and 66% in every region |
| World map position during a trip | Pause > World map | - | Placeholder: the truck was not shown |
| Truck preview, choose, buy, sell | Garage | `preview_truck` `select_truck` `buy_truck` `sell_truck` | Works |
| Full repair, component repair | Garage | `repair_truck` `repair_component` | Works |
| 7 component upgrades | Garage | `upgrade_component` | Works |
| 9 paints | Garage | `color_truck` | Works |
| Achievements | Achievements | - | Works |
| Driver profile | Profile | - | Works |
| Help | Help | - | Works |
| Credits, privacy, version | Credits | - | Partly: showed 0.4.0 and v0.1, project is 0.5.0 |
| Exit with confirm | Exit | `exit` | Works |
| Pause: resume, save, restart, recover, abandon, main menu | Pause | `resume` `save_journey` `restart_delivery` `recover` `abandon` `main_menu` | Works |
| Delivery details, cargo restraint | Pause > Delivery details | `secure_cargo` | Works |
| Truck status | Pause > Truck status | - | Works |
| Results: next contract, garage, main menu | After a delivery | `next_contract` `garage` `main_menu` | Works |
| Save slots 1-3: save, load, delete | Settings > Save & storage | `save_journey` `load_journey` `delete_journey` | Works |
| Export / import slot | Settings > Save & storage | `export_slot` `import_slot` | Partly: writes a private app file that a player cannot reach on Android |
| Reset career | Settings > Save & storage | `reset_career` | Works |
| Unknown page | front_menu fallback | - | Placeholder text "not available in the trial" (no button led there) |
| Unknown settings action | main.gd fallback | - | Placeholder text "unavailable in Mountain Edition" (no button led there) |
| Android back button | everywhere | - | Placeholder: closed the game from any page |
| Keyboard / controller focus in menus | front menu | - | Placeholder: buttons refused focus |

### Driving screen

| Control | Status |
|---|---|
| Wheel or left/right buttons, pedals, handbrake | Works |
| Pause, camera (5 views), lights, horn, recover, action button, free look | Works |
| Speed, fuel, cargo, health, coins, FPS, minimap, route strip | Works |
| Gear letter | Works |
| Engine RPM | Placeholder: truck had a value, screen did not show it |
| Direction choice (D / N / R) | Partly: reverse only by holding the brake |

### Settings

| Group | Setting id | Label | Used by | Status |
|---|---|---|---|---|
| Graphics | `weather_quality` | Weather particles | weather_manager | Works |
| Graphics | `cloud_layer` | Animated cloud layer | weather_manager | Works |
| Graphics | `auto_optimize` | Auto optimize | main | Works |
| Graphics | `preset` | Quality preset | main | Works |
| Graphics | `fps_limit` | Frame-rate limit | main | Works |
| Graphics | `render_scale` | Render resolution | main | Works |
| Graphics | `view_distance` | View distance | main | Works |
| Graphics | `vegetation_density` | Vegetation density | main | Works |
| Graphics | `shadows` | Realtime shadows | main | Works |
| Graphics | `brightness` | Brightness | main, weather_manager | Works |
| Graphics | `battery_saver` | Battery saver | main, weather_manager | Works |
| Graphics | `fps_counter` | FPS counter | game_ui | Works |
| Controls | `steering_mode` | Steering control | game_ui | Works |
| Controls | `steering_sensitivity` | Steering sensitivity | main | Works |
| Controls | `brake_sensitivity` | Brake sensitivity | main | Works |
| Controls | `accelerator_sensitivity` | Accelerator sensitivity | main | Works |
| Controls | `invert_steering` | Invert steering | main | Works |
| Controls | `button_size` | Button size | game_ui, main | Works |
| Controls | `button_opacity` | Button opacity | game_ui, main | Works |
| Controls | `left_handed` | Left-handed controls | game_ui | Works |
| Controls | `steering_assist` | Auto-steer (optional) | main | Works |
| Audio | `master_volume` | Master volume | main, weather_manager | Works |
| Audio | `engine_volume` | Engine volume | main | Works |
| Audio | `horn_volume` | Horn volume | main | Works |
| Audio | `mute` | Mute all audio | main, weather_manager | Works |
| Gameplay | `difficulty` | Difficulty | front_menu, main | Works |
| Gameplay | `fuel_sim` | Fuel simulation | main | Works |
| Gameplay | `vehicle_damage` | Vehicle damage | main | Works |
| Gameplay | `cargo_damage` | Cargo damage | main | Works |
| Gameplay | `road_condition_sim` | Road condition simulation | main | Works |
| Gameplay | `vehicle_wear` | Component wear | main | Works |
| Gameplay | `cargo_movement` | Cargo movement | main | Works |
| Gameplay | `weather_traction` | Weather traction | main | Works |
| Gameplay | `wind_sim` | Crosswind simulation | main | Works |
| Gameplay | `driving_warnings` | Driving warnings | main | Works |
| Gameplay | `traffic_density` | Traffic density | main | Works |
| Gameplay | `tutorial_hints` | Tutorial hints | main | Works |
| Gameplay | `speed_units` | Speed units | game_ui | Works |
| Gameplay | `distance_units` | Distance units | game_ui, main | Works |
| Gameplay | `autosave` | Autosave | main | Works |
| Gameplay | `autosave_interval` | Autosave frequency | main | Works |
| Camera | `default_camera` | Default camera | main | Works |
| Camera | `fov` | Field of view | main | Works |
| Camera | `distance` | External distance | front_menu, game_ui, main | Works |
| Camera | `height` | External height | main | Works |
| Camera | `smoothing` | Camera smoothing | main | Works |
| HUD & display | `hud_opacity` | Display opacity | game_ui | Works |
| HUD & display | `minimap_visible` | Minimap | game_ui | Works |
| HUD & display | `fuel_visible` | Fuel gauge | game_ui | Works |
| HUD & display | `cargo_visible` | Cargo condition | game_ui | Works |
| HUD & display | `damage_visible` | Vehicle condition | game_ui | Works |
| HUD & display | `progress_visible` | Route progress | game_ui | Works |
| HUD & display | `notifications` | Notifications | main | Works |
| HUD & display | `hud_hide` | Hide optional dashboard | game_ui | Works |
| Accessibility | `reduced_motion` | Reduced motion | main, weather_manager | Works |
| Accessibility | `text_size` | Interface text size | game_ui, main | Works |

### Promises found in setting notes

| Promise | Where | Status |
|---|---|---|
| Tilt (gyroscope) steering | Controls note | Placeholder |
| Controller support and remapping | Controls note | Placeholder: no controller input was read at all |
| Music | Audio note | Placeholder |
| Environment sound | Audio note | Placeholder: only thunder existed |
| Hindi and other languages | Language page | Placeholder: page had no option |
| More assistive features | Accessibility note | Placeholder |
| Realistic graphics | Graphics note, old quality list, credits | Waits for the owner's approval (not built on purpose) |

## B. Plan for the simple menu (M02)

Research used: one big start button over the vehicle, few side choices, tabs inside hubs, a D / N / R selector, wheel low left, pedals low right, map upper left (docs/MENU_RESEARCH.md).
Touch size: the 540-pixel-high canvas is about 411 dp high on a common phone, so 48 dp is about 63 canvas pixels. Menu buttons are 64 pixels high.

1. First level has 5 choices: **DRIVE**, Jobs, Garage, Profile, Settings. The live truck stands behind them; coins and level are on top.
2. DRIVE continues the newest saved trip. With no saved trip it opens Jobs.
3. Taps from launch to driving: 1 with a saved trip, 2 for a new job (DRIVE, START).
4. Jobs hub, three tabs: Jobs (list, details, difficulty, START), Free drive (was Quick drive), Map.
5. Garage: truck picker over the live truck; tabs Upgrade, Repair, Paint; buy, use and sell under the truck.
6. Profile hub, three tabs: Career (totals, history), Awards (was Achievements), Driver (was Profile).
7. Settings, six tabs: Controls, Graphics, Sound, Game, Screen, More. Each shows a few common options, then "Advanced".
8. Screen joins the old HUD, Camera, Accessibility and Language groups. More joins saves, Help, Credits, Privacy, New game and Exit.
9. Setting ids, defaults and the save file stay the same; only new ids are added.
10. A change saves at once. Graphics changes that can hurt speed still ask "keep or undo" with a timer.
11. Pause: one big RESUME, then Map, Trip, Truck, Settings, then Save, Recover, Restart, Abandon, Main menu.
12. Android back: closes a dialog, then goes one level up; on Home it asks before exit; while driving it pauses.
13. Driving: gauge with real speed, gear and RPM; D / N / R selector; icon buttons for pause, camera, lights, horn, recover.
14. Placeholders to build: map stops and truck position, tilt steering, controller with remapping, music, wind and rain sound, Hindi, high contrast, save code that can leave the phone, real version text.
15. Not built: Realistic graphics, which waits for the owner.
