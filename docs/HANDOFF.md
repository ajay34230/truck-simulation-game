# AI handoff — Beyond Roads v0.3

Read PROJECT.md, AGENTS.md, STATUS.md and the incremental graph first. Use subsystem documents for exact APIs. Keep all assets lightweight, no realistic graphics yet. User approved all ten low-poly regions after v0.2 worked.

## Integration contracts
- RegionCatalog.REGIONS stable IDs 0–9, length in metres. MountainWorld.configure_region switches deterministic corridor. pose(s, branch_id=0) contains position, slope, width, surface/friction, progress_scale. update_stream(s) includes both main and bypass within at most six base chunks.
- Truck model advances route-coordinate velocity from longitudinal forces and speed-sensitive steering. Gross mass determines acceleration and bridge limit. choose_detour selects the branch at a junction before separation; restore_branch validates/repositions saved detours. Traffic sets speed/stop constraints, queues and applies contact impulses. See world.md/truck.md.
- Main binds region contracts and Quick Drive, save/restore, traffic density and UI. JourneyStore accepts backward compatible region/branch defaults.
- GameUI owns native mobile inputs and minimap. Consume camera_drag once per render; CockpitView lazily shares World3D and only schedules one low-res secondary render per frame. See ui.md.
- No terrain rigid-body collider; full free movement with true chassis/wheel solver remains future. Do not present the current model as full physics.

## Next device QA
Install v0.3 trial alongside v0.2 (different test package IDs; no automatic app-private save transfer). Check actual touch gestures, wheel response and camera mirrors. Play all regions with all trucks/load levels and traffic choices. Confirm bridge directional queues and bypass joins. Record long-session FPS, frame-time percentiles, memory and thermals. Tune only confirmed issues. Build at milestones, preserve earlier release and test package. See ANDROID_BUILD.md.

## GitHub
Dedicated repository https://github.com/ajay34230/truck-simulation-game; push only coherent tested checkpoints and progress files.
