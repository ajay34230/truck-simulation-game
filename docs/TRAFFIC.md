# Traffic

`scripts/traffic.gd` moves up to 20 vehicles, `traffic_fleet.gd` knows the kinds and their models,
`traffic_rules.gd` holds speed limits, signals and fines. Test: `tests/test_traffic.gd`.

- **How many:** city 8, 14 or 20 by the player's setting, everywhere else 3, 6 or 9 (70 % of it on the lowest
  graphics level). Every 260 to 900 m the road changes between nearly empty (35 %) and busy (180 %), see `MOODS`;
  about a third of the vehicles start a line of up to four. City means the
  city and industrial regions and roads with the surroundings in `Fleet.CITY`.
- **Place:** every vehicle has `roads[i]` and `positions[i]` (metres on that road). When the truck
  turns off, the old vehicles drive on until they are out of sight; new ones come on the new road.
  Vehicles come only from beyond 420 m or from behind, never into view.
- **Rules they follow:** keep left, safe distance, slow for bends and slippery ground, stop at red,
  give way before joining or turning across, turn off at 3 of 10 junctions, take turns at one-lane
  bridges (12 s of waiting on the other side closes the queue), overtake outside cities where the
  road is straight, wide and empty far enough.
- **Horn:** vehicles up to 70 m ahead in the same direction move to the edge and slow down for 8 s.
- **Player:** `events` carries warnings and fines. Speed 30, red light 40, driving into somebody 50
  coins, each at most once in 25 s, only on a paid trip. Limits: 50 city and village, 80 elsewhere,
  60 on rough roads, with 8 km/h to spare and 4 s after the warning. `economy.pay_fine()`.
- **Heavy models** (more than 1500 triangles) have a light version in `assets/vehicles/far/`, and the people on
  scooters and auto-rickshaws are in `riders/`; both come from `tools/make_vehicle_parts.gd`.
- **Drawing:** beyond 65 m a vehicle is one piece; near it, 4 or 5 parts with turning wheels.
- **Automatic graphics** lowers `share`; the setting and the pay stay.
- **Colours:** the body paint is marked inside each model (`scripts/vehicle_paint.gd` and its shader), so glass,
  tyres and lamps never change. `VehiclePaint.PALETTE` lists the colours. All colours of a kind share one shape,
  and all vehicles together use one material per picture; the colour is set per vehicle. No twins on the road.
- **Paintings:** `assets/paintings/README.md`.
- **Signals:** free models in `assets/roadside/`, an arm over the main road and a small post on the side road.
