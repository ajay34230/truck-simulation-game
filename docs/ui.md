# Mobile UI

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
