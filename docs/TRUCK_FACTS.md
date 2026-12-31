# Truck physics facts (31 Dec 2026)

Sourced values come first; anything calculated or chosen by us is marked. Sources were read as page summaries, so check a value before relying on it closely.
UMTRI = https://comt.ca/english/programs/trucking/Stability/UMTRI%20Rollover%20of%20Heavy%20Commercial%20Vehicles%201999.pdf

## Static rollover threshold
- Light trucks, vans, SUVs (pickup class): 0.8 to 1.2 g. UMTRI
- Loaded 5-axle tractor-semitrailer: 0.25 g (worst-case load) to 0.5 g (dense, low load). UMTRI
- Loaded 5-axle petroleum tanker: about 0.35 g. Logging trucks: 0.23 to 0.31 g. UMTRI
- Not found: empty heavy truck; empty or loaded medium rigid truck.

## Wheel lift
- Rigid vehicle: inner wheels leave the ground when their load reaches 0, i.e. all load is on the outer side. UMTRI
- Tractor-semitrailer: rollover is practically certain once the light-side drive-axle tyres lift. UMTRI
- Not found: a sourced warning level before lift. A warning at about 80 % side-to-side load transfer would be our design choice.

## Suspension
- Heavy truck, drive axle, EU rule for suspension equivalent to air: body bounce at most 2.0 Hz, mean damping ratio above 0.20. This is a legal limit, not a typical value. https://legislation.gov.uk/eudr/1996/53/annex/II/data.xht
- Not found: pickup bounce frequency and damping ratio, wheel travel, tyre vertical stiffness.

## Speed on grades (heavy trucks, crawl speed measured in the USA, 15th / median / 85th percentile)
- Freeway, 6.4 % (I-70 EB): 26 / 39 / 54 mph (42 / 63 / 87 km/h). https://nap.nationalacademies.org/read/23379/chapter/14
- Two-lane, 6.9 % (US 285): 22 / 40 / 51 mph (35 / 64 / 82 km/h). https://nap.nationalacademies.org/read/23379/chapter/14
- Two-lane, 6.3 %, local 8 % (PA 153): 12 / 19 / 33 mph (19 / 31 / 53 km/h). https://nap.nationalacademies.org/read/23379/chapter/14
- 85th percentile weight-to-power, freeway: 169 to 207 lb/hp; two-lane: 180 to 280 lb/hp. https://nap.nationalacademies.org/read/23379/chapter/14
- The survey does not state that every truck was fully loaded. Not found: measured speeds on a sustained 10 % grade.
- Our calculation, not sourced: 200 lb/hp (8.2 W/kg), 85 % driveline efficiency, rolling resistance 0.007, no air drag gives about 38 km/h at 6 %, 29 km/h at 8 %, 24 km/h at 10 %.

## Engine brake, retarder, gear shifts
- Not found within the search budget: braking power as a share of rated power, and automatic or automated shift time. Tune these by feel and label them as assumptions.
