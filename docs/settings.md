# Settings and local storage (Mountain Edition)

> v0.6: 69 keys on six tabs (Controls, Graphics, Sound, Game, Screen, More); `SettingsManager.COMMON` lists the ones shown before "Advanced". Safe changes save at once; risky graphics changes wait for "Try it" and the 12-second question. New keys: `reverse_mode`, `tilt_sensitivity`, `music_volume`, `ambience_volume`, `high_contrast`, `language` and seven `pad_*` keys. New storage actions: `copy_code`, `paste_code`, `help`, `exit`. Where the text below differs, this note is right.

The settings implementation is divided into two scripts:

- `scripts/settings_manager.gd`: central 47-key schema, defaults, validation, presets, ConfigFile persistence.
- `scripts/settings_ui.gd`: a landscape touch-first categorized settings overlay. It uses the existing game's palette, scrollable category navigation, explicit ON/OFF buttons, selection menus, sliders/readouts, Reset category, Apply, and Cancel. It contains no asset or library dependencies.

## Data contract

The `schema` array contains category dictionaries with `id`, `title`, `description`, `note` and `options`. Every option contains `key`, `label`, `detail`, `kind`, `default` and `risky`, plus slider ranges or enumerated choices. The settings UI is generated from this schema. The manager returns a full valid snapshot from `validated(candidate)`. `set_values(candidate)` accepts a partial or full snapshot and rejects the entire update if any provided key/type/range is invalid. `defaults_for(category)` returns a category's defaults, and `preset_values(index)` provides the graphics preset's dependent values. Unsupported functionality is not implemented as a fake toggle.

| Category | Keys |
|---|---|
| Graphics | `auto_optimize`, `preset`, `fps_limit`, `render_scale`, `view_distance`, `vegetation_density`, `shadows`, `sky_quality`, `reflections`, `smooth_edges`, `cloud_layer`, `weather_quality`, `brightness`, `battery_saver`, `fps_counter` |
| Controls | `steering_sensitivity`, `brake_sensitivity`, `accelerator_sensitivity`, `invert_steering`, `button_size`, `button_opacity`, `left_handed`, `steering_assist` |
| Audio | `master_volume`, `engine_volume`, `horn_volume`, `mute` |
| Gameplay | `difficulty`, `fuel_sim`, `vehicle_damage`, `cargo_damage`, `traffic_density`, `tutorial_hints`, `speed_units`, `distance_units`, `autosave`, `autosave_interval` |
| Camera | `default_camera`, `fov`, `distance`, `height`, `smoothing` |
| HUD & display | `hud_opacity`, `minimap_visible`, `fuel_visible`, `cargo_visible`, `damage_visible`, `progress_visible`, `notifications`, `hud_hide` |
| Accessibility | `reduced_motion`, `text_size` |

Enumerations: difficulty Easy/Normal/Hard/Simulation (0–3); preset Ultra Lite/Low/Medium/High (0–3); FPS limit 20/30/45/60; vegetation Off/Sparse/Full (0–2); traffic None/Low/Medium/High (0–3); button size Small/Normal/Large (0–2); button opacity 45/70/100% (0–2); camera Chase/Cabin/Bumper/Wide (0–3); text size Compact/Normal/Large (0–2). Speed and distance units are metric at index 0, imperial at index 1. Most sliders store fractions or multipliers; view distance is in metres and FOV in degrees. Gameplay simulation-rule changes apply to the next journey rather than changing an existing delivery's rules.

Settings are stored in `user://mountain_settings.cfg`, separately from career and journey files. Missing or malformed individual entries fall back to schema defaults. Invalid syntax on a loaded ConfigFile returns `false` and leaves defaults in memory. Saving serializes to a temporary file and renames it into place only on success. The loading/saving API returns a success flag for the current storage operation.

## Runtime and UI contract

Use `SettingsUI.show_settings(manager, context)` and `hide_settings()`. `is_open()` reports whether the overlay exists. Context supports `in_game`, `slots` (array of dictionaries with `exists`, `summary`), `current_slot`, and `storage_bytes`; `update_context` refreshes the storage page after an operation. `show_feedback(message)` displays action status in the footer. The settings UI's `request(action, payload)` signal allows the application controller to implement actual game behavior instead of hiding persistence inside the visual editor.

- `apply` with `{values: snapshot}`: validate, persist and apply runtime values.
- `preview` with `{values: snapshot}`: apply runtime values temporarily without persistence.
- `rollback` with `{values: original_snapshot}`: restore previous runtime settings. No new persistence.
- `back`: close overlay and return to source screen.
- `save_journey`, `load_journey`, `delete_journey`, `export_slot`, `import_slot`: `{slot: 0..2}`.
- `reset_career`, `credits`, `privacy`: empty payload.

Every edit operates on a draft snapshot. Category reset only changes the draft. Cancel discards it. Apply for ordinary settings emits a commit; risky rendering settings (preset, FPS, render scale, view distance, vegetation, shadows, brightness, battery saver) first open a 12-second Keep/Revert confirmation. Rejected/timed-out previews restore the original snapshot, including any other uncommitted changes. The timeout works while the game tree is paused. Closing the overlay during a preview also rolls back. In the Controls category, interactive test sliders show the draft's steering, accelerator and brake scaling/inversion without driving. Text-size changes preview immediately inside the editor.

The Save & Storage page supports three local journey slots, storage usage, save/load/export/import/delete actions, and explicit confirmations for destructive or overwriting actions. The root game handles these operations. Reset career explicitly warns that all coins, ownership, upgrades and every journey are deleted. About & Privacy identifies the standalone Mountain Edition and requests root-owned credit/privacy information.

## Headless verification (Godot 4.8)

- 47 initialized settings keys.
- Valid partial update accepted; invalid key, option, value type rejected atomically.
- Configuration save, reload, replace and malformed-field recovery tested in an isolated temporary user-data directory.
- Original nine settings layouts initialized without runtime errors; the additional English-only Language & region category is in the integrated menu suite.
- Non-risk Apply signal and external manager commit tested.
- Graphics presets update dependent fields; preview does not persist; timer rollback and confirmed commit both tested.
- Accessibility text-size rebuild and category reset tested.
- 960 × 540 layout measured: full overlay 960 × 540; category scroller about 714 × 411; navigation content 168 × 373; confirmation overlay fills 960 × 540. Larger text also remains within the scrollable framework.

Actual mobile display/touch accessibility and frame-rate changes require Android testing. This module's smoke tests do not independently prove every runtime setting's downstream integration; those are part of the complete game integration tests.
