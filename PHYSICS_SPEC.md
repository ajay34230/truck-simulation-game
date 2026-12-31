# v0.6 A01–A07 implemented foundation
- Static combined CG uses mass-weighted cargo/empty fractions and heights, per-model estimated geometry. Normal force sum is m g cos(grade); acceleration and signed slope projection transfer longitudinal/lateral support. FL/FR/RL/RR values are contact groups (heavy rear tandem lumped), not separate rigid wheels. Nonnegative normal loads and conservation enforced.
- Rear-drive 4×2 caps engine demand to μ × rear-group normal load; AWD pickup/Summit use all contact loads. A05 applies a modest bounded 0.12 squared axle imbalance sensitivity and capped outward slip. Parking keeps low-speed geometric kinematics.
- Service brake hardware rating plus per-axle tyre caps, idealized +4 percentage-point front bias with residual allocation. Remaining lateral budget = load-sensitive capacity × sqrt(1 − (applied longitudinal tyre force / longitudinal tyre cap)²), excludes external gravity/rolling/aerodynamic forces. Grip-limited indicator is not an ABS/wheel-lock solver; handbrake retained from v0.5.
- Pure A07 powertrain ratios, final drive, RPM, normalized torque curves and .6 s shift dwell (estimated, not OEM). Selected gear cannot overlap reverse/neutral/forward; hysteresis and load/throttle-sensitive thresholds. No gameplay integration yet. A08 must validate force/rpm, gear changes, climbing, braking and reverse before replacing legacy curve.
- Fixed-step, road-coordinate approximation; all three trucks/ten routes and save schema retained. No separate wheel-body suspension or calibrated real-truck dynamics yet.


# v0.5 manual-control addendum
Road-relative heading wraps at ±π, preserving world heading as the sampled road frame rotates. Default steering assistance off; assisted traversal tests explicitly opt in. Manual collisions scrub speed and slip without forcing heading toward road center. Signed route velocity determines travel direction separately from transmission direction. Traffic approximate contact broad-phase projects truck length/width by heading; bridge gates and bypass selection recognize return direction. Existing route-constrained truck dynamics, component wear and cargo model remain approximations; no claim of exact real-world dynamics.


# Physics design spec — low-poly realism foundation

Scope: physically informed, deterministic gameplay model in SI units for the existing 3-truck road-coordinate solver. Not vehicle-specific engineering validation. Preserve route, branch, bridge admission and NPC contacts. No high-detail graphics. Proposed parameters are tuning seeds; implemented values/tests are recorded separately.

## Truck mass and longitudinal motion

- m = empty vehicle mass + carried cargo mass; loss/recovery must change m. For weighted centre of gravity use h=(m_empty*h_empty + m_cargo*h_cargo)/m; determine longitudinal position similarly. Cargo can shift within bounds.
- F_grade = -m*g*sin(road slope), F_roll = -sign(v)*Crr*m*g*cos(slope), F_drag = -0.5*rho*CdA*v_rel*abs(v_rel), g=9.81. a_long = (F_engine + F_brake + F_grade + F_roll + F_drag)/m. Near zero, use a hold/static brake clamp so resistance cannot oscillate direction.
- Drive force: engine RPM derived from speed, wheel radius, automatic gear and final-drive ratios; torque curve with low/mid/high RPM rolloff, gear-shift hysteresis; F_engine=T_engine*ratio*driveline_efficiency/r_wheel, limited by driven axle and available tyre adhesion. Engine braking is negative torque when throttle closes; parking brake must hold a stopped vehicle on intended grades. Don't invent actual manufacturer's torque curves.
- Braking force should have a tuned mechanical cap and traction cap. Given identical brake hardware on the same road, a heavier load may increase stopping distance in the force-limited regime. When traction-limited maximum force grows with normal load; mass does not always cause longer stops in physics.
- Estimate longitudinal load transfer m*a_long*h/L; front and rear static loads from CG and wheelbase, clamp to nonnegative and conserve total. For lateral tire budget, combine longitudinal/lateral demand in a friction circle, F_x²+F_y²≤(μF_z)².
- Estimate curvature/turn lateral acceleration as a_lat=v²/R or v*yaw_rate; dynamic turn should include yaw and lateral slip, damped wheel/chassis motion. Ideal flat-ground rigid rollover threshold a_lat≈g*track/(2h). Suspension and CG influence real rollover thresholds. Do not activate simulation damage solely because steering is pressed.

## Road conditions and impacts

Example initial gameplay calibration only (not claimed road-surface measurements).

| Surface | Dry μ seed | Crr seed | Roughness (0–1) |
|---|---:|---:|---:|
| Asphalt | 0.80 | 0.015 | 0.05 |
| Worn asphalt | 0.70 | 0.022 | 0.25 |
| Concrete | 0.80 | 0.014 | 0.08 |
| Gravel | 0.50 | 0.040 | 0.40 |
| Dirt | 0.55 | 0.045 | 0.35 |
| Mud | 0.32 | 0.09 | 0.50 |
| Sand | 0.35 | 0.12 | 0.50 |
| Snow | 0.28 | 0.045 | 0.30 |
| Ice | 0.12 | 0.020 | 0.05 |
| Rocky track | 0.52 | 0.065 | 0.75 |
| Wooden planks | 0.55 | 0.025 | 0.30 |
| Construction road | 0.48 | 0.055 | 0.60 |

Apply continuous wetness coefficient, e.g. asphalt μ_effective = μ_dry*(1−0.25*wetness), safe bounds >0. Further tune wet mud separately. Tyre condition modifies grip. Wheel-slip, visibility and weather can vary by gameplay setting, but crucial weather physics must not be tied to graphics quality.

Smooth raised hump example z(s)=h/2*(1−cos(2πs/w)); at constant v the max vertical acceleration proxy = 2π²*h*v²/w². Real wheels/suspension filter that acceleration, so use a damped/clamped severity proxy, not raw chassis g. E.g. 0.08m × 3m hump at 10 km/h gives raw 1.35 m/s² vs 40 km/h gives 21.7 m/s². Actual suspension impacts depend on profile, effective width, travel and load. Define stable road event IDs with spacing/lane/crossing direction, detect swept crossing between ticks to prevent missed or repeated damage. Use hysteresis so stopping on a defect doesn't repeatedly damage vehicle. Wear threshold based on excess impact, speed, sprung mass and component state; dirt road alone is not damage.

Suspension: cheap damped spring-damper state per truck/axle: spring k, damping c≈2ζ√(km_sprung), critical damping ratio seed ζ=0.5–0.9; substep if required; clamp travel and rebound. Reuse state for camera/body response. Component degradation separately tracks engine, transmission, suspension, tyres, brakes, chassis, steering, bodywork, fuel system and cargo platform. Collision damage dominated by contact impulse/energy, pothole dominated by suspension/tyres. No passive damage if safely driving on good road.

## Cargo and manifests

Keep bounded aggregate state for cargo, not one active body per item. Each commodity has mass/item, initial quantity, fragility, friction, packing, CG, weather sensitivity, securing compatibility and value. At pickup use integer item counts and exact per-item mass from contract total. Securement represented as directional acceleration capacity or force in N matching units. Use optional visual fall events with bounded object pool only; maintain loss independently of whether objects visible.

Friction threshold with normal acceleration g_eff = max(0,g*cos(slope) + vertical_floor_accel) (sign convention floor up is positive). Inertial demand is acceleration relative to bed including slopes, acceleration/braking, cornering and collision. Slip acceleration = max(0, |a_inertial|−μ_cargo*g_eff−F_secure/m_cargo), in demand direction. Integrate shift displacement/velocity, damp when restrained; for covered/enclosed cargo clamp shift to platform boundaries and register impacts but don't just teleport items off. Open-bed cargo can detach at edge; stronger securing should reduce both shift and loss. Clamp extreme collision kick, avoid frame-dependence. Use 0.8g forward deceleration and 0.5g side/rear as engineering reference for strong securement, not a legal compliance model.

Cargo damage based on cargo-specific fragility and impact/slip/stacking thresholds; distinguish partial and destroyed. State conservation:
    initial = good + partial + destroyed + lost
    recovered is cumulative telemetry, not another bucket. Recovered lost item moves to partial/destroyed bucket; no duplicated payout. Total load includes all on-board buckets, never lost. Old saves without manifest remain loadable with defaults.

Economy example for 100 × 50 coin item, 80 good, 10 partial at 40%, 10 lost, no fixed fee:
    payment = 80*50 + 10*50*0.4 = 4200
    reduction = 5000−4200 = 800
Contract can add fixed transport fee and separately identified bonus. Do not apply old overall cargo-condition multiplier again to already discounted item value. Round consistently, protect completion from replay.

## Weather and wind

Gradually approach target wetness, wind and visibility using a time-based transition; render state is downstream. Crosswind approximation force 0.5*rho*Cd_side*A_side*v_rel_perp*abs(v_rel_perp), lateral acceleration F/m. Taller cargo increases side area and CG while load mass also changes crosswind sensitivity. Apply wind to lateral state in bounded, stable manner and avoid arbitrary damage. Reduced visual particles do not change traction. Use no global random cargo losses. Sky/dust/lightning are visual and optional, no expensive volumetrics. Sound delays if implemented can approximate distance /343m/s; local weather effects should be pooled/camera-local.

## Validation matrix

Use controlled flat/graded road fixtures, matched starting positions and fixed dt. Report actual values, not just assertions.

- 0–target acceleration & 12m/s brake test empty vs loaded; loaded should accelerate slower, force-limited stop longer. Uphill/downhill with identical throttle; uphill slower, downhill accelerates when brake off if grade exceeds resistance.
- Dry vs wet/snow/ice at identical speed and grade: wet stop further than dry, ice further than wet when traction limited. Braking/turn traction cap, no spurious reverse from braking at rest.
- Sharp turn high CG vs low CG, lateral load transfer increases with v² and curvature. Rollover recovery preserves expected state.
- 10 vs 40 km/h same bump: faster filtered impact greater, slow little/no component damage. Reverse crossing, stopped on obstacle and timestep crossing must not duplicate a single event.
- Secured vs unsecured cargo matched inertial input, enclosed vs open-bed: movement/loss threshold ordering. Recover only existing lost item; mass and manifest conservation; cargo damage differs by fragility. Payment exact 4200 example; no duplicate completion after save/resume.
- Weather gradual transition, deterministic grip/wind independent of quality and camera. Long route streaming and all 11 detour connectivity unaffected; bridge posted load gates use actual carried mass.
- Physical Android device remains required for FPS/RAM, thermal, touch, rendered mirrors/clouds/billboard review. Headless tests prove logic not GPU cost.

Source links and limitations are in RESEARCH_NOTES.md.
