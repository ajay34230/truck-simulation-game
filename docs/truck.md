# Truck, bridge and traffic dynamics — lightweight simulator

The truck uses continuous road-coordinate physics rather than a free rigid-body solver. The same deterministic route sampler describes the vehicle and its road. This avoids per-wheel mesh contacts, solver iteration overhead and grounding gaps when regional road chunks stream in or out. The architecture keeps all three truck models and the procedural low-poly rendering separate from the movement calculations.

## Dynamics

Each truck has its own empty mass, cargo capacity, wheelbase, powertrain acceleration, brakes and fuel rate. Gross mass includes cargo. Longitudinal integration uses Newtonian force divided by gross mass: engine traction, grade gravity, rolling resistance, aerodynamic drag, braking and engine braking. Available tire friction caps traction and braking on regional surfaces and shoulders. Signed speed supports reverse, and the automatic gear/RPM display reflects current speed and throttle. Braking takes longer with greater mass. Engine power, brakes, tyres, suspension, fuel capacity, durability and cargo capacity use the validated garage upgrade levels.

Steering uses a speed-dependent bicycle-model steer angle and yaw rate limited by surface grip. Lateral inertia/slip, route curvature, heading and lateral displacement are integrated at fixed time steps. Assisted mode adds lane centering and a curvature-preview speed governor for budget-device touch controls. The preview reduces speed before tight switchbacks and calculates a safe turn speed from curvature and available lateral acceleration. Expert/unassisted driving leaves curve braking and steering to the player. This is not a complete tire contact-patch, differential or deformable chassis simulation.

A critically damped visual spring animates acceleration/braking pitch and cornering roll, with surface-dependent bob, rotating wheels and actual front-wheel steering pivots. Road-edge impacts scrub speed and can cause cargo/durability damage or rollover; the recovery API restores an upright position without silently undoing damage or fuel use. Traffic contact uses an overlap test in continuous route/lateral coordinates, collision normal, relative closing velocity, reduced mass, low restitution and equal/opposite momentum changes. Separation is shared according to inverse mass. It therefore affects both vehicles, unlike the older one-sided damage trigger. Contact energy contributes to damage and cargo loss. NPC cars use a bounded pool and car-following gap/braking logic; assisted trucks also limit speed behind slower traffic.

## Bridges and bypasses

The world API exposes per-bridge location, posted speed, weight limit, lane count and a spatially separate deterministic bypass route. The truck anticipates a bridge speed limit and brakes before entry. Gross mass above the posted limit safely stops the truck before the deck; steering toward the signed bypass side at the junction or calling `choose_detour()` selects the alternate route. The driver must choose before the junction (or reverse to it if they pass). The vehicle then follows the actual bypass pose, grade and progress scale: bypass travel uses its physical longer path rather than teleportation. The branch clears after rejoining. HUD status and speed-limit values are exposed to the game UI.

Single-lane traffic uses temporary directional bridge reservations. Cars and the player approaching an occupied one-lane bridge receive a graduated braking limit and a stop point, with enough extra approach space to allow an exiting car to return to its normal lane. The player can resume when the queue clears. Two-lane bridges do not impose directional locking. Detoured trucks are treated as separate from main-road cars only after the two route paths actually separate spatially. Traffic density tiers use 0, 2, 4 and 6 actors; quality affects visual culling range, not the contact/traffic simulation. Region reconfiguration reuses the bounded pool rather than accumulating actor nodes.

## APIs

- `setup(world, model_id, upgrades, cargo_kg)`, `reset_at(s)`, `set_cargo(weight_kg)`, `step(delta, throttle, brake, steering, handbrake)`
- `get_capacity()`, `get_max_speed()`, `get_gross_mass_kg()`, `get_vehicle_width()`, `get_vehicle_length()`, `get_cab_camera_offset()`
- `branch_id`, `can_choose_detour()`, `choose_detour()`, `restore_branch(id)`, `is_on_detour()`, `bridge_status`, `speed_limit_kmh`
- `route_velocity()`, `apply_collision_impulse(delta_v,separation,closing_speed,contact_energy)`, `set_traffic_constraint(limit_mps,status,stop_s)`
- Public state: `distance_m`, `lateral_m`, `speed_mps`, `gear`, `rpm`, `fuel`, `damage`, `cargo_condition`, `rolled_over`, `cargo_kg`, `headlights_on`, `steering_assist`, `traffic_status`, `lateral_slip_mps`, `lateral_acceleration`, `longitudinal_acceleration`
- `set_headlights()`, `set_body_color()`, `set_realtime_shadows()`
- Traffic: `setup(world)`, `reset(s)`, `step(dt,truck,quality)` plus density, active_count, status, upcoming_bridge_status.

All meshes are standard shared low-sided primitives with no third-party vehicle assets. The original 1.02-second synthetic twin-chamber truck horn uses two modulated air-horn voices, shaped harmonics, pressure envelopes and mild saturation; 22.05 kHz mono PCM WAV, about 45 KB. A single unshaded oval gives contact grounding in very low graphics settings. Detailed cabin interiors, independent wheel collision suspension, arbitrary free-roaming NPC routes, real damage deformation and full force simulation remain future work.

## Validation

Headless Godot 4.8, 30 Hz fixed step with the actual MountainWorld sampler:

- Loaded 500 kg pickup, 2,200 kg medium, and 4,800 kg heavy truck all completed the 10 km Himalayan route at sustained throttle with assisted curve preview and no collision damage or rollover. Heavy truck selected both weight-limit bypasses. Runtime was simulated game time, not a device benchmark.
- Focused regression `godot --headless --path . --script res://tests/test_vehicle_dynamics.gd`: all 14 assertions passed.
- Measured empty vs 4,800 kg heavy-truck acceleration after 4 seconds: 9.90 vs 6.18 m/s. After one second of service braking from 12 m/s: empty 4.76, loaded 7.15 m/s, demonstrating inertia.
- Speed-limited 22 km/h bridge reached a peak of 22.01 km/h on the deck. Heavy vehicle stopped at 3,314.25 m before the 3,320 m bridge entry. Selecting the detour produced a measured 76.1 m spatial offset from the main road and rejoined by the end of the run.
- Traffic tiers activated exactly 0/2/4/6 cars. A 14 m/s truck meeting a 10 m/s oncoming car in the same lane reduced truck speed to 3.17 m/s, car speed to zero and caused 31.3% truck damage. A slower lead-vehicle warning/follow constraint triggered correctly.
- A truck yielded to a car already on the single-lane bridge, stopped safely before the deck, then crossed after the opposing traffic cleared. Continued to 3,954.3 m without vehicle damage or rollover. Repeated setup retained only six actor nodes.

These validate trajectory, force, contact, queue, speed and branch logic. They do not prove Android sustained FPS, real tire behavior, or literal vehicle crash fidelity; the game deliberately retains the mobile-friendly road-coordinate approximation.
