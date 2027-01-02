# Asset and dependency provenance

All project-specific meshes/materials, icon SVG and game code were created for this project. Vehicles, people, animals, goods, buildings and roadside things are free models, listed below. All sounds and the music are real recordings, listed under Sounds. There are no imported font files. The interface uses the Godot engine's built-in default font and theme system. Godot Engine itself is MIT-licensed; see the license included with your Godot installation and distribute Godot's required notices when exporting. No paid assets or third-party libraries are embedded. The project-specific code and art are delivered for the user's project; no external asset license claim is required.

Menu icons are original line drawings written as SVG text in `scripts/menu_kit.gd`.

## Free models

| Folder | From | Licence |
| --- | --- | --- |
| `assets/vehicles/` | Kayque Rotondo; Kay Lousberg (cars, taxi) | CC0, see `assets/vehicles/LICENCES.md` |
| `assets/models/people`, `buildings`, `cargo`, `nature`, `roadside` | Kayque Rotondo | CC0 |
| `assets/models/herd/`, `assets/vehicles/forklift.glb`, `hindu_temple_*`, `indian_*` | Mint (mint.gg) | CC0 |
| `assets/realism/life/` (people and animals at the road) | Mint (mint.gg), a page for each in docs/realism/PHONE_COPIES.csv | CC0; movement weights and browner skin added by tools/make_figures.py |
| `assets/models/workshop/` | Mint (mint.gg), pages `https://mint.gg/free-3d-models/` + metal-prefab-garage, rolling-shutter-door, stacked-tire-pile, engine-hoist-crane, wooden-workbench, red-oil-drum, industrial-gas-cylinder, blank-shop-signboard. Cut down for phones. | CC0 |
| `assets/truck_parts/` | Mint (mint.gg), same address + off-road-mud-tire (tyre_mud), low-poly-car-wheel (tyre_road, rim_star), alloy-wheel-rim (rim_spoke), brake-disc-and-caliper, coilover-shock-absorber (coil_spring), trumpet (air_horn), rugged-camping-flashlight (spot_lamp), cartoon-semi-truck (exhaust, visor), semi-truck-tractor (bumper), industrial-gas-cylinder (side_tank). Single parts, cut down, new materials. | CC0 |
| `assets/models/animals/` (not in this repository) | Quaternius | Free to use in games. Not published here as separate files, so Git ignores the folder. Copy them in with `tools/get_private_models.sh` before a build. Without them no animals cross. |

## Realistic look (branch v0.8-realism)

Every file in `assets/realism/` has its own line with maker, page and licence in [docs/realism/PHONE_COPIES.csv](realism/PHONE_COPIES.csv); `tests/test_realism_files.gd` fails when a line or a licence is missing.

| Folder | From | Licence |
| --- | --- | --- |
| `assets/realism/surfaces/` | Poly Haven (Dario Barresi, Charlotte Baglioni, Dimitrios Savva, Rob Tuytel, Amal Kumar, Rico Cilliers), ambientCG | CC0 |
| `assets/realism/skies/`, ten named after places | the owner's own skies | his own |
| `assets/realism/skies/`, the others | Poly Haven, makers in the list | CC0 |
| `assets/realism/far/`, `fx/`, `trees/` | the owner's own pictures | his own |

## The closed cabin (approved by the owner, 31 December 2026)

| Part | Maker and page | Licence |
|---|---|---|
| Inside of the cabin | Mint, https://mint.gg/free-3d-models/refrigerated-truck (inside skin traced from its cab) | CC0 |
| Steering wheel, seats, gear lever | Mint, https://mint.gg/free-3d-models/car-steering-wheel, /car-front-seat, /manual-gear-shifter | CC0 |
| Dashboard, door mirrors, pedals | Grab3D, https://grab3d.com/models/vehicles/car-dashboard/, /side-mirror/, /car-pedals/ | CC0 |

## Sounds

Real recordings by people, from freesound.org; none made by code or by an AI tool. Only two licences are used, and both allow a paid game: CC0 (no conditions) and CC BY (the maker is named, here and on the game's About page). All were cut, joined into loops, filtered and levelled by `tools/cut_sounds.py`. What each sound does in the game: [SOUNDS.md](SOUNDS.md).

<!-- sounds -->
| Recording | Maker | Licence | Used for |
| --- | --- | --- | --- |
| [Renault Master F3500 dCi135 Engine RPM Ramp 2 Mono.wav](https://freesound.org/s/425846/) | Soundholder | CC BY 3.0 | engines/dairy_pull |
| [Renault Master F3500 dCi135 Exterior Engine Start Up Idle And Drive Away Mono Follow.wav](https://freesound.org/s/425844/) | Soundholder | CC BY 3.0 | engines/mini_idle |
| [audi a4 b8 20tdi update engine set1 idle acceleration early gear shifting mono.wav](https://freesound.org/s/425397/) | Soundholder | CC BY 3.0 | engines/mini_pull |
| [Motorcycle-horn.wav](https://freesound.org/s/153049/) | Xampi8 | CC BY 3.0 | horns/scooter |
| [Truck Starting 001.wav](https://freesound.org/s/174618/) | yottasounds | CC BY 3.0 | engines/start_diesel, traffic/motor_van |
| [Bus horn long.wav](https://freesound.org/s/403981/) | arundasstp | CC BY 4.0 | horns/bus_long |
| [Bus horn short.wav](https://freesound.org/s/403980/) | arundasstp | CC BY 4.0 | horns/bus_1 |
| [Metal Scrape 3.wav](https://freesound.org/s/78488/) | Benboncan | CC BY 4.0 | hits/scrape |
| [Gentle Sea On Flat Beach.wav](https://freesound.org/s/43760/) | digifishmusic | CC BY 4.0 | places/sea |
| [Cash Register](https://freesound.org/s/360453/) | GowlerMusic | CC BY 4.0 | work/paid |
| [Heavy bag drop](https://freesound.org/s/545476/) | IENBA | CC BY 4.0 | hits/light_1, hits/plastic, work/crate_2 |
| [Whistle, Finger, Short, A.wav](https://freesound.org/s/423285/) | InspectorJ | CC BY 4.0 | people/man_2 |
| [Moped Motor.wav](https://freesound.org/s/78651/) | JustinBW | CC BY 4.0 | traffic/scooter |
| [Auto Rickshaw - Start Lever (One), Idling, Gain Change (Pretty Unusable), Engine Off.wav](https://freesound.org/s/261055/) | kalhan | CC BY 4.0 | traffic/auto |
| [Children Playing.wav](https://freesound.org/s/353052/) | murkertrer | CC BY 4.0 | places/children |
| [Child Laughing (wav file)](https://freesound.org/s/242932/) | OBXJohn | CC BY 4.0 | people/child_3 |
| [Heavy Impacts](https://freesound.org/s/232358/) | RICHERlandTV | CC BY 4.0 | hits/light_2, work/crate_1 |
| [Bleating goats](https://freesound.org/s/427814/) | seenms | CC BY 4.0 | animals/goat_2 |
| [Spray Paint.wav](https://freesound.org/s/90187/) | therentcollector | CC BY 4.0 | shop/spray |
| [truck brakes.flac](https://freesound.org/s/22885/) | tim.kahn | CC BY 4.0 | faults/brake_squeal |
| [old Eicher tractor.wav](https://freesound.org/s/157822/) | viertelnachvier | CC BY 4.0 | traffic/tractor |
| [auto-rickshaw-trip.wav](https://freesound.org/s/161817/) | xserra | CC BY 4.0 | horns/auto |
| [Traktori, vipu, vanha / Lever sounds of an old tractor, e.g. switch, accelerator, choke, metal creaking and clunking, clicks, Fordson Major, a 1928-1951 model, exterior](https://freesound.org/s/333999/) | YleArkisto | CC BY 4.0 | cab/gear_1, cab/gear_2 |
| [augarten_crows.wav](https://freesound.org/s/156227/) | akame | CC0 | places/crows |
| [Female voice - cartoon - huh / question / aham](https://freesound.org/s/202880/) | andrutzab | CC0 | people/woman_1, people/woman_3 |
| [Indian Street traffic Ambience 1.WAV](https://freesound.org/s/585569/) | Athul_PR | CC0 | places/city |
| [Air (or steam) pressure release](https://freesound.org/s/457294/) | brunoboselli | CC0 | cab/air_brake |
| [Diesel idle 1.wav](https://freesound.org/s/565598/) | C-V | CC0 | engines/cargo_idle |
| [Young girl laughing uncontrollably.mp3](https://freesound.org/s/164243/) | caculo | CC0 | people/child_1 |
| [Tools Ratchet.wav](https://freesound.org/s/181634/) | CapsLok | CC0 | shop/ratchet |
| [truck horn idling.wav](https://freesound.org/s/537583/) | cognito perceptu | CC0 | horns/cargo, horns/truck_2 |
| [chugging diesel (bus) and rev.MP3](https://freesound.org/s/418436/) | CraftyIndividual | CC0 | engines/tanker_pull |
| [R03-29-Large Truck Constant Engine.wav](https://freesound.org/s/487151/) | craigsmith | CC0 | engines/cargo_pull |
| [R03-32-Old Truck Engine Working Hard.wav](https://freesound.org/s/487152/) | craigsmith | CC0 | engines/feed_pull |
| [R19-48-Old Large Truck Start Idle Out.wav](https://freesound.org/s/487161/) | craigsmith | CC0 | engines/start_heavy |
| [R04-13-Noisy Engine Sputtering.wav](https://freesound.org/s/481707/) | craigsmith | CC0 | faults/sputter |
| [R22-03-Wagon Rolls with Rattles.wav](https://freesound.org/s/480035/) | craigsmith | CC0 | faults/body_rattle |
| [R20-30-Truck Drives in Low Gear.wav](https://freesound.org/s/487162/) | craigsmith | CC0 | traffic/truck |
| [Truck Horn](https://freesound.org/s/513741/) | danlucaz | CC0 | horns/water |
| [20120720Thunder.wav](https://freesound.org/s/161519/) | daveincamas | CC0 | places/thunder |
| [Grunting effort pushing something.wav](https://freesound.org/s/680135/) | DeqstersLab | CC0 | people/worker_1, people/worker_2, people/worker_3 |
| [Male Laughter.wav](https://freesound.org/s/119459/) | Eneasz | CC0 | people/man_1, people/man_3 |
| [Toddler hey.WAV](https://freesound.org/s/170786/) | esperar | CC0 | people/child_2 |
| [Dog Bark 4.wav](https://freesound.org/s/118964/) | esperri | CC0 | animals/dog_2 |
| [Honk Honk High Pitched Car Horn](https://freesound.org/s/721413/) | FartMuffin | CC0 | horns/mini |
| [Automatic Garage Roller Door Closing.wav](https://freesound.org/s/202667/) | freesoundjon01 | CC0 | shop/door_down |
| [acoustic guitar melody picking relaxing](https://freesound.org/s/523825/) | Garuda1982 | CC0 | music/road |
| [honk2.mp3](https://freesound.org/s/178402/) | genel | CC0 | horns/car_1 |
| [air horn close and loud.WAV](https://freesound.org/s/174819/) | goose278 | CC0 | horns/air, horns/hauler |
| [horn.wav](https://freesound.org/s/54086/) | guitarguy1985 | CC0 | horns/car_2 |
| [Diesel Truck Idling Front.wav](https://freesound.org/s/128160/) | ibirdfilm | CC0 | engines/water_idle |
| [Impact_Wrench.wav](https://freesound.org/s/644986/) | jfmc | CC0 | shop/air_gun_2 |
| [engine-knock.aif](https://freesound.org/s/535073/) | jlstaples | CC0 | faults/knock |
| [Cars - truck idling and revving.wav](https://freesound.org/s/433866/) | jodybruchon | CC0 | engines/pickup_idle, engines/pickup_pull |
| [Claxon de camión - efecto de sonido.mp3](https://freesound.org/s/691712/) | juani_00 | CC0 | horns/truck_1 |
| [car horn.wav](https://freesound.org/s/182474/) | keweldog | CC0 | horns/tractor |
| [general birdsong.wav](https://freesound.org/s/223127/) | keweldog | CC0 | places/birds, places/village |
| [Single Goat Bleating 2x](https://freesound.org/s/581240/) | Kinoton | CC0 | animals/goat_1 |
| [winter wind 01a.aiff](https://freesound.org/s/117504/) | klangfabrik | CC0 | places/wind |
| [car-horn.wav](https://freesound.org/s/125520/) | krissyeliot | CC0 | horns/pickup |
| [Crickets and Other Insects](https://freesound.org/s/155766/) | kslagerman | CC0 | places/forest |
| [Cows muing.wav](https://freesound.org/s/104877/) | Kulanen | CC0 | animals/cow_1, animals/cow_2 |
| [engine big truck diesel combine steady or idle.flac](https://freesound.org/s/637514/) | kyles | CC0 | engines/hauler_idle |
| [truck big diesel engine work up a hill sustained rev and pass by2.flac](https://freesound.org/s/637914/) | kyles | CC0 | engines/hauler_pull |
| [bus coach ext diesel truck engine idle throaty.flac](https://freesound.org/s/453415/) | kyles | CC0 | engines/tanker_idle |
| [engine idle van diesel exhaust CBC microwave truck side4 nearby.flac](https://freesound.org/s/453995/) | kyles | CC0 | engines/dairy_idle |
| [auto int real rattly driving bumpy road fast speed 50kmph rear.flac](https://freesound.org/s/362045/) | kyles | CC0 | faults/tyre_hum |
| [truck large diesel real pass medium speed honk horn doppler echo Gaza 2016.wav](https://freesound.org/s/406884/) | kyles | CC0 | horns/feed |
| [bus coach ext pull up brake air release idle.wav](https://freesound.org/s/454420/) | kyles | CC0 | traffic/bus |
| [Filling Teapot](https://freesound.org/s/182839/) | LanDub | CC0 | work/pour |
| [Starting Truck Engine.mp3](https://freesound.org/s/530052/) | Legnalegna55 | CC0 | engines/start_pickup |
| [LBS_FX DOG Small Alert Bark001.wav](https://freesound.org/s/163459/) | LittleBigSounds | CC0 | animals/dog_1 |
| [India outdoor crowd.WAV](https://freesound.org/s/423510/) | Martin.Sadoux | CC0 | places/crowd |
| [Industrial Air Horn](https://freesound.org/s/131930/) | mcpable | CC0 | horns/deep, horns/tanker |
| [tire_rolling_1.wav](https://freesound.org/s/390798/) | mhad | CC0 | cab/gravel |
| [Car Not Starting](https://freesound.org/s/216531/) | Moondogg | CC0 | engines/start_hard |
| [Soft, Chilled Crickets Field Recording](https://freesound.org/s/202749/) | moto_harmony | CC0 | places/night |
| [laugh5_woman.wav](https://freesound.org/s/72695/) | moxobna | CC0 | people/woman_2 |
| [Garage Door Open.wav](https://freesound.org/s/200981/) | NHumphrey | CC0 | shop/door_up |
| [Car rolling on asphalt .wav](https://freesound.org/s/591079/) | orlandorizo | CC0 | cab/road |
| [bus.WAV](https://freesound.org/s/238965/) | Pixanaut | CC0 | engines/water_pull, faults/gear_whine |
| [Car/Auto Mechanic Shop](https://freesound.org/s/266626/) | producerdan | CC0 | places/works |
| [Truck Engine Idle Loops.flac](https://freesound.org/s/187564/) | qubodup | CC0 | engines/feed_idle |
| [Klakson Telolet (Indonesian Big Bus Custom Horn)](https://freesound.org/s/371450/) | redafs | CC0 | horns/bus_2, horns/tune |
| [Heavy rain.wav](https://freesound.org/s/161127/) | reelworldstudio | CC0 | places/rain |
| [toolbox automobile workshop.wav](https://freesound.org/s/143906/) | ruicustodio | CC0 | shop/tools |
| [Rain over a car](https://freesound.org/s/140774/) | Sam80 | CC0 | places/rain_roof |
| [Scrap metal dropping / crashing](https://freesound.org/s/587443/) | SamsterBirdies | CC0 | hits/heavy_1, hits/heavy_2 |
| [DEFLATING TYRE](https://freesound.org/s/457443/) | SamuelGremaud | CC0 | faults/air_hiss |
| [Air Impact Wrench](https://freesound.org/s/349398/) | sevenbsb | CC0 | shop/air_gun_1 |
| [Squeaky Wheels.wav](https://freesound.org/s/389687/) | Shamewap | CC0 | faults/spring_squeak |
| [horn, hooter.WAV](https://freesound.org/s/571317/) | specrad1 | CC0 | horns/dairy |
| [truck backup beeps](https://freesound.org/s/196567/) | tambascot | CC0 | cab/reverse_beep |
| [Grinding Gears and Steady Clinking.wav](https://freesound.org/s/535021/) | Ted_Erski | CC0 | faults/gear_grind |
| [120621 Car engine idle variations, 'turn it off', Blyth.wav](https://freesound.org/s/616598/) | TRP | CC0 | traffic/car |
| [Garage Door Opening & Closing.wav](https://freesound.org/s/572097/) | twickabrick | CC0 | shop/lift |
<!-- /sounds -->

## Skills for AI helpers

Text files in `.claude/skills/`, not part of the app, copied unchanged with their licence files. List: docs/SKILLS_AND_AGENTS.md.

| Files | Maker and page | Licence |
|---|---|---|
| using-superpowers, writing-plans, executing-plans, systematic-debugging, verification-before-completion, dispatching-parallel-agents | Jesse Vincent, https://github.com/obra/superpowers | MIT |
| caveman | Julius Brussee, https://github.com/JuliusBrussee/caveman | Apache 2.0, with an MIT licence file and a NOTICE |

## Ground of the villages (P08, 1 January 2027)

| Files | Maker | Where from | Licence |
|---|---|---|---|
| surfaces/meadow, surfaces/grey_cliff | ambientCG (Ground037, Rock023) | https://github.com/TokisanGames/Terrain3D, project/demo/assets/textures, asset_licenses.txt | CC0 1.0 |
| surfaces/grass_soil, surfaces/field_soil | cc0textures.com, now ambientCG | https://github.com/Zylann/godot_hterrain_demo, README.md names the source | CC0 1.0 |
| trees/wheat | Ajay | docs/source_art/09_plants_wheat/plants_wheat.png on main, unchanged there | his own |

## Ground of the other regions and more free models (1 January 2027)

Surfaces from Poly Haven and ambientCG, all CC0 1.0, by way of the public mirrors github.com/zuujis-cc0 (each README: "dedicated to the public domain under CC0 ... Use them in any game, free or paid"). Names, makers and pages: docs/realism/PHONE_COPIES.csv. Models from branch v0.8-free-models (Mint and Poly Haven, CC0), list in the same file. trees/snowy_conifers: Ajay's own picture.

House fronts of the city: ambientCG Facade018 to Facade022, CC0 1.0, from github.com/zuujis-cc0/ambientcg-materials-facade.
