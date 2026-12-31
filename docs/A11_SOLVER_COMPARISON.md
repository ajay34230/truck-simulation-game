# A11 solver comparison: rigid body or road coordinates

Recommendation: **keep the road-coordinate solver** and add `scripts/truck_suspension.gd` to it.
The rigid body was a working proof of concept. It gave the same speeds and distances, but it needs
new collision roads, a parking anchor and a larger save state.

Test: `bash tools/test_focus.sh rigid_body_poc`, then `grep DATA /tmp/beyond-roads-tests/rigid_body_poc.txt`.
Summit Hauler, 14,300 kg gross, 30 Hz ticks, default Godot physics engine, headless desktop CPU.
Rigid = `RigidBody3D` box with four ray springs on a triangle-mesh road. Pure = one-dimensional
speed solver in the style of `truck.gd` plus `TruckSuspension`. Both use the same estimated springs,
dampers, brake force and 175 kW of drive power.

| Measurement | Rigid body | Pure model |
|---|---:|---:|
| Settle from +50 mm to within 2 mm | 0.70 s | 1.20 s |
| Residual speed after 8 s | 0.012 mm/s | 0.000 mm/s |
| Stop from 12 m/s at 6 m/s² (ideal 12.00 m) | 11.81 m | 11.80 m |
| Speed after 10 s up 9.5 % from 10 m/s | 11.78 m/s | 11.82 m/s |
| Creep when parked 10 s on 9.5 % | 311 mm | 0 mm (clamp) |
| End gap between two identical 8 s runs | 0.000 mm | 0.000 mm |
| End gap after restoring transform and velocities at 4 s | 0.052 mm | not measured |
| CPU cost per tick, three runs | 61 to 83 µs | 48 to 58 µs |

## What the numbers mean
- CPU cost for one truck does not decide this. Repeatability was exact on one machine only; other CPUs were not tested.
- The creep comes from the simple velocity-based friction in this test. A static anchor per wheel would fix it.
- The restore gap comes from the missing previous spring compression. It must be saved too.

## What a rigid body would need
- **Road collision.** The road mesh has a 5 m sample step, so breakers and potholes are only painted on it. Over
  the same breaker at 40 km/h, peak upward speed was 0.18 m/s on a 5 m mesh and 0.40 m/s on a 0.4 m mesh.
- **Streaming.** One 250 m chunk with a 0.4 m mesh took about 18 ms to build on this desktop CPU. That is over
  half of a 33 ms frame, so it needs background building. Six chunks must exist before a load or respawn.
- **Saves.** Position, rotation, both velocities and four spring compressions, plus conversion from old saves
  that hold road distance and lateral offset.
- **Rework.** Steering, tyre slip, bridge stops, gates, branches, barriers, traffic contact and hazards all use
  road distance today. Each would need a new world-space version and new tests.

## Limits
- No phone was measured. Desktop times do not predict phone times.
- Jolt, trailers, collisions, tyre slip and real rollover dynamics were not compared.
- 2026-12-31: asked again for small strips beside the road; the solver was widened instead. Reasons: docs/OFF_ROAD.md.
- Look again at a rigid body only for free off-road driving or a physical rollover after the truck has already tipped.
