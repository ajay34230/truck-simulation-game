# Truck subsystem — Mountain Edition trial

The truck runs on a deterministic road-coordinate controller rather than a free rigid-body vehicle. The same mountain route sampler controls the road and the vehicle. This avoids wheel collision meshes, high solver iterations, grounding gaps at streamed chunk boundaries and per-wheel raycasts. Steering provides lateral motion and a small cornering drift; a forgiving route-follow assist keeps a centered truck aligned on switchbacks without requiring perfect touch inputs.

## API

- `setup(world, model_id, upgrades, cargo_kg)`: build one of three procedural lightweight truck prefabs and initialize its state.
- `reset_at(s)`: place at road distance `s`, stopped and upright; preserve damage, fuel and cargo condition for recovery policy.
- `set_cargo(weight_kg)`: preserve current state and alter load and simple cargo geometry.
- `step(delta, throttle, brake, steering, handbrake)`: update signed speed, position, steering, traction, grades, fuel, damage, automatic gear and rollover.
- `set_headlights(enabled)`: two shadowless spotlights plus emissive lamp faces.
- `get_cab_camera_offset()`, `get_capacity()`, `get_max_speed()`: integration helpers.
- Public state: `distance_m`, `lateral_m`, `speed_mps`, `gear`, `rpm`, `fuel`, `damage`, `cargo_condition`, `rolled_over`, `cargo_kg`, `headlights_on`.

Brake applies service brakes while moving forward and selects reverse when held after stopping. Accelerator selects forward after reversing. Handbrake explicitly stops and holds the truck. Lateral position changes smoothly from steering and speed. Cargo mass and vehicle damage reduce acceleration; grade modifies acceleration through gravity; shoulder surfaces reduce grip. Aggressive high-speed edge impacts cause damage and can overturn the vehicle. Recovery is intentionally delegated to the parent delivery manager, so reward penalties cannot be bypassed by resetting a single subsystem.

All truck meshes are standard shared low-sided primitives, no third-party assets. A single unshaded oval adds fake contact grounding without shadow-map rendering. The cabin view has a placeholder camera mount, not a detailed interior. Actual cabin interiors, genuine tire-slip dynamics, deformable cargo, collision against arbitrary traffic/props, true rigid-body suspension and full tire friction remain future solver/asset work.

## Headless fixed-step validation

Executed with Godot 4.8, the project's actual MountainWorld road sampler and the controller at a fixed 1/30s step, sustained full throttle/no steering, no graphics rendering:

| Model | Cargo | Distance | Simulated time | Fuel remaining | Damage |
|---|---:|---:|---:|---:|---:|
| Trail Pickup | 500 kg | 10,000m | 405.43 s | 79.93% | 0% |
| Cargo 4×2 | 2,200 kg | 10,000m | 461.77 s | 71.27% | 0% |
| Summit Hauler | 4,800 kg | 10,000m | 484.30 s | 65.21% | 0% |

Each remained centered and completed the route upright. Reverse reached -5.60m/s from the 100m mark, and sustained edge steering registered damage. A separate high-speed heavy-truck edge test triggered a rollover (26.86% damage and 76.73% cargo condition remaining), and reset returned the truck to the chosen route station upright while preserving damage. These are simulation/logic tests, not a phone-performance benchmark or proof of visual fidelity.
