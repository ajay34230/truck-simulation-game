# Where each of the 508 directive steps went

The owner's directive ([../FINAL_REALISM_DIRECTIVE.md](../FINAL_REALISM_DIRECTIVE.md)) step by step. **In the game** names the proof (a test group or a file); a new look may still come in the step named beside it. **Step** is a step of [PLAN.md](PLAN.md). **Left out** gives the reason.

203 in the game, 299 in a step, 6 left out: 508 in all. "In the game" means tested on a computer, not on a phone.

## R00 Final phase readiness

| Directive | What it asks | Place |
|---|---|---|
| R00.01 | Activation lock Save this directive and wait for explicit authorization. | **In the game:** docs/FINAL_REALISM_DIRECTIVE.md; the owner told us to start on 2026-12-31 |
| R00.02 | Existing project audit Identify all currently implemented systems. | **In the game:** PROJECT_STATUS.md, docs/MENU_INVENTORY.md |
| R00.03 | Current bug inventory Record known bugs without unnecessarily repeating previous investigations. | **In the game:** KNOWN_ISSUES.md |
| R00.04 | Dependency mapping Identify dependencies between physics, graphics, traffic, missions and UI. | **In the game:** docs/knowledge_graph.json |
| R00.05 | Performance baseline Measure existing FPS, frame times, RAM, VRAM where available, loading times and application size. | **Step** P01.2 P01.3 P01.6 |
| R00.06 | Regression baseline Record current working functionality so later changes cannot silently break it. | **In the game:** 53 test groups, TEST_RESULTS.md |
| R00.07 | Agent initialization Create specialized agents, task boundaries and the token-saving skill. | **In the game:** .claude/agents/, AGENTS.md; token rules in PLAN.md take the place of a new skill |

## R01 Professional game foundation audit

| Directive | What it asks | Place |
|---|---|---|
| R01.01 | Verify steering is controlled by the player unless an explicitly selected assistance feature is active. | **In the game:** test_manual_driving |
| R01.02 | Fix unintended automatic steering. | **In the game:** test_manual_driving |
| R01.03 | Verify accelerator and brake responsiveness. | **In the game:** test_v06_matrix, test_brake_balance |
| R01.04 | Verify reverse gear and transmission behaviour. | **In the game:** test_gearbox_driving |
| R01.05 | Fix camera clipping through terrain, mountains, buildings and vehicles. | **In the game:** five camera rays, test_manual_driving |
| R01.06 | Implement camera collision avoidance. | **In the game:** as R01.05 |
| R01.07 | Verify all existing camera modes. | **In the game:** test_hud_controls, test_menu_settings |
| R01.08 | Verify truck collision shapes. | **In the game:** test_roadside, test_off_road |
| R01.09 | Verify cargo collision and attachment. | **In the game:** test_cargo_care |
| R01.10 | Verify save and load functionality. | **In the game:** test_money_and_saves |
| R01.11 | Verify pause and resume functionality. | **In the game:** test_hud_controls, test_menu_settings |
| R01.12 | Verify existing mission and delivery functionality. | **In the game:** test_missions, robot players |

## R02 Free asset pipeline

| Directive | What it asks | Place |
|---|---|---|
| R02.01 | Create an inventory of existing assets. | **In the game:** ASSET_REGISTRY.md, docs/ASSET_LICENSES.md |
| R02.02 | Identify assets requiring replacement or improvement. | **Step** P01.4 P05.1 P17.1 |
| R02.03 | Research realistic free truck models. | **Step** P05.1 P17.1 |
| R02.04 | Research realistic trailers and cargo. | **Step** P05.1 P18.5 |
| R02.05 | Research cars, buses and motorcycles. | **In the game:** docs/ASSET_LICENSES.md, assets/vehicles/; more in P17.8 |
| R02.06 | Research houses, shops and buildings. | **In the game:** docs/ASSET_LICENSES.md, docs/realism/FREE_FILES.md |
| R02.07 | Research trees, plants and vegetation. | **In the game:** docs/realism/FREE_FILES.md |
| R02.08 | Research human characters and pedestrian animations. | **Step** P18.1 |
| R02.09 | Research traffic signals, signs and street furniture. | **In the game:** assets/roadside/, docs/realism/FREE_FILES.md |
| R02.10 | Research realistic road and terrain textures. | **In the game:** docs/realism/FREE_FILES.md |
| R02.11 | Research HDRI skies and environmental textures. | **In the game:** docs/realism/SKIES.md |
| R02.12 | Research realistic sound effects. | **Step** P23.1, done: 114 sounds from 96 real recordings wait for the owner's yes |
| R02.13 | Verify licenses and redistribution permissions. | **Step** P02.8 P25.6 |
| R02.14 | Normalize asset scale, orientation and naming. | **Step** P02.7 |
| R02.15 | Optimize geometry and remove unnecessary internal polygons. | **Step** P02.7 |
| R02.16 | Generate LOD variants. | **Step** P02.7 |
| R02.17 | Generate compressed texture variants. | **Step** P02.2 |
| R02.18 | Create reusable asset libraries. | **Step** P02.6 P04.1 |
| R02.19 | Implement an automated asset validation pipeline. | **Step** P02.8 |

## R03 Realistic road networks

| Directive | What it asks | Place |
|---|---|---|
| R03.01 | Design a road graph supporting intersections and multiple connections. | **In the game:** scripts/road_map.gd |
| R03.02 | Implement branching routes. | **In the game:** test_junctions |
| R03.03 | Implement alternative routes between destinations. | **In the game:** scripts/trip_guide.gd; more in P20.5 |
| R03.04 | Implement curved mountain roads. | **In the game:** scripts/maps/ |
| R03.05 | Implement hairpin bends. | **In the game:** hairpin roads in tools/maps/map_data.py |
| R03.06 | Implement realistic road gradients. | **In the game:** docs/ROAD_NETWORK.md, docs/world.md |
| R03.07 | Implement two-lane highways. | **In the game:** main roads |
| R03.08 | Implement multilane highways. | **Step** P20.2 |
| R03.09 | Implement village roads. | **In the game:** region 5 |
| R03.10 | Implement urban streets. | **In the game:** region 2 |
| R03.11 | Implement off-road tracks. | **In the game:** gravel, mud, sand and snow roads |
| R03.12 | Implement bridges. | **In the game:** test_world_geometry, test_road_hazards |
| R03.13 | Implement tunnels. | **In the game:** scripts/mountain_world.gd; echo in P23.5 |
| R03.14 | Implement roundabouts. | **Step** P20.1 |
| R03.15 | Implement intersections and junctions. | **In the game:** test_junctions |
| R03.16 | Implement service roads. | **In the game:** yards and link roads, test_gates |
| R03.17 | Implement highway entry and exit ramps. | **Step** P20.2 |
| R03.18 | Implement sufficient U-turn locations. | **In the game:** 61 turning bays and TURN ROUND |
| R03.19 | Implement roadside parking and rest areas. | **Step** P20.3 |
| R03.20 | Implement loading and unloading areas. | **In the game:** test_delivery_stops |
| R03.21 | Implement road markings. | **In the game:** drawn; new look P07.4 |
| R03.22 | Implement barriers and guardrails. | **In the game:** test_roadside; new look P07.12 |
| R03.23 | Implement speed breakers. | **In the game:** test_road_hazards |
| R03.24 | Implement potholes and damaged road sections. | **In the game:** test_road_hazards; new look P07.5 |
| R03.25 | Implement gravel, mud, sand, snow and asphalt surfaces. | **In the game:** scripts/road_surface.gd, scripts/roadside.gd |
| R03.26 | Implement GPS navigation and route recalculation. | **In the game:** scripts/trip_guide.gd; more in P20.5 |
| R03.27 | Implement route selection | **Step** P20.5 |
| R03.28 | Validate every route using the largest supported vehicle and trailer combination. | **Step** P06.6 |

## R04 Realistic terrain and geometry

| Directive | What it asks | Place |
|---|---|---|
| R04.01 | Implement realistic terrain heightmaps. | **In the game:** scripts/region_land.gd (20 m steps) |
| R04.02 | Improve mountain silhouettes. | **Step** P07.10 P13.6 |
| R04.03 | Improve terrain geometry near roads. | **Step** P07.6 P07.7 |
| R04.04 | Implement terrain texture blending. | **Step** P07.6 |
| R04.05 | Implement triplanar texture mapping. | **Step** P07.7 |
| R04.06 | Implement slope-dependent textures. | **Step** P07.7 |
| R04.07 | Implement altitude-dependent vegetation. | **Step** P13.4 |
| R04.08 | Implement realistic rock formations. | **Step** P07.7 P09.3 |
| R04.09 | Implement rivers and water bodies. | **Step** P10.8 P11.8 |
| R04.10 | Implement roadside drainage. | **Step** P20.4 |
| R04.11 | Implement terrain erosion details. | **Step** P07.7 |
| R04.12 | Use high-poly-to-low-poly baking. | **Step** P02.7 |
| R04.13 | Use photogrammetry assets where appropriately licensed and optimized. | **Step** P02.1 |
| R04.14 | Use selective displacement and tessellation where supported and beneficial. | **Left out:** the Compatibility renderer has no tessellation and it costs too much on a 4 GB phone; bump pictures do the work (P02.6) |
| R04.15 | Implement terrain chunk streaming. | **In the game:** test_chunk_pieces |
| R04.16 | Optimize terrain collision meshes separately from visual meshes. | **In the game:** edges and barriers are rules, not drawn shapes (scripts/roadside.gd) |

## R05 Physically based materials

| Directive | What it asks | Place |
|---|---|---|
| R05.01 | Albedo maps Natural base colours without unnecessary baked lighting. | **Step** P02.6 |
| R05.02 | Normal maps Simulate fine surface details efficiently. | **Step** P02.6 |
| R05.03 | Roughness maps Differentiate wet, dry, polished and rough surfaces. | **Step** P02.6 P08.8 |
| R05.04 | Metallic maps Correct metallic and nonmetallic material response. | **Step** P02.6 P06.2 |
| R05.05 | Ambient occlusion maps Improve contact details and crevices. | **Step** P02.6 |
| R05.06 | Displacement maps Provide genuine surface depth where supported. | **Step** P02.6 |
| R05.07 | Parallax occlusion mapping Use selectively as a cheaper alternative to dense geometry. | **Step** P01.5 |
| R05.08 | Clear coat Create realistic layered vehicle paint. | **Step** P06.2 |
| R05.09 | Micro-detail textures Add scratches, imperfections, dust and material grain. | **Step** P05.5 P07.4 |
| R05.10 | Glass materials Realistic vehicle windows and mirrors. | **Step** P05.6 P06.2 |
| R05.11 | Rubber materials Realistic tires, seals and interior rubber. | **Step** P05.5 P06.2 |
| R05.12 | Fabric and leather Realistic seats and cabin surfaces. | **Step** P05.5 |
| R05.13 | Road materials Asphalt, gravel, concrete, mud, snow and sand. | **Step** P07.4 P07.5 P14.2 |
| R05.14 | Material consistency audit Ensure assets share consistent lighting and physical material response. | **Step** P24.1 |

## R06 Lighting and reflections

| Directive | What it asks | Place |
|---|---|---|
| R06.01 | Implement HDRI sky environments. | **Step** P03.1 |
| R06.02 | Implement realistic directional sunlight. | **Step** P03.2 |
| R06.03 | Implement physically plausible light intensity and exposure. | **Step** P03.3 |
| R06.04 | Implement ambient lighting. | **Step** P03.1 |
| R06.05 | Implement global illumination or suitable baked alternatives. | **Step** P01.5 P03.1 |
| R06.06 | Implement indirect lighting. | **Step** P03.1 |
| R06.07 | Implement ambient occlusion. | **Step** P03.4 |
| R06.08 | Implement contact shadows. | **Step** P03.4 |
| R06.09 | Implement cascaded shadow maps. | **Step** P03.4 |
| R06.10 | Implement realistic soft shadows. | **Step** P03.4 |
| R06.11 | Implement reflection probes. | **Step** P03.5 |
| R06.12 | Implement screen-space reflections where supported. | **Left out:** the Compatibility renderer has none and it is too heavy for the target phone; reflection pictures instead (P03.5) |
| R06.13 | Implement selective planar reflections. | **Step** P05.11 |
| R06.14 | Implement realistic headlight beams. | **Step** P03.6 |
| R06.15 | Implement brake lights and indicators. | **Step** P05.9 P17.9 |
| R06.16 | Implement streetlights. | **Step** P03.6 P15.9 |
| R06.17 | Implement interior cabin lighting. | **Step** P03.6 P05.10 |
| R06.18 | Implement dynamic day-night lighting. | **Step** P03.2 P03.6 |
| R06.19 | Optimize shadow and reflection distances according to graphics presets. | **Step** P03.8 |

## R07 Atmosphere, sky and weather

| Directive | What it asks | Place |
|---|---|---|
| R07.01 | Implement atmospheric scattering. | **Step** P03.7 |
| R07.02 | Implement realistic sky colour transitions. | **Step** P03.1 P04.5 |
| R07.03 | Implement sunrise and sunset. | **Step** P03.2 |
| R07.04 | Implement moon and night skies. | **Step** P03.6 |
| R07.05 | Implement moving cloud layers. | **Step** P03.10 |
| R07.06 | Implement volumetric clouds on supported hardware. | **Left out:** too heavy for a 4 GB phone and not in the Compatibility renderer; cheap clouds instead (P03.10) |
| R07.07 | Implement lightweight cloud alternatives. | **Step** P03.10 |
| R07.08 | Implement volumetric fog. | **Left out:** too heavy for a 4 GB phone and not in the Compatibility renderer; coloured fog instead (P03.7) |
| R07.09 | Implement distance-based atmospheric haze. | **Step** P03.7 |
| R07.10 | Implement dynamic weather transitions. | **Step** P04.5 |
| R07.11 | Implement light rain. | **In the game:** test_weather; new look P08.9 P08.10 |
| R07.12 | Implement heavy rain. | **In the game:** test_weather; new look P08.9 P08.10 |
| R07.13 | Implement thunderstorms. | **In the game:** test_weather; new look P03.10 |
| R07.14 | Implement lightning and thunder. | **In the game:** test_weather; light P03.10 |
| R07.15 | Implement snowfall. | **In the game:** test_weather; new look P14.8 |
| R07.16 | Implement dust storms. | **In the game:** test_weather_driving; new look P07.13 |
| R07.17 | Implement strong winds. | **In the game:** test_weather_driving |
| R07.18 | Implement dynamic surface wetness. | **Step** P08.8 |
| R07.19 | Implement puddles. | **Step** P08.8 |
| R07.20 | Implement snow accumulation using efficient techniques. | **Step** P14.8 |
| R07.21 | Implement windshield water droplets. | **Step** P08.9 |
| R07.22 | Implement functional windshield wipers. | **Step** P08.9 |
| R07.23 | Implement weather-dependent visibility. | **In the game:** scripts/weather_manager.gd VISIBILITY |
| R07.24 | Connect weather conditions to vehicle physics. | **In the game:** test_weather_driving, test_truck_heat_weather |
| R07.25 | Implement environmental audio transitions. | **Step** P23.4 P23.5 |

## R08 Vegetation and environmental detail

| Directive | What it asks | Place |
|---|---|---|
| R08.01 | Implement region-specific vegetation. | **Step** P07.8 P08.4 P11.4 |
| R08.02 | Implement realistic trees. | **Step** P07.8 P07.9 |
| R08.03 | Implement bushes and grass. | **Step** P07.8 P08.4 |
| R08.04 | Implement procedural vegetation placement. | **In the game:** scripts/scenery.gd; new kinds P07.8 |
| R08.05 | Implement wind animation. | **Step** P07.8 |
| R08.06 | Implement lightweight leaf movement. | **Step** P07.8 |
| R08.07 | Implement subsurface scattering or inexpensive approximations. | **Step** P07.9 |
| R08.08 | Implement roadside rocks and debris. | **Step** P07.7 P07.8 |
| R08.09 | Implement farms and fields. | **Step** P08.3 |
| R08.10 | Implement villages. | **Step** P08.5 |
| R08.11 | Implement industrial areas. | **Step** P16.5 |
| R08.12 | Implement warehouses. | **Step** P16.5 P16.8 |
| R08.13 | Implement fuel stations. | **Step** P07.11 |
| R08.14 | Implement vehicle workshops. | **Step** P07.11 P08.5 |
| R08.15 | Implement region-specific environmental variations. | **Step** P04.1 P07.16 |
| R08.16 | Prevent obvious repetition through procedural variation. | **Step** P04.2 P07.4 |

## R09 Clever png, billboard and impostor system

| Directive | What it asks | Place |
|---|---|---|
| R09.01 | Create camera-facing billboard systems. | **Step** P07.9 |
| R09.02 | Create crossed-plane vegetation. | **Step** P07.9 |
| R09.03 | Implement multi-angle tree impostors. | **Step** P07.9 |
| R09.04 | Implement distant forest impostors. | **Step** P12.6 |
| R09.05 | Implement distant building impostors. | **Step** P15.8 |
| R09.06 | Implement distant mountain backgrounds. | **Step** P02.3 P07.10 |
| R09.07 | Implement transparent PNG vegetation where appropriate. | **Step** P02.4 P07.9 |
| R09.08 | Implement texture atlases. | **Step** P02.4 P24.5 |
| R09.09 | Implement seamless transitions between 3D geometry and impostors. | **Step** P07.8 P07.9 |
| R09.10 | Prevent obvious billboard rotation near the player. | **Step** P07.9 |
| R09.11 | Maintain appropriate lighting, fog and colour consistency. | **Step** P03.7 P07.10 |
| R09.12 | Use detailed 3D assets for objects near roads, intersections and interactive locations. | **Step** P07.8 P07.11 |
| R09.13 | Use simplified 3D assets at medium distances. | **Step** P02.7 |
| R09.14 | Use impostors, baked scenery and backgrounds at long distances. | **Step** P07.9 P07.10 |
| R09.15 | Implement visibility-based asset prioritization. | **Step** P01.4 P03.9 |
| R09.16 | Verify that free camera movement does not expose unacceptable visual shortcuts. | **Step** P07.9 P07.14 |

## R10 Realistic truck exteriors and interiors

| Directive | What it asks | Place |
|---|---|---|
| R10.01 | Improve truck exterior proportions. | **Step** P06.1 |
| R10.02 | Improve wheels and tire geometry. | **Step** P06.1 |
| R10.03 | Improve chassis details. | **Step** P06.1 |
| R10.04 | Improve trailer coupling systems. | **Step** P06.4 P06.7 |
| R10.05 | Create realistic truck cabin interiors. | **Step** P05.3 P05.4 |
| R10.06 | Implement functional steering wheel animation. | **Step** P05.8 |
| R10.07 | Implement functional speedometer. | **Step** P05.7 |
| R10.08 | Implement functional tachometer. | **Step** P05.7 |
| R10.09 | Implement fuel gauge. | **Step** P05.7 |
| R10.10 | Implement engine temperature gauge. | **Step** P05.7 |
| R10.11 | Implement air pressure gauges where applicable. | **Step** P05.7 |
| R10.12 | Implement gear indicators. | **Step** P05.7 |
| R10.13 | Implement dashboard warning lights. | **Step** P05.10 |
| R10.14 | Implement working indicators. | **Step** P05.9 |
| R10.15 | Implement working windshield wipers. | **Step** P08.9 |
| R10.16 | Implement realistic rearview and side mirrors. | **Step** P05.11 |
| R10.17 | Implement adjustable mirror quality. | **Step** P05.11 |
| R10.18 | Implement realistic cabin seats and controls. | **Step** P05.5 |
| R10.19 | Implement driver hand animations. | **Step** P05.8a to P05.8d (his words of 31 December 2026: "Add realistic hands and the realistic hand and finger actions"); the hands get full sleeves, ASSET_SHORTLIST.md no. 4 |
| R10.20 | Implement gear-shifting animations. | **Step** P05.8 |
| R10.21 | Implement cabin suspension movement. | **Step** P05.12 |
| R10.22 | Implement interior camera adjustment. | **Step** P05.13 |
| R10.23 | Implement head movement and camera smoothing. | **Step** P05.12 |
| R10.24 | Implement dashboard illumination at night. | **Step** P05.10 |
| R10.25 | Implement cabin-specific sound filtering. | **Step** P23.5 |
| R10.26 | Implement realistic vehicle dirt accumulation. | **Step** P06.9 |
| R10.27 | Implement scratches and visual damage. | **Step** P06.10 |
| R10.28 | Implement vehicle washing and repair interactions. | **Step** P06.9 P06.10 |

## R11 Advanced vehicle physics

| Directive | What it asks | Place |
|---|---|---|
| R11.01 | Verify vehicle mass and centre of gravity. | **In the game:** test_vehicle_loads |
| R11.02 | Implement engine torque curves. | **In the game:** test_powertrain |
| R11.03 | Implement realistic transmission ratios. | **In the game:** test_powertrain, test_gearbox_driving |
| R11.04 | Implement automatic and manual transmission. | **Step** P21.1 |
| R11.05 | Implement differential behaviour. | **Step** P21.3 |
| R11.06 | Implement traction characteristics. | **In the game:** test_driven_traction |
| R11.07 | Implement surface-dependent friction. | **In the game:** test_surfaces_and_heat |
| R11.08 | Implement suspension compression and rebound. | **In the game:** test_suspension |
| R11.09 | Implement realistic braking distances. | **In the game:** test_brake_balance, test_v06_matrix |
| R11.10 | Implement engine braking. | **In the game:** test_gearbox_driving |
| R11.11 | Implement parking brake. | **In the game:** handbrake, test_hud_controls |
| R11.12 | Implement ABS where applicable. | **Step** P21.2 |
| R11.13 | Implement traction control where applicable. | **Step** P21.2 |
| R11.14 | Implement wheel slip. | **In the game:** test_lateral_grip, test_driven_traction |
| R11.15 | Implement efficient tire deformation approximations. | **Step** P21.5 |
| R11.16 | Implement realistic steering geometry. | **Step** P21.5 |
| R11.17 | Implement trailer articulation. | **Step** P06.3 P06.4 |
| R11.18 | Implement trailer weight transfer. | **Step** P06.5 |
| R11.19 | Implement cargo-dependent acceleration. | **In the game:** test_v06_matrix |
| R11.20 | Implement uphill and downhill behaviour. | **In the game:** test_gearbox_driving |
| R11.21 | Implement fuel consumption based on load and driving style. | **In the game:** scripts/truck.gd fuel use, test_vehicle_dynamics |
| R11.22 | Implement damage from rough driving. | **In the game:** test_ride_impact_rollover |
| R11.23 | Implement tire wear. | **In the game:** test_upgrades_service |
| R11.24 | Implement engine and mechanical wear. | **In the game:** test_upgrades_service, test_surfaces_and_heat |
| R11.25 | Implement wet-road handling. | **In the game:** test_weather_driving |
| R11.26 | Implement snow and mud handling. | **In the game:** test_off_road, test_weather_driving |
| R11.27 | Implement realistic rollover behaviour. | **In the game:** test_ride_impact_rollover |
| R11.28 | Validate physics across different vehicle classes. | **Step** P06.1 P17.3 P17.4 |

## R12 Smart traffic and pedestrians

| Directive | What it asks | Place |
|---|---|---|
| R12.01 | Create a lane-based traffic navigation graph. | **In the game:** docs/TRAFFIC.md |
| R12.02 | Implement intelligent traffic spawning. | **In the game:** test_traffic |
| R12.03 | Implement vehicle-following behaviour. | **In the game:** test_traffic |
| R12.04 | Implement safe following distances. | **In the game:** test_traffic |
| R12.05 | Implement acceleration and braking decisions. | **In the game:** test_traffic |
| R12.06 | Implement traffic light compliance. | **In the game:** test_traffic |
| R12.07 | Implement stop signs. | **Step** P19.5 |
| R12.08 | Implement intersection priority. | **In the game:** test_traffic |
| R12.09 | Implement yielding behaviour. | **In the game:** test_traffic |
| R12.10 | Implement overtaking decisions. | **In the game:** test_traffic |
| R12.11 | Implement safe lane changes. | **Step** P19.2 |
| R12.12 | Implement roundabout navigation. | **Step** P20.1 |
| R12.13 | Implement traffic merging. | **Step** P19.2 P20.2 |
| R12.14 | Implement obstacle detection. | **In the game:** test_traffic |
| R12.15 | Implement emergency braking. | **In the game:** test_traffic |
| R12.16 | Implement reactions to player horns and indicators where appropriate. | **In the game:** horn, test_traffic; indicators P05.9 |
| R12.17 | Implement reactions to accidents and blocked roads. | **In the game:** test_road_events |
| R12.18 | Implement route recalculation. | **Step** P19.5 |
| R12.19 | Implement variable driver personalities. | **Step** P19.1 |
| R12.20 | Implement traffic density based on location. | **In the game:** test_traffic |
| R12.21 | Implement rush-hour traffic. | **Step** P19.3 |
| R12.22 | Implement weather-dependent traffic behaviour. | **Step** P19.3 |
| R12.23 | Implement parked vehicles. | **Step** P15.9 P19.4 |
| R12.24 | Implement buses and designated stops. | **Step** P19.4 |
| R12.25 | Implement emergency vehicles. | **Step** P19.4 |
| R12.26 | Implement pedestrian navigation. | **Step** P18.3 |
| R12.27 | Implement pedestrian crossings. | **Step** P18.3 |
| R12.28 | Implement pedestrian reactions to nearby traffic. | **Step** P18.3 |
| R12.29 | Implement animated roadside activity. | **Step** P18.2 P18.4 |
| R12.30 | Implement traffic simulation LOD. | **Step** P18.2 |

## R13 Realistic cargo and delivery

| Directive | What it asks | Place |
|---|---|---|
| R13.01 | Implement different cargo categories. | **In the game:** test_cargo_care, test_missions |
| R13.02 | Implement realistic cargo weights. | **In the game:** test_missions |
| R13.03 | Implement cargo dimensions. | **Step** P22.2 |
| R13.04 | Implement cargo loading animations. | **In the game:** test_delivery, dock pictures; better in P18.4 |
| R13.05 | Implement loading equipment. | **In the game:** forklift, hose, scripts/dock_view.gd; better in P18.4 |
| R13.06 | Implement cargo securing. | **In the game:** test_cargo_care |
| R13.07 | Implement cargo movement based on attachment and load characteristics. | **In the game:** test_cargo_care |
| R13.08 | Implement fragile cargo. | **In the game:** kind `fragile`, test_missions |
| R13.09 | Implement cargo damage. | **In the game:** test_cargo_care |
| R13.10 | Implement cargo loss where physically appropriate. | **In the game:** test_cargo_care |
| R13.11 | Implement liquid cargo movement approximations. | **In the game:** test_cargo_care |
| R13.12 | Implement temperature-sensitive cargo. | **Step** P22.1 |
| R13.13 | Implement heavy and oversized cargo. | **Step** P22.2 |
| R13.14 | Implement cargo inspection at delivery. | **In the game:** test_delivery |
| R13.15 | Implement payment based on delivered quantity and condition. | **In the game:** test_delivery |
| R13.16 | Implement penalties for late delivery. | **In the game:** only fast jobs have a time limit, as he chose; test_trip_rules |
| R13.17 | Implement bonuses for safe and efficient driving. | **In the game:** scripts/economy.gd reward parts, test_missions |
| R13.18 | Implement realistic delivery confirmation. | **In the game:** test_delivery |
| R13.19 | Implement return cargo opportunities. | **In the game:** kind `return`, test_missions |
| R13.20 | Implement delivery history and performance statistics. | **Step** P22.8 |

## R14 Gameplay purpose and career progression

| Directive | What it asks | Place |
|---|---|---|
| R14.01 | Implement player career profiles. | **In the game:** career saves, scripts/economy.gd |
| R14.02 | Implement starting vehicles. | **In the game:** Trail Pickup |
| R14.03 | Implement a balanced starting economy. | **In the game:** docs/MISSIONS.md, measure_economy |
| R14.04 | Implement in-game currency. | **In the game:** coins |
| R14.05 | Implement experience points. | **In the game:** levels by XP |
| R14.06 | Implement driver reputation. | **Step** P22.4 |
| R14.07 | Implement mission difficulty tiers. | **In the game:** test_missions |
| R14.08 | Implement beginner delivery missions. | **In the game:** test_missions |
| R14.09 | Implement time-sensitive deliveries. | **In the game:** kind `fast` |
| R14.10 | Implement fragile cargo missions. | **In the game:** kind `fragile` |
| R14.11 | Implement heavy cargo missions. | **In the game:** kinds `hill`, supply with heavy goods |
| R14.12 | Implement long-distance contracts. | **In the game:** kind `long` |
| R14.13 | Implement mountain delivery missions. | **In the game:** kind `hill` |
| R14.14 | Implement off-road missions. | **In the game:** gravel, mud and sand roads in missions, test_missions |
| R14.15 | Implement adverse-weather missions. | **In the game:** weather per mission, test_weather |
| R14.16 | Implement refrigerated cargo missions. | **Step** P22.1 |
| R14.17 | Implement construction material deliveries. | **In the game:** place kind `site` takes bricks, cement, sand, steel; test_missions |
| R14.18 | Implement oversized cargo missions. | **Step** P22.2 |
| R14.19 | Implement multi-stop deliveries. | **In the game:** test_delivery_stops |
| R14.20 | Implement return-trip contracts. | **In the game:** kind `return` |
| R14.21 | Implement randomized contract variations. | **In the game:** scripts/missions.gd |
| R14.22 | Implement reputation-based contract availability. | **Step** P22.4 |
| R14.23 | Implement regional progression. | **Left out:** he chose all ten regions open from the start; the driver's good name brings better offers instead (P22.4) |
| R14.24 | Implement achievements. | **In the game:** scripts/economy.gd MILESTONES |
| R14.25 | Implement career milestones. | **In the game:** scripts/economy.gd MILESTONES |
| R14.26 | Implement optional daily and weekly challenges without requiring an internet connection. | **Step** P22.5 |
| R14.27 | Implement mission history. | **In the game:** recent trips in the profile, scripts/economy.gd; more P22.8 |
| R14.28 | Implement detailed delivery results. | **In the game:** test_delivery |
| R14.29 | Implement a balanced reward calculation system. | **In the game:** distance, weight, time, condition, fuel, damage, fines: scripts/economy.gd; good name P22.4 |

## R15 Vehicle purchase and progression economy

| Directive | What it asks | Place |
|---|---|---|
| R15.01 | Implement a vehicle dealership. | **In the game:** garage shop |
| R15.02 | Implement vehicle categories. | **In the game:** scripts/fleet.gd |
| R15.03 | Implement realistic vehicle specifications. | **In the game:** scripts/fleet.gd SPECS |
| R15.04 | Implement vehicle comparison. | **Step** P22.6 |
| R15.05 | Implement vehicle prices. | **In the game:** docs/MISSIONS.md |
| R15.06 | Implement vehicle ownership. | **In the game:** test_company, test_extra_coins |
| R15.07 | Implement a personal garage. | **In the game:** garage |
| R15.08 | Implement vehicle resale. | **In the game:** test_money_and_saves |
| R15.09 | Implement test drives. | **Step** P22.3 |
| R15.10 | Implement vehicle unlock requirements. | **In the game:** price and mission needs, test_missions |
| R15.11 | Implement cargo capacity restrictions. | **In the game:** test_missions |
| R15.12 | Implement towing capacity restrictions. | **Step** P06.7 P22.2 |
| R15.13 | Implement trailer compatibility. | **Step** P06.7 |
| R15.14 | Implement terrain capability restrictions. | **Step** P21.3 |
| R15.15 | Implement mission eligibility checks. | **In the game:** scripts/missions.gd missing() |
| R15.16 | Implement vehicle recommendations before accepting contracts. | **Step** P22.6 |
| R15.17 | Implement vehicle-specific operating costs. | **In the game:** docs/PARTS_AND_UPGRADES.md |
| R15.18 | Implement fuel expenses. | **In the game:** fuel costs, test_extra_coins |
| R15.19 | Implement maintenance expenses. | **In the game:** test_upgrades_service |
| R15.20 | Implement repair expenses. | **In the game:** test_money_and_saves |

## R16 Vehicle customization and upgrades

| Directive | What it asks | Place |
|---|---|---|
| R16.01 | Implement engine upgrades. | **In the game:** test_upgrades_service |
| R16.02 | Implement transmission upgrades. | **Step** P21.4 |
| R16.03 | Implement suspension upgrades. | **In the game:** test_upgrades_service |
| R16.04 | Implement brake upgrades. | **In the game:** test_upgrades_service |
| R16.05 | Implement tire selection. | **In the game:** tyre upgrades, test_upgrades_service; kinds P21.3 |
| R16.06 | Implement off-road tire options. | **Step** P21.3 |
| R16.07 | Implement fuel tank upgrades. | **In the game:** test_upgrades_service |
| R16.08 | Implement appropriate towing upgrades. | **Step** P21.4 |
| R16.09 | Implement paint customization. | **In the game:** paint, test_truck_extras |
| R16.10 | Implement decals. | **Step** P06.8 P22.7 |
| R16.11 | Implement wheel customization. | **Step** P22.7 |
| R16.12 | Implement cabin accessories. | **In the game:** dashboard items, test_truck_extras |
| R16.13 | Implement interior customization. | **Step** P22.7 |
| R16.14 | Implement additional lights. | **In the game:** headlight choices, test_truck_extras |
| R16.15 | Implement horn customization. | **In the game:** horn choices, test_truck_extras |
| R16.16 | Implement cosmetic body accessories. | **Step** P22.7 |
| R16.17 | Implement trailer purchasing and customization. | **Step** P06.7 P06.8 |
| R16.18 | Implement a real-time vehicle preview. | **Step** P22.6 |
| R16.19 | Implement before-and-after specification comparisons. | **Step** P21.4 |
| R16.20 | Implement upgrade compatibility checks. | **In the game:** bodies fit by size, scripts/fleet.gd |
| R16.21 | Implement persistent customization saves. | **In the game:** test_truck_extras |

## R17 Professional menus and settings

| Directive | What it asks | Place |
|---|---|---|
| R17.01 | Main menu | **In the game:** test_simple_menu; new look P22.9 |
| R17.02 | Graphics settings | **Step** P03.8 P22.11 |
| R17.03 | Audio settings | **In the game:** master, engine, horn, music, surroundings; the rest P23.6 |
| R17.04 | Gameplay settings | **In the game:** test_menu_settings; gears P21.1 |
| R17.05 | Accessibility | **In the game:** text and button size, contrast, left-handed, reduced motion; the rest P22.10 |
| R17.06 | Implement persistent settings. | **In the game:** test_menu_settings |
| R17.07 | Implement reset-to-default functionality. | **In the game:** test_menu_settings |
| R17.08 | Implement graphics preview and confirmation where necessary. | **In the game:** test_turn_and_graphics |
| R17.09 | Implement loading screens. | **Step** P22.9 |
| R17.10 | Implement professional transitions. | **Step** P22.9 |
| R17.11 | Implement responsive layouts for different screen sizes. | **In the game:** test_hud_controls |
| R17.12 | Implement device safe-area handling. | **In the game:** test_simple_menu, test_turn_and_graphics |
| R17.13 | Verify every setting produces its intended result. | **In the game:** test_menu_settings |
| R17.14 | Remove or clearly disable unsupported settings. | **In the game:** test_menu_settings |
| R17.15 | Test all menus using touch, keyboard and supported gamepads. | **Step** P25.1 |

## R18 Professional game controls

| Directive | What it asks | Place |
|---|---|---|
| R18.01 | Implement an attractive virtual steering wheel. | **In the game:** test_hud_controls |
| R18.02 | Implement button-based steering. | **In the game:** test_hud_controls |
| R18.03 | Implement tilt steering. | **In the game:** test_tilt |
| R18.04 | Implement gamepad steering. | **In the game:** test_simple_menu (controller) |
| R18.05 | Implement keyboard steering. | **In the game:** scripts/main.gd |
| R18.06 | Implement analog accelerator and brake controls where supported. | **Step** P22.10 |
| R18.07 | Implement adjustable steering sensitivity. | **In the game:** test_tilt, test_menu_settings |
| R18.08 | Implement adjustable steering dead zones. | **In the game:** tilt still zone, test_tilt |
| R18.09 | Implement steering response curves. | **In the game:** test_tilt |
| R18.10 | Implement optional steering auto-centering. | **Step** P22.10 |
| R18.11 | Implement manual gear controls. | **Step** P21.1 |
| R18.12 | Implement automatic transmission controls. | **In the game:** test_gearbox_driving |
| R18.13 | Implement parking brake controls. | **In the game:** test_hud_controls |
| R18.14 | Implement engine start and stop. | **Step** P05.9 |
| R18.15 | Implement horn controls. | **In the game:** test_traffic |
| R18.16 | Implement indicator controls. | **Step** P05.9 |
| R18.17 | Implement hazard lights. | **Step** P05.9 |
| R18.18 | Implement headlights. | **In the game:** test_hud_controls |
| R18.19 | Implement windshield wiper controls. | **Step** P08.9 |
| R18.20 | Implement camera switching. | **In the game:** test_menu_settings |
| R18.21 | Implement free-look camera controls. | **In the game:** test_hud_controls |
| R18.22 | Implement adjustable button size. | **In the game:** test_hud_controls |
| R18.23 | Implement adjustable button opacity. | **In the game:** test_hud_controls |
| R18.24 | Implement customizable control placement. | **Step** P22.10 |
| R18.25 | Implement optional haptic feedback. | **Step** P22.10 |
| R18.26 | Implement contextual controls to reduce screen clutter. | **In the game:** one action button, docs/ui.md; more P05.9 |
| R18.27 | Implement multi-touch reliability. | **In the game:** test_hud_controls |
| R18.28 | Prevent stuck input when the game pauses or loses focus. | **In the game:** test_hud_controls |
| R18.29 | Test controls during simultaneous steering, braking and camera movement. | **In the game:** test_hud_controls |
| R18.30 | Conduct a professional usability audit. | **Step** P25.1 P25.8 |

## R19 Professional audio and immersion

| Directive | What it asks | Place |
|---|---|---|
| R19.01 | Implement engine sounds based on RPM and load. | **Step** P23.2 |
| R19.02 | Implement transmission sounds. | **Step** P23.2 |
| R19.03 | Implement air brake sounds. | **Step** P23.2 |
| R19.04 | Implement tire sounds for different surfaces. | **Step** P23.3 |
| R19.05 | Implement suspension sounds. | **Step** P23.3 |
| R19.06 | Implement cargo movement sounds. | **Step** P23.3 |
| R19.07 | Implement trailer coupling sounds. | **Step** P23.3 |
| R19.08 | Implement vehicle-specific horns. | **In the game:** three horns, test_truck_extras |
| R19.09 | Implement traffic sounds. | **Step** P23.4 |
| R19.10 | Implement pedestrian and city ambience. | **Step** P23.4 |
| R19.11 | Implement forest and mountain ambience. | **Step** P23.4 |
| R19.12 | Implement wind sounds. | **In the game:** scripts/game_audio.gd; better P23.4 |
| R19.13 | Implement rain sounds. | **In the game:** scripts/game_audio.gd; roof P23.5 |
| R19.14 | Implement thunder sounds. | **In the game:** scripts/weather_manager.gd |
| R19.15 | Implement tunnel reverberation. | **Step** P23.5 |
| R19.16 | Implement cabin audio filtering. | **Step** P23.5 |
| R19.17 | Implement spatial audio. | **Step** P23.4 |
| R19.18 | Implement distance-based audio optimization. | **Step** P23.4 |
| R19.19 | Implement sound variation to avoid repetitive looping. | **Step** P23.2 P23.4 |
| R19.20 | Verify audio licensing. | **Step** P23.1 P25.6 |

## R20 Cinematic graphical polish

| Directive | What it asks | Place |
|---|---|---|
| R20.01 | Implement physically plausible tone mapping. | **Step** P03.3 |
| R20.02 | Implement natural colour grading. | **Step** P03.3 |
| R20.03 | Implement controlled bloom. | **Step** P24.2 |
| R20.04 | Implement adaptive exposure. | **Step** P24.2 |
| R20.05 | Implement depth of field selectively. | **Left out:** blur hides the road and the Compatibility renderer has none; his picture target needs none |
| R20.06 | Implement optional motion blur. | **Step** P24.2 |
| R20.07 | Implement anti-aliasing. | **Step** P24.2 |
| R20.08 | Implement realistic particle systems. | **Step** P02.5 P07.13 |
| R20.09 | Implement dust particles. | **Step** P07.13 |
| R20.10 | Implement tire spray. | **Step** P08.10 |
| R20.11 | Implement exhaust particles. | **Step** P24.3 |
| R20.12 | Implement rain particles. | **Step** P08.10 |
| R20.13 | Implement snow particles. | **Step** P14.8 |
| R20.14 | Implement mud splashes. | **Step** P24.3 |
| R20.15 | Implement tire tracks. | **Step** P12.8 P24.3 |
| R20.16 | Implement water interaction effects. | **Step** P24.3 |
| R20.17 | Implement natural camera movement. | **Step** P05.12 |
| R20.18 | Perform visual consistency review. | **Step** P24.1 |

## R21 Advanced mobile optimization

| Directive | What it asks | Place |
|---|---|---|
| R21.01 | Road-centric detail allocation Allocate maximum visual detail to roads, cabins and nearby interactive environments. | **Step** P01.4 P03.9 |
| R21.02 | Mesh LOD Reduce geometry complexity with distance. | **Step** P02.7 |
| R21.03 | Hierarchical LOD Combine distant groups of objects into optimized representations. | **Step** P15.8 P24.5 |
| R21.04 | GPU instancing Efficiently render repeated vegetation, buildings and roadside objects. | **In the game:** MultiMesh in scripts/scene_kit.gd and scripts/mountain_world.gd |
| R21.05 | Frustum culling | **In the game:** done by the engine |
| R21.06 | Occlusion culling | **Step** P24.5 |
| R21.07 | Distance culling Remove insignificant distant objects. | **In the game:** scripts/scene_kit.gd flush(), scripts/mountain_world.gd |
| R21.08 | Impostors Replace distant complex models with inexpensive visual representations. | **Step** P07.9 P15.8 |
| R21.09 | World streaming Load and unload terrain and environment chunks asynchronously. | **In the game:** test_chunk_pieces |
| R21.10 | Predictive streaming | **Step** P24.4 |
| R21.11 | Texture streaming Use appropriate texture resolutions based on visibility and available memory. | **Step** P02.2 P04.4 |
| R21.12 | Texture compression Evaluate ASTC, ETC2, KTX2 and other compatible formats. | **Step** P02.2 |
| R21.13 | Mesh compression Reduce geometry storage and transmission overhead. | **Step** P02.7 |
| R21.14 | Texture atlases Reduce unnecessary material changes and draw calls. | **Step** P02.4 P24.5 |
| R21.15 | Material sharing Reuse compatible materials. | **Step** P02.6 |
| R21.16 | Shader optimization Reduce expensive calculations and unnecessary shader variants. | **Step** P24.5 P24.8 |
| R21.17 | Baked lighting Use baked illumination for appropriate static environments. | **Step** P02.7 |
| R21.18 | Reflection optimization Use inexpensive probes or approximations when real-time reflections are unnecessary. | **Step** P03.5 |
| R21.19 | Shadow optimization Limit expensive shadow calculations according to visibility and distance. | **Step** P03.4 |
| R21.20 | Object pooling Reuse traffic vehicles, pedestrians, particles and temporary objects. | **In the game:** traffic pool, falling goods; test_stress |
| R21.21 | Physics LOD Reduce simulation complexity for distant entities. | **In the game:** traffic uses rules, not bodies |
| R21.22 | AI LOD Reduce distant NPC decision frequency. | **Step** P18.2 |
| R21.23 | Animation LOD Reduce animation complexity and update frequency for distant characters. | **Step** P18.2 |
| R21.24 | Particle LOD Adjust particle density according to device capability. | **Step** P07.13 P24.3 |
| R21.25 | Dynamic resolution Maintain stable frame rates by adjusting rendering resolution within controlled limits. | **Step** P22.11 |
| R21.26 | Adaptive graphics Detect sustained performance problems and adjust optional expensive effects. | **In the game:** scripts/smooth_play.gd; extended P03.9 |
| R21.27 | Asynchronous loading Prevent avoidable frame freezes. | **In the game:** test_chunk_pieces; more P24.4 |
| R21.28 | Shader prewarming Reduce shader compilation stutter where supported. | **Step** P24.8 |
| R21.29 | Memory management Unload unused assets and prevent memory leaks. | **In the game:** test_stress; again P24.6 |
| R21.30 | CPU scheduling Distribute compatible tasks efficiently across available threads. | **Step** P24.4 |
| R21.31 | Thermal optimization Detect sustained thermal-related performance degradation where supported. | **Step** P24.7 |
| R21.32 | Battery optimization Provide an efficient battery-saving graphics mode. | **In the game:** battery saver, test_menu_settings; more P24.7 |
| R21.33 | Build size optimization Remove unused assets, duplicate textures and unnecessary dependencies. | **Step** P24.6 |
| R21.34 | Device capability detection Select suitable initial graphics settings automatically. | **Step** P24.7 |
| R21.35 | Visual quality protection Use screenshot comparisons and gameplay reviews to detect noticeable quality loss. | **Step** P01.2 P25.5 |

## R22 Graphics presets and performance targets

| Directive | What it asks | Place |
|---|---|---|
| R22.01 | Implement graphics capability detection. | **Step** P24.7 |
| R22.02 | Implement graphics presets. | **Step** P03.8 |
| R22.03 | Implement custom settings. | **Step** P22.11 |
| R22.04 | Implement performance monitoring. | **In the game:** FPS counter, scripts/smooth_play.gd; more P01.3 |
| R22.05 | Implement a repeatable benchmark route. | **Step** P01.2 |
| R22.06 | Measure CPU and GPU frame times. | **Step** P01.3 |
| R22.07 | Measure memory consumption. | **Step** P01.3 |
| R22.08 | Measure loading times. | **Step** P01.3 |
| R22.09 | Measure frame-time spikes. | **Step** P24.4 |
| R22.10 | Measure sustained performance during extended gameplay. | **Step** P24.6 |
| R22.11 | Test all presets independently. | **Step** P07.14 P25.7 |
| R22.12 | Record verified device compatibility. | **Step** P01.6 P25.8 |

## R23 Final professional quality assurance

| Directive | What it asks | Place |
|---|---|---|
| R23.01 | Test every menu and submenu. | **Step** P25.1 |
| R23.02 | Test every settings option. | **Step** P25.1 |
| R23.03 | Test all control schemes. | **Step** P25.1 |
| R23.04 | Test all vehicle categories. | **Step** P25.2 |
| R23.05 | Test all trailer categories. | **Step** P25.2 |
| R23.06 | Test every mission category. | **Step** P25.2 |
| R23.07 | Test vehicle purchasing and resale. | **Step** P25.3 |
| R23.08 | Test upgrades and customization. | **Step** P25.2 |
| R23.09 | Test progression and economy balancing. | **Step** P25.3 |
| R23.10 | Test route navigation. | **Step** P25.2 |
| R23.11 | Test traffic intersections. | **Step** P25.2 |
| R23.12 | Test traffic congestion and recovery. | **Step** P25.2 |
| R23.13 | Test pedestrian behaviour. | **Step** P25.2 |
| R23.14 | Test day-night transitions. | **Step** P25.5 |
| R23.15 | Test weather transitions. | **Step** P25.5 |
| R23.16 | Test vehicle damage and repair. | **Step** P25.2 |
| R23.17 | Test cargo damage and delivery rewards. | **Step** P25.2 |
| R23.18 | Test save and load. | **Step** P25.4 |
| R23.19 | Test interrupted gameplay. | **Step** P25.4 |
| R23.20 | Test application backgrounding. | **Step** P25.4 |
| R23.21 | Test different screen sizes. | **Step** P25.1 |
| R23.22 | Test low-memory situations. | **Step** P25.4 |
| R23.23 | Test extended gameplay stability. | **Step** P24.6 |
| R23.24 | Test installation and startup. | **Step** P25.8 |
| R23.25 | Test offline functionality. | **Step** P25.6 P25.8 |
| R23.26 | Test graphical artifacts and camera clipping. | **Step** P25.5 |
| R23.27 | Test all asset licenses and credits. | **Step** P25.6 |
| R23.28 | Perform final regression testing. | **Step** P25.7 |
| R23.29 | Generate the final performance report. | **Step** P25.7 |
| R23.30 | Generate the release-readiness report. | **Step** P25.7 |
