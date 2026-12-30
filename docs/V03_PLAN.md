# Beyond Roads v0.3 — ten-region trial milestone

User approved expansion after confirming Mountain v0.2 APK worked. Keep low-poly art, offline play, Compatibility renderer, mobile-oriented fixed simulation and 30 FPS target. No realistic textures, dynamic weather effects or paid assets.

## Scope
- Ten deterministic main-road corridors, totaling 73 km, plus real drivable bypasses and crossings. Distinct terrain and surface-grip profiles; streamed nearby geometry; no vast open world.
- Thirteen career contracts (four existing mountain jobs, one per additional region). All ten regions available for testing via Quick Drive and career.
- Bridge speed and gross-weight constraints, alternate routes for heavy trucks, one-lane opposing traffic queue/yield, widening and posted signs.
- Force/mass-based road-coordinate simulation: acceleration, braking, rolling/drag/gravity, speed-dependent steering, tire grip, slip and approximate suspension; contact impulse and separation against local traffic. It is still a constrained mobile solver rather than full 6-DOF rigid-body physics.
- Wheel and button modes, saved preferences, swipe camera orbit/aim, low-poly cabin, real world camera feeds for left/center/right mirrors and reverse (limited resolution and update rate).
- Retain career save schema, add region and branch identifiers with validation; original v0.2 snapshots default to Mountain.
- Version 0.3.0, package `com.beyondroads.trucksimulation.trial03` for side-by-side testing. The first APK used an ephemeral CI key; new package avoids requiring removal of that installation. App-private v0.2 progress is not automatically shared between different package IDs.

## Validation gate
Run all headless tests and targeted subsystem tests. Verify each main route, branch selection and save resume, mass restrictions, single-lane queue, actual relative-speed collision response, traffic tiers, cockpit visibility/updates and settings. Record actual test counts. Actual handset performance, visual checks and driving feel require user testing; the APK size target is not a guaranteed measurement until exported.

## Remaining
Physical-phone testing; genuine free-wheel rigid-body dynamics, unrestricted exploration, sophisticated urban intersection behavior, real weather effects and high-detail visuals are future milestones. Do not claim that these are implemented.
