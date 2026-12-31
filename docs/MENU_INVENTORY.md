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
| Tighten load, cover load, take cover off (truck stopped) | Pause > Trip, or the action button when needed | `cargo_work` | Works |
| Free drive load: food, furniture, machinery, drinking water | Jobs > Free drive | `quick_start` payload `cargo_type` | Works |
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
10. A change saves and shows at once, also in the middle of a trip. After a heavy graphics change an Undo button stays on the settings page, and if the app dies within 12 seconds the next start goes back to the old graphics.
11. Pause > Graphics: four levels, Shadows and Battery saver in a low bar with the road visible above it. The trip is not touched.
12. Pause: one big RESUME, then Map, Trip, Truck, Graphics, Settings, then Save, Recover, Restart, Abandon, Main menu.
13. Android back: closes a dialog, then goes one level up; on Home it asks before exit; while driving it pauses.
14. Driving: gauge with real speed, gear and RPM; D / N / R selector; icon buttons for pause, camera, lights, horn, recover.
15. Placeholders to build: map stops and truck position, tilt steering, controller with remapping, music, wind and rain sound, Hindi, high contrast, save code that can leave the phone, real version text.
16. Not built: Realistic graphics, which waits for the owner.

## C. After the change (M03 to M06)

First level: 5 choices. DRIVE, Jobs, Garage, Profile, Settings. The checks below run in tests/test_simple_menu.gd, which presses the real buttons.

| Old page or action | Where it is now | Status |
|---|---|---|
| Continue journey | Home > DRIVE (the button names the trip) | Works |
| New game, Reset career | Settings > More > New game | Works |
| Quick drive and its 9 options | Jobs > Free drive | Works |
| Career, delivery history | Profile > Career | Works |
| Difficulty | Jobs > Jobs, and Settings > Game | Works |
| Contracts | Jobs > Jobs (choose, then START) | Works |
| World map | Jobs > Map; during a trip Pause > Map | Works; real depots, bridges, limits and delivery points, live truck position, "Drive here" |
| Garage: preview, use, buy, sell | Garage, under the truck | Works |
| Garage: upgrades, repair, paint | Garage tabs Upgrade, Repair, Paint | Works |
| Achievements | Profile > Awards | Works |
| Profile, owned trucks, farthest route | Profile > Driver | Works |
| Help | Settings > More > How to drive | Works |
| Credits, Privacy | Settings > More > About & privacy (one page, real version number) | Works |
| Exit | Settings > More > Exit game, or Back on Home | Works |
| Save, load, delete, export, import | Settings > More > Saved trips (export and import are now Make / Restore backup) | Works |
| Pause: resume, save, recover, restart, abandon, main menu | Pause (Abandon is now "Give up job") | Works |
| Delivery details, restraint | Pause > Trip | Works |
| Truck status | Pause > Truck | Works |
| Results | After a delivery | Works |
| All 56 old settings | Settings > Controls, Graphics, Sound, Game, Screen; rare ones under Advanced | Works; same ids and defaults |

### Placeholders built

| Was | Now |
|---|---|
| Invented map stops | Read from the world and the job list |
| Truck missing on the trip map | Green dot at the real position |
| RPM not shown | Gauge with the truck's own RPM, gear and redline |
| Reverse only by holding the brake | D / N / R buttons; the old way is Settings > Controls > Going back |
| Android back closed the game | One step back everywhere; asks before exit |
| Menu buttons refused focus | Keyboard and controller can move through every page |
| Tilt steering | Settings > Controls > Steering > Tilt phone. Needs two project.godot lines, see below |
| Controller and remapping | Sticks and triggers drive; 7 actions can be moved to other buttons |
| Music, environment sound | Original road music, wind that follows speed, rain that follows weather |
| Languages | Complete Hindi for menus, settings, help, results and driving messages |
| More assistive features | Strong contrast |
| Export that could not leave the phone | Trip code to copy and paste |
| Full save slots stopped a new job | Offers to replace the oldest trip |

New setting ids: `reverse_mode` `tilt_sensitivity` `music_volume` `ambience_volume` `high_contrast` `language` `pad_action` `pad_handbrake` `pad_horn` `pad_camera` `pad_reverse` `pad_lights` `pad_recover`.

### Still open

| Item | Why |
|---|---|
| Realistic graphics | Waits for the owner's approval |
| Tilt sensor on Android | Godot reads it only with `input_devices/sensors/enable_accelerometer=true` in project.godot; until then the wheel on the screen is used and the page says so |
| Other languages (Spanish, French, German, Portuguese, Arabic, Russian, Japanese, Chinese) | Each needs a full text table and a review by a speaker; Arabic also needs right-to-left pages. They are not shown |
| Road signs in the 3D world | Stay in English (distance, bridge and destination boards in mountain_world.gd) |
| Manual gear choice | Needs a new function in truck.gd |
| Phone checks | Touch size, tilt, controller, sound and Hindi font were not tried on a real phone |
| `GameUI.show_menu()` | Old v0.1 menu kept only for its public API; no button opens it. Its list still has a disabled "Realistic (future)" row |

## Added in v0.8: service centres

| Page / action | Where | Action id | Status |
|---|---|---|---|
| Work list: repair, upgrade, paint, style | inside a service centre | `service_toggle` `service_all` `service_start` `service_leave` | Works |
| Skip the work scene | same | `service_skip` | Works |
| Find service centre, Stop leading me | Pause | `service_guide` | Works |
| Tow to service | roadside help page | `tow` | Works |
| Service centres in the legend | big map | - | Works |
| Wheels, roof lamps, sun visor, mud flaps | Garage > Paint, and in a centre | `extra` | Works |

## Added in v0.8: the simpler menu (his words: "make the menu more simpler and very beautiful too, still options are confusing, and menu lagging too too much")

First level: one big **PLAY**, then **Garage**, **Map**, **Settings**. The coins at the top right open the profile. The trip that waits is named under PLAY.

PLAY opens three cards, each with a picture and one line:
1. **Continue** (a saved trip) or **Next job** (the first open offer that fits an owned truck): starts at once.
2. **Choose a job**: tabs All jobs and Short jobs.
3. **Free drive**.

| What | Where it was | Where it is now |
|---|---|---|
| Jobs hub | first level | PLAY > Choose a job |
| Quick play | Jobs > Quick play | PLAY > Choose a job > Short jobs |
| Free drive | Jobs > Free drive | PLAY > Free drive |
| Start point, cargo, load, traffic, fuel use, damage of a free drive | Free drive | Free drive > More options |
| Difficulty | Jobs, beside START | Choose a job > More options, and Settings > Game |
| Map | Jobs > Map | first level > Map |
| Profile (Career, Company, Awards, Driver) | first level | the coins at the top right |
| Garage, Settings, Pause, Service | same | same |

Nothing was taken away: `tests/test_simple_menu.gd` presses every button and finds every old action, in English and Hindi.

Behind the pages stands a still picture (`assets/realism/pictures/menu_background.jpg`). The 3D world is off and stopped, and the screen is drawn again only when something on it changes (`scripts/menu_calm.gd`). The garage draws its truck when it changes, not all the time. While paused, the last picture of the road stays.
