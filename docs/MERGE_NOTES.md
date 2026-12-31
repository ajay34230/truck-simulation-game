# Notes for joining v0.7-before-realism with v0.7-routes-and-missions

Rules live in `scripts/trip_rules.gd` and `scripts/economy.gd`. These main.gd lines belong to them:

- `_make_rules()`: `easy_driving` and its pay factor (setting `driving_style`).
- `_begin_drive()`: `truck.easy`, `weather.set_time(TripRules.time_of_day(journey_id))` for every paid trip, headlights on at night.
- `_physics_process()`: `_ask_for_help()` in place of ending the trip when the tank is empty or the truck is broken.
- `_ask_for_help()`, `_help_price()`, `_call_help()`, menu action `call_help`, `_go_back()` on page `help_call`.
- `_delete_trip()` in place of `journeys.delete_slot()` where a player deletes or replaces a trip, so dents stay.
- `DEPOT_ACTIONS` at the top of `_menu_request()`: jobs and garage are closed during a trip.

For created jobs: a fast job carries `"fast": true` and, if wanted, `"time_limit_s"`. Pass the job as the
last argument of `economy.reward_breakdown()` so the late rule sees it. `TripRules.time_text(job, elapsed)`
gives the clock for the driving screen ("" when the job has no limit). Nothing shows it yet.
