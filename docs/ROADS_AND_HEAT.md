# Road surfaces, hazards and heat (group B)
All values are game estimates. They follow public data in shape, not in exact size, and nobody has measured them on a real truck.

## B01 audit: what existed and what was missing
| Existed | Missing, now added |
|---|---|
| Grip, rolling drag, roughness and sensible speed for 13 surfaces | Grip left when soaked, tyre wear and dust for each surface |
| Drag nearly the same everywhere (0.012 to 0.045) | Clearer steps: asphalt 0.012, gravel 0.028, dirt 0.036, sand 0.046, mud 0.055 |
| One hit when the truck's centre crossed a hazard | Every wheel meets the hazard by itself, front axle first, by its own load |
| Wear by use, service, replacement | Brake and engine temperature, overload wear |
Deep loose ground beside the road belongs to the off-road work, not to this table.

## Where the shapes come from
- Rolling drag: Caterpillar's rolling resistance factors, radial tyres: hard smooth road 1.2 %, firm road that gives a little 2.5 %, rutted dirt 4 % (25 mm deep) and 5 % (50 mm), soft 8 %, very muddy 20 %. https://www.cat.com/en_US/articles/ci-articles/rolling-resistance-factors.html
- Brake heat: the Grade Severity Rating System used for truck speed signs on long descents. Temperature moves towards a balance of heat in and air cooling; cooling per hour is 1.1852 + 0.0331 x mph. Our trucks are lighter and trips last minutes, so ours cool 5 times faster. https://dot.state.wy.us/files/live/sites/wydot/files/shared/Planning/Research/RS08220%20GSRS%20Phase%202.pdf
- Engines "routinely run" at about 205 to 215 F (96 to 102 C). https://www.truckinginfo.com/153189/cool-it
- Not found: the temperatures at which brakes fade (ours: from 250 C) and an engine cuts its own power (ours: from 108 C). These are our estimates.

## What the player notices
- Holding the brake down a long hill heats the brakes. They get weaker from 250 C and never drop below 45 % strength. Going slower keeps them cool, because the automatic gearbox then picks a low gear and the engine holds the truck. Moving air cools them faster than parking.
- Crawling at full power, a worn engine or desert heat can overheat the engine. It loses up to 35 % power until the driver eases off, and never stops the trip.
- Both speed up wear of that part. With vehicle wear switched off, heat has no effect.

# Weather that changes the driving (F04 to F09)
The rules live in scripts/weather_manager.gd and run the same on every graphics level.
- Rain: grip left depends on the road. Soaked mud loses most (0.58), asphalt 0.74, drained gravel 0.86. Standing water floats fast tyres (from about 55 km/h). Wet mud drags.
- Thunder: strikes 350 to 2,100 m away; the sound follows at 343 m/s, softer from afar. Flashes stop with Less motion or with their own switch.
- Fog, rain, dust and snow: a warning gives the speed at which the truck can still stop within sight.
- Wind: gusts, with a direction in the world, so a bend or U-turn changes the side. Tunnels stop it, bridges feel more, forest and city less. The headwind part is passed on too.
- Dust: blown sand makes hard roads slippery (0.78) and hardly changes a sand road.
- Snow: builds up over time; bare asphalt loses most, a white road less, and deep fresh snow drags.

## In the driving step (truck.gd)
- `heat` holds brakes and engine in C. `_step_heat()` runs once per step; Heat.brake_fade() weakens the brakes, Heat.engine_power() the engine. With Part wear switched off nothing heats up.
- `road_profile` carries name, wet_grip, tyre_wear and dust of the ground under the truck, on the road and beside it (RoadSurface.BESIDE for the ground kinds of roadside.gd).
- `weather_headwind` (1 = 28 m/s against the nose), `weather_drag` (share of weight) and `weather_dust` (0 to 1) come from weather_manager.gd.
Test: tests/test_truck_heat_weather.gd.
