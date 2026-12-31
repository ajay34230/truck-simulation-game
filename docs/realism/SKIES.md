# Skies for the realism phase

> A list. Work with it only through the steps of [PLAN.md](PLAN.md). The owner gave the start on 31 December 2026 ("After this start with the realism part"), after the v0.7 test app.

## The owner's ten HDR skies

Branch main, commit 9ae0845, `docs/source_art/HDR/` (inside `.gdignore`, so not imported). Read `ENVIRONMENTS.txt`, `REGIONS_6-10.txt` and each folder's `Guide.txt` there. Region ids are those of `scripts/region_catalog.gd`.

| Id | Region | Folder | Full size | Phone size |
|---|---|---|---|---|
| 0 | Himalayan Mountains | HimalayanDawn | Summit.hdr | Mobile.hdr |
| 1 | Desert | TharSunset | Dunes.hdr | Mobile.hdr |
| 2 | Metropolitan City | MetroBlue | Skyline.hdr | Mobile.hdr |
| 3 | Dense Forest | CedarMist | Canopy.hdr | Mobile.hdr |
| 4 | Snow-covered Mountains | GlacierPass | Glacier.hdr | Mobile.hdr |
| 5 | Rural Villages | AravalliHarvest | Harvest.hdr | Mobile.hdr |
| 6 | Coastal Region | KonkanCove | Full.hdr | Mobile.hdr |
| 7 | Rocky Canyon | AmberCanyon | Full.hdr | Mobile.hdr |
| 8 | Industrial Region | HarbourLights | Full.hdr | Mobile.hdr |
| 9 | Tropical Hills | MonsoonGhats | Full.hdr | Mobile.hdr |

**Every one of the ten has its place:** its own region in the table. The owner's rule is "Use everything I send wherever possible".

**Use:** one random sky per trip among those that fit the region, weather and hour, together with the free skies below. Save the sky with the mission, load one at a time, add no second sun. `mission_weather()` in `scripts/weather_manager.gd` already picks weather and hour per trip and keeps them in the save; the sky should follow it.

**Checked by opening all ten:** left and right edges meet. Sun brightness is 260 to 450; MetroBlue 14, HarbourLights 17 and MonsoonGhats 2.7 have no visible sun.

**To handle**

- Size is 1774 x 887 (Mobile 1024 x 512). A 70 degree view shows only about 345 pixels of it, so it looks soft on a phone. Use larger masters if the owner sends them (4096 x 2048 would do). Otherwise use these for light and far sky, and cover the horizon with real terrain.
- KonkanCove: the beach and palms end in a blurred vertical line at the image edge. Turn that part away from the road or hide it behind terrain.
- One sky per region means one weather and one hour each. Other hours and weathers come from the free skies.

## Free skies chosen from Poly Haven

All CC0 (public domain, https://polyhaven.com/license), checked 31 Dec 2026, 2K HDR, 3 to 6 MB each. They are not in this repository: get them again from the page named here.

| Name and page | Makers | Regions | Look |
|---|---|---|---|
| [citrus_orchard_road_puresky](https://polyhaven.com/a/citrus_orchard_road_puresky) | Dimitrios Savva, Jarod Guest | Rural Villages, Tropical Hills, Himalayan Mountains | Dawn with broken clouds |
| [autumn_field_puresky](https://polyhaven.com/a/autumn_field_puresky) | Jarod Guest, Sergej Majboroda | Himalayan Mountains, Snow-covered Mountains, Rocky Canyon | Clear morning, low sun |
| [qwantani_noon_puresky](https://polyhaven.com/a/qwantani_noon_puresky) | Greg Zaal, Jarod Guest | Desert, Rocky Canyon, Coastal Region | Clear, strong midday sun |
| [kloofendal_48d_partly_cloudy_puresky](https://polyhaven.com/a/kloofendal_48d_partly_cloudy_puresky) | Greg Zaal, Jarod Guest | Metropolitan City, Himalayan Mountains, Rural Villages, Coastal Region | Midday, white clouds |
| [sunflowers_puresky](https://polyhaven.com/a/sunflowers_puresky) | Jarod Guest, Sergej Majboroda | Rural Villages, Dense Forest, Industrial Region | Midday, warm cloudy light |
| [qwantani_sunset_puresky](https://polyhaven.com/a/qwantani_sunset_puresky) | Greg Zaal, Jarod Guest | Desert, Coastal Region, Rocky Canyon | Golden sunset |
| [industrial_sunset_puresky](https://polyhaven.com/a/industrial_sunset_puresky) | Jarod Guest, Sergej Majboroda | Industrial Region, Metropolitan City | Sunset with cloud |
| [qwantani_dusk_2_puresky](https://polyhaven.com/a/qwantani_dusk_2_puresky) | Greg Zaal, Jarod Guest | All ten regions | Pink and blue dusk |
| [qwantani_moon_noon_puresky](https://polyhaven.com/a/qwantani_moon_noon_puresky) | Greg Zaal, Jarod Guest | Snow-covered Mountains, Desert, Coastal Region, Rural Villages | Night with bright moon |
| [qwantani_night_puresky](https://polyhaven.com/a/qwantani_night_puresky) | Greg Zaal, Jarod Guest | Himalayan Mountains, Desert, Metropolitan City | Night with stars |
| [mud_road_puresky](https://polyhaven.com/a/mud_road_puresky) | Sergey Rudavin, Jarod Guest | Dense Forest, Metropolitan City, Industrial Region | Grey, full cloud, for rain |
| [overcast_soil_puresky](https://polyhaven.com/a/overcast_soil_puresky) | Jarod Guest, Sergej Majboroda | Tropical Hills, Himalayan Mountains, Coastal Region | Dark heavy cloud, for storms |
| [kloofendal_misty_morning_puresky](https://polyhaven.com/a/kloofendal_misty_morning_puresky) | Greg Zaal | Dense Forest, Himalayan Mountains, Tropical Hills | Fog and mist |
| [snow_field_puresky](https://polyhaven.com/a/snow_field_puresky) | Jarod Guest, Sergej Majboroda | Snow-covered Mountains | Soft snow-day cloud |
| [belfast_sunset_puresky](https://polyhaven.com/a/belfast_sunset_puresky) | Greg Zaal, Dimitrios Savva, Jarod Guest | All ten regions | Purple dusk with cloud |
| [qwantani_dusk_1_puresky](https://polyhaven.com/a/qwantani_dusk_1_puresky) | Greg Zaal, Jarod Guest | All ten regions | Grey-blue dusk, low cloud |
| [rosendal_park_sunset_puresky](https://polyhaven.com/a/rosendal_park_sunset_puresky) | Dimitrios Savva, Jarod Guest | All ten regions | Clear pink dusk |
| [scythian_tombs_puresky](https://polyhaven.com/a/scythian_tombs_puresky) | Jarod Guest, Sergej Majboroda | Desert, Rocky Canyon | Dull beige cloud, base for a dust storm with brown fog |

Which hours and weathers each region still lacks, and how to fill them: "The skies" in [PICTURES.md](PICTURES.md).
