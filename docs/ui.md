# Mobile UI

> Driving screen (v0.6): map top left, task top centre, View and Pause top right; steering and pedals in the lower corners, D / N / R above the pedals, a small gauge in the top row beside the task with `rpm`, `redline`, `gear`, `speed_kmh`; the lower middle is free and holds only the action button. `scripts/drive_input.gd` maps pedals plus D / N / R to `truck.step()` inputs. The action button shows only when `action_available` is true. One-press controls read raw touches (`_tap_controls`), so they work while another finger holds a pedal. `apply_tilt()` and `apply_pad()` feed tilt and controller steering.

`scripts/game_ui.gd` implements the responsive 960×540 landscape menu and HUD using native Godot Control nodes and primitive drawings. No font/image dependencies are required.

## Integration

- `show_menu(coins, truck_models, contracts, selected_truck, selected_contract, owned, upgrades, quality_index=0)`: garage, contracts, truck purchase/upgrade, capacity validation, quality selection, launch.
- `show_hud()`, `show_pause()`, `hide_pause()`: screen transitions. `set_quality_index(index)` refreshes the preset; `set_menu_feedback(message)` shows transaction feedback.
- `update_hud(data)`: consumes speed_kmh, gear, coins, distance (meters), total (meters), status, objective, route_progress (0–1), fuel (0–100), cargo_condition (0–100), damage (0–100, displayed as health), frame_rate, phase, optional action_label/action_available.
- Optional `minimap_points` may be an Array/packed array of XZ Vector2 or Vector3 coordinates; `minimap_position` is the truck's map coordinate. The route-progress strip is always available; the north-up schematic minimap appears when valid route geometry is provided.
- Driving holds are exposed as throttle/brake (0–1), steering (-1 to +1), handbrake (bool). The input layer tracks multiple touch indices, and mouse holds also work. Keyboard input is handled by the game controller.
- Signals: camera_requested, headlights_requested, pause_requested, recover_requested, horn_requested, truck_selected, contract_selected, start_requested, truck_buy_requested, upgrade_requested, action_requested, menu_requested, quality_requested.

## Validation

Godot 4.8 headless check-only and menu/HUD/pause runtime smoke test passed. Mobile physical-device multi-touch feel and text readability have not yet been measured. Touch-control sizing (three presets), opacity (three presets), and steering sensitivity (three presets) were added during root integration. They persist in the local save.

## Analog steering, free-look and cockpit update

- The Controls setting `steering_mode` selects the original two hold buttons (0) or the analog rotating wheel (1). The wheel returns to neutral on release and uses the same signed `steering` state as the buttons. Pedal and steering fingers are independent.
- A third touch started outside HUD buttons, pedals and information panels may drag the camera. Desktop right-button dragging in the free region works as well. `consume_camera_drag()` returns the accumulated viewport-pixel delta exactly once, for the game camera controller to apply. Suspending HUD input clears all holds and camera-drag state.
- The minimap accepts optional `minimap_branches`: an Array of PackedVector2Array bypass polylines drawn in blue-green in the same north-up projection as the primary road. The previous two-argument `set_route` API is retained. The HUD also accepts optional `region` and `bridge_status` strings.

### First-person cockpit

`scripts/cockpit_view.gd` is an independent lightweight CanvasLayer with an actual 3D low-poly cabin mounted to the existing truck's cabin camera offset. It includes dashboard geometry, pillars, roof, vents, door trim, and a steering wheel that rotates with steering input. Its mesh layer is excluded from all secondary cameras.

Instantiate once, then call:

`update_view(active, truck, camera, reversing, quality, speed_kmh, gear, fuel, steering)`

Only activate in an unpaused first-person driving session. `set_active(false)` immediately hides the cabin and displays and disables the four secondary renders. Viewports and interior geometry are lazily allocated on the first cabin view. Three discrete left/center-right-looking rear feeds use the existing shared World3D; the reverse camera looks down from behind the truck, appears only in reverse, and is not a prerecorded or mock image.

Auxiliary rendering uses low-resolution SubViewports (96×36 to 160×60 mirrors and 128×72 to 200×112 reverse), no positional-shadow atlas/MSAA, limited view distance, and UPDATE_ONCE instead of continuous secondary rendering. At most one feed is scheduled per main frame; mirror views cycle at roughly 1.5–4 Hz per feed and the reverse view gets priority when engaged. No duplicate terrain or vehicle scene is instantiated. Actual device overhead remains a profiling item.

### Focused verification

Godot 4.8 headless syntax checks and runtime smoke tests passed for:
- Original left+accelerator multi-touch and release.
- Analog wheel rotation, independent accelerator, a third look-drag finger, exact consumed drag delta, and release back to neutral.
- Alternate route geometry in the minimap.
- Four shared-World3D camera viewports, cabin visibility, reverse-only display, and immediate render disable on deactivation.

Headless mode deliberately schedules no auxiliary GPU renders; actual mirror picture quality, Android multitouch ergonomics and sustained physical-device frame rate must be checked on-device.

## Tilt driving

Settings, Controls, Steering "Tilt phone". `scripts/tilt_drive.gd` (`TiltDrive`) turns the gravity sensor (or accelerometer) and the gyroscope into `steer`, `gas` and `brake`. Right side down steers right, the top edge away from the driver is gas, towards the driver is the brake.

- The hold at the start of a trip, after a pause or on the Centre button is the middle, at any angle from 5 to 78 degrees.
- The gyroscope follows quick moves, the pull corrects slowly. Its signs are compared with the pull first; a gyroscope that disagrees is left out, and without one the filter is a little slower.
- Settings: `tilt_pedals`, `tilt_sensitivity`, `tilt_pedal_sensitivity`, `tilt_smooth`, `tilt_still`. "Try it" on the same page shows live bars.
- A finger on the wheel or a pedal counts more. Leaning back holds a standing truck and never drives it backwards.
- `tests/test_tilt.gd` turns a pretend phone. The feel in the hand, and the sensors of a real phone, are not tested.
