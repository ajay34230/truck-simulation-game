# v0.7 cargo limits
- Holding, loosening, soaking and liquid values are game estimates, not measured on a truck. The load moves as one block; bed rails do not add holding force.
- A crash damages cargo but does not slide it. Liquid does not push the truck forward or back, it only moves weight.
- Phone feel, button timing and Hindi wording are untested.

# v0.6 limits

- v0.7 off-road: not tried on a phone. No crash sound yet. The stops for overweight trucks and for giving way at one-lane bridges are a brake and a message, not a drawn gate. Tree crowns do not block the camera. A fallen tree is no longer solid. On-screen gas is on or off, so in soft ground the driver taps it.
- All vehicle values are game estimates, not a real truck. Rear pairs and tandems count as one wheel; no anti-roll bar.
- Phone frame rate, memory, touch feel, tilt, controller and sound are untested. Hindi needs a native reader. 3D road signs stay English.
- Potholes at the posted 18 km/h can shake the suspension as much as slightly faster crossings, because of its natural rhythm; damage still falls with speed.
- Turning the phone is tested with stand-in sensor and cutout values only; a real phone must confirm the flip, the tilt direction after it and the camera hole side. The game does not turn upright. Android's own Auto-rotate must be on: the packed app asks for userLandscape, which obeys the phone's rotation lock.
- How fast each graphics level runs on a phone is not measured.
- Each build is signed with a temporary key and has its own app ID, so v0.6 installs beside v0.5 and starts with new progress.

# v0.6 interim limits
- Quasi-static contact groups, estimated CG/drive layout/load sensitivity, and ideal brake allocation are not measured axle dynamics, wheel slip ratios or physical ABS. A06 lock/grip saturation is telemetry; handbrake and rollover model still legacy.
- A07 gearbox helper is isolated and tested, not integrated; A08 is next. Per-wheel suspension, actual collision refinement and real Android measurements remain pending. No realistic graphics or new APK in this checkpoint.


# v0.5 explicit limitations
- Camera clearance uses five ray samples rather than a swept sphere; clips may still occur on isolated tiny edges, while repositioning/streaming, or in cabin near-plane views. FPP mount and mirrors remain unchanged and require physical QA.
- U-turn pads are designated at safe route sections, not full open-world driving; route-coordinate solver and approximate traffic overlap are retained. Manual steering requires driver input on bends; road/bridge governors still enforce safety limits. Return-direction detours are selected at their approach junction; full reverse-route delivery scenarios are not yet calibrated.
- Original HUD icons, pedal feel, wheel animation and landscape safe-area layout need phone visual review; headless touch tests cannot judge appearance.
- The v0.5 separate Android application ID preserves earlier trial apps but cannot automatically transfer their private saves. Same-version save schema remains compatible. No claim of device performance.


# Known issues and explicit scope limits
- Route-coordinate vehicle solver remains an approximation; no calibrated real-truck model, articulated trailer, proper wheel contact solver, full free-roam collision bodies or rigid-body cargo field.
- Road hazard strips show deterministic locations; physical response is analytic, not individual mesh collider deformation.
- Cargo loss uses a compact packet ledger and pooled visual crate proxies; recovery requires stopping nearby. Simple worker proxies and representative loading motion exist; item-specific equipment/worker animations and staged unloading are not fully implemented.
- Lighting and weather use low-cost procedural artwork, not true sampled HDRI, volumetric clouds, genuine reflection captures, physically accurate haze distortion, wipers or accumulation.
- Near/mid mountain LOD changes happen at chunk-batch distance. Visual LOD transitions need real-device review.
- The other nine region visual identities remain at v0.3 low-poly level; weather and physical systems are shared, but individual HD imagery passes remain approval-gated.
- Android phone FPS/RAM, mirror and weather rendering, audio and multitouch require testing.
- Independent trial application ID may preserve old app installations, but app-private v0.3 progress is not automatically transferred. Existing save schema handling must remain backward compatible.
