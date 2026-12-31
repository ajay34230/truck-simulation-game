# Pictures the owner makes himself

The originals are on branch `main` in `assets/indian_png_pack`. The game carries light copies in `assets/realism/pictures` and `assets/paintings`. Made by Ajay, used with his order of 31 December 2026.

The 22 of 31 December, 22:23 (`assets/indian_png_zip_batches` on `main`), are in the game with their own names, sizes and as PNG, as he asked; only the import compresses them.

New pictures: put the originals in one folder and run

```
python3 tools/make_own_pictures.py FOLDER
godot --headless --editor --import --path . --quit
python3 tools/make_own_pictures.py --settings
godot --headless --editor --import --path . --quit
```

A name that starts like one below is used by itself; add a line to `docs/realism/PHONE_COPIES.csv`.

| Start of the name | Where it is used |
|---|---|
| shop_ | city shops at random (scenery.gd "shop"); tea stalls, grocery shops and dhabas take one of several boards by place (BOARDS in scripts/scene_kit.gd); shop_general_store on and village stores, shop_dhaba at hotels and dhabas, shop_medical at clinics, shop_sweets and shop_mobile at markets, shop_truck_repair and shop_tyre at service centres |
| hoarding_ | on the free hoarding model every 420 m beside every road, turned to the drivers |
| wall_, poster_ | painted walls where people live, posters beside them and on city shops; each region has its own (WALLS and POSTERS in scripts/own_picture.gd) |
| truck_side_NAME, truck_back_NAME, bus_side_NAME | the same, for pictures with names: the lists TRUCKS and BUSES in tools/make_own_pictures.py give each its sheet number (box_truck_small_4 to 14, city_bus_3 and 4). In the traffic each region shows the ones that belong there (LOCAL in scripts/traffic_fleet.gd); a player can buy all of them |
| truck_side_N with truck_back_N | sheet box_truck_small_N: painted trucks in the traffic, and the paintings a player buys under Garage, Style for a box or trailer |
| bus_side_N | sheet city_bus_N: painted buses in the traffic, the name moved below the windows |
| sign_direction_green, sign_place_name, sign_km_stone | every written board; the game writes the text and makes it fit |
| sign_warning_set, sign_warning_set_2, sign_rules_set | cut into 12 signs on one sheet, sign_small; they stand where the road has a curve, hill, narrow bridge, cattle, school, speed breaker or steep bank |
| fuel_station_sign | price board of every pump; the game writes the prices |
| menu_background | behind the menu |
| app_icon_1, app_icon_2 | app icon (his choice), loading picture |

Made from the game itself, not by him: play_next_job, play_choose_job, play_free_drive (cards of PLAY) and garage_0 to garage_3 (road behind the truck in the garage).
