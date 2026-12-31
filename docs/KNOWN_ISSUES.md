# Known limitations — Beyond Roads v0.3

- The route-coordinate simulation now models forces, slip and momentum contacts, but is not a full free-roaming rigid-body chassis/wheel physics system. Road, bridge and guardrail response are simplified; NPC contacts are bounded local analytical impulses. No realistic structural bridge failures.
- Every region has region-specific geometry and at least one actual bypass; this is a compact road-corridor network, not a full open-world street grid. Advanced intersections, arbitrary turns/off-road exploration, dynamic weather, trailers, realistic graphics are future milestones.
- The lane-direction reservation for single-lane bridges prioritizes occupants/approaching traffic and gates opposite direction. Dense queues, all timing edge cases and player intentional rule violations require phone tests.
- All ten regions and one loaded pickup per region passed headless full-route traversal; three loaded models passed original mountain. Not all truck/cargo/traffic combinations have been manually tried. Headless tests do not confirm visual rendering.
- Cabin, three mirror feeds and reverse camera use low-resolution throttled views to protect budget phones. On-device visibility, latency, physical touch quality, APK installation, long-session FPS/RAM/thermals remain unverified for v0.3.
- English only; unsupported settings remain hidden. Engine and synthetic horn are the only sound layers. No paid assets or online dependency.
- Different debug-signing keys require v0.3's independent test package ID to avoid removing the installed v0.2. Existing app-private saves do not transfer between package IDs; save formats are backward compatible when transferred appropriately.
- Keep realistic graphics disabled until user approval.
- Tilt driving was tried on a pretend phone only. Whether Godot hands over the gyroscope and the gravity sensor on a given phone, and how it feels, needs the phone test (G04).
- After a hard push two traffic vehicles can stand inside each other until they drive on. Recover clears them away.
- A public package itself was never built or opened here: the build script switches the test money and pretend ads off for it (`PUBLIC_BUILD=true` or the publish tick), checked with a stand-in for Godot.
