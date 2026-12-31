# Sounds

All sounds are real recordings from freesound.org. The owner wants no sound made by an AI tool, and the old ones that were made by code are gone. He approves every sound before it is used: he hears them on a listening page and ticks them (31 December 2026: all first choices ticked and saved).

| File | What it does |
| --- | --- |
| `scripts/truck_voice.gd` | Rules only, no players: engine, worn parts, start, words for the workshop |
| `scripts/sound_bank.gd` | Which file belongs to which use; loads what one trip needs and lets the rest go |
| `scripts/game_audio.gd` | Plays it: volumes, cabin, tunnel, weather, workshop |
| `scripts/road_sounds.gd` | Traffic, horns, people and animals, heard from their side |
| `tools/sound_list.json` | Every sound: recording, maker, licence, from second to second |
| `tools/cut_sounds.py` | Cuts the files from the recordings; `--credits` writes the lists here and in [ASSET_LICENSES.md](ASSET_LICENSES.md) |

## How a truck sounds

Each of the 8 trucks has its own engine (one recording at rest, one pulling, mixed by engine speed and throttle) and its own horn. A new truck has only its engine, tyres and the driver's clicks. Wear and damage add recorded sounds on top. They follow the same wear that the workshop repairs, so they are gone after the repair.

| You hear | Worn part | Starts at | Loudest at |
| --- | --- | --- | --- |
| Knocking engine | engine | 35 % | 85 % |
| Engine runs unevenly | engine, fuel system, crash damage | 68 % | 100 % |
| Squealing brakes, when braking | brakes | 35 % | 85 % |
| Air leaks (trucks with air brakes) | brakes | 60 % | 95 % |
| Rattling body, more on bumps | bodywork, frame, platform, crash damage | 25 % | 80 % |
| Squeaking springs, on bumps | suspension | 35 % | 85 % |
| Humming tyres, with speed | tyres | 35 % | 85 % |
| Whining gearbox | gearbox | 35 % | 85 % |

- At most three of these are played at once, the loudest first.
- A worn engine or fuel system, or a damaged truck, turns the starter for a while before it runs. A worn-out gearbox grinds at each gear change.
- The table is `FAULTS` in `truck_voice.gd`: change the numbers there. `complaints(wear, damage)` names what is heard, for the workshop.

## Limits and volumes

- Never more than 12 sounds at once, 7 on a weak phone. A trip holds about 2 MB, all files together are 3.6 MB.
- Volume switches: main, engine, horn, cabin and worn parts, traffic and people (with animals and places), wind and rain, music.
- Inside the cabin the outside world is duller and rain falls on the roof.

## For other parts of the game

- **Tunnel:** call `sounds.tunnel(0..1)`; 0 is open road, 1 is deep inside.
- **Service centre:** `sounds.workshop(name, settings)` plays `door_down`, `door_up`, `tools`, `air_gun`, `spray` or `lift` and returns its length in seconds; `workshop_stop()` ends it.
- **One sound:** `sounds.cue("crate", loudness, settings)`; names are in `CUES` in `sound_bank.gd`.

## Test

- `godot --headless --path . --script res://tests/test_sounds.gd`: different engines and horns, no loop clicks, wear heard and gone after repair, the limit of 12, volumes, cabin, tunnel, workshop.
- `godot --headless --path . --script res://tools/hear_truck.gd -- FOLDER truck_0 service broken`: records what the game plays into wav files, to listen to without a phone.

## To change a sound

1. Find a recording that is CC0 or CC BY (not NC, not from a game or a film) and let the owner hear it.
2. Put its mp3 in a folder as `NUMBER.mp3`, add it to `tools/sound_list.json`, and run `python3 tools/cut_sounds.py FOLDER name`.
3. Run `python3 tools/cut_sounds.py --credits`. A new CC BY maker must also be named on the About page (`MAKERS` in `scripts/sound_bank.gd`).

## Left to do

- Listen on a real phone: loudness between sounds and with the phone's small speaker.
- Join the service centres and the tunnels, which have their own branches, to the two calls above.
- A song or two more for driving; the player's own songs already work.

## Every sound and its recording

<!-- sounds -->
| Sound | Recording | Maker | Licence |
| --- | --- | --- | --- |
| engines/pickup_idle | [433866](https://freesound.org/s/433866/) | jodybruchon | CC0 |
| engines/pickup_pull | [433866](https://freesound.org/s/433866/) | jodybruchon | CC0 |
| engines/cargo_idle | [565598](https://freesound.org/s/565598/) | C-V | CC0 |
| engines/cargo_pull | [487151](https://freesound.org/s/487151/) | craigsmith | CC0 |
| engines/hauler_idle | [637514](https://freesound.org/s/637514/) | kyles | CC0 |
| engines/hauler_pull | [637914](https://freesound.org/s/637914/) | kyles | CC0 |
| engines/tanker_idle | [453415](https://freesound.org/s/453415/) | kyles | CC0 |
| engines/tanker_pull | [418436](https://freesound.org/s/418436/) | CraftyIndividual | CC0 |
| engines/dairy_idle | [453995](https://freesound.org/s/453995/) | kyles | CC0 |
| engines/dairy_pull | [425846](https://freesound.org/s/425846/) | Soundholder | CC BY 3.0 |
| engines/feed_idle | [187564](https://freesound.org/s/187564/) | qubodup | CC0 |
| engines/feed_pull | [487152](https://freesound.org/s/487152/) | craigsmith | CC0 |
| engines/mini_idle | [425844](https://freesound.org/s/425844/) | Soundholder | CC BY 3.0 |
| engines/mini_pull | [425397](https://freesound.org/s/425397/) | Soundholder | CC BY 3.0 |
| engines/water_idle | [128160](https://freesound.org/s/128160/) | ibirdfilm | CC0 |
| engines/water_pull | [238965](https://freesound.org/s/238965/) | Pixanaut | CC0 |
| engines/start_pickup | [530052](https://freesound.org/s/530052/) | Legnalegna55 | CC0 |
| engines/start_diesel | [174618](https://freesound.org/s/174618/) | yottasounds | CC BY 3.0 |
| engines/start_heavy | [487161](https://freesound.org/s/487161/) | craigsmith | CC0 |
| engines/start_hard | [216531](https://freesound.org/s/216531/) | Moondogg | CC0 |
| faults/knock | [535073](https://freesound.org/s/535073/) | jlstaples | CC0 |
| faults/sputter | [481707](https://freesound.org/s/481707/) | craigsmith | CC0 |
| faults/brake_squeal | [22885](https://freesound.org/s/22885/) | tim.kahn | CC BY 4.0 |
| faults/air_hiss | [457443](https://freesound.org/s/457443/) | SamuelGremaud | CC0 |
| faults/body_rattle | [480035](https://freesound.org/s/480035/) | craigsmith | CC0 |
| faults/spring_squeak | [389687](https://freesound.org/s/389687/) | Shamewap | CC0 |
| faults/tyre_hum | [362045](https://freesound.org/s/362045/) | kyles | CC0 |
| faults/gear_whine | [238965](https://freesound.org/s/238965/) | Pixanaut | CC0 |
| faults/gear_grind | [535021](https://freesound.org/s/535021/) | Ted_Erski | CC0 |
| cab/gear_1 | [333999](https://freesound.org/s/333999/) | YleArkisto | CC BY 4.0 |
| cab/gear_2 | [333999](https://freesound.org/s/333999/) | YleArkisto | CC BY 4.0 |
| cab/air_brake | [457294](https://freesound.org/s/457294/) | brunoboselli | CC0 |
| cab/reverse_beep | [196567](https://freesound.org/s/196567/) | tambascot | CC0 |
| cab/road | [591079](https://freesound.org/s/591079/) | orlandorizo | CC0 |
| cab/gravel | [390798](https://freesound.org/s/390798/) | mhad | CC0 |
| horns/pickup | [125520](https://freesound.org/s/125520/) | krissyeliot | CC0 |
| horns/cargo | [537583](https://freesound.org/s/537583/) | cognito perceptu | CC0 |
| horns/hauler | [174819](https://freesound.org/s/174819/) | goose278 | CC0 |
| horns/tanker | [131930](https://freesound.org/s/131930/) | mcpable | CC0 |
| horns/dairy | [571317](https://freesound.org/s/571317/) | specrad1 | CC0 |
| horns/feed | [406884](https://freesound.org/s/406884/) | kyles | CC0 |
| horns/mini | [721413](https://freesound.org/s/721413/) | FartMuffin | CC0 |
| horns/water | [513741](https://freesound.org/s/513741/) | danlucaz | CC0 |
| horns/deep | [131930](https://freesound.org/s/131930/) | mcpable | CC0 |
| horns/air | [174819](https://freesound.org/s/174819/) | goose278 | CC0 |
| horns/bus_long | [403981](https://freesound.org/s/403981/) | arundasstp | CC BY 4.0 |
| horns/tune | [371450](https://freesound.org/s/371450/) | redafs | CC0 |
| horns/car_1 | [178402](https://freesound.org/s/178402/) | genel | CC0 |
| horns/car_2 | [54086](https://freesound.org/s/54086/) | guitarguy1985 | CC0 |
| horns/bus_1 | [403980](https://freesound.org/s/403980/) | arundasstp | CC BY 4.0 |
| horns/bus_2 | [371450](https://freesound.org/s/371450/) | redafs | CC0 |
| horns/truck_1 | [691712](https://freesound.org/s/691712/) | juani_00 | CC0 |
| horns/truck_2 | [537583](https://freesound.org/s/537583/) | cognito perceptu | CC0 |
| horns/auto | [161817](https://freesound.org/s/161817/) | xserra | CC BY 4.0 |
| horns/scooter | [153049](https://freesound.org/s/153049/) | Xampi8 | CC BY 3.0 |
| horns/tractor | [182474](https://freesound.org/s/182474/) | keweldog | CC0 |
| traffic/auto | [261055](https://freesound.org/s/261055/) | kalhan | CC BY 4.0 |
| traffic/scooter | [78651](https://freesound.org/s/78651/) | JustinBW | CC BY 4.0 |
| traffic/car | [616598](https://freesound.org/s/616598/) | TRP | CC0 |
| traffic/motor_van | [174618](https://freesound.org/s/174618/) | yottasounds | CC BY 3.0 |
| traffic/bus | [454420](https://freesound.org/s/454420/) | kyles | CC0 |
| traffic/truck | [487162](https://freesound.org/s/487162/) | craigsmith | CC0 |
| traffic/tractor | [157822](https://freesound.org/s/157822/) | viertelnachvier | CC BY 4.0 |
| people/man_1 | [119459](https://freesound.org/s/119459/) | Eneasz | CC0 |
| people/man_2 | [423285](https://freesound.org/s/423285/) | InspectorJ | CC BY 4.0 |
| people/man_3 | [119459](https://freesound.org/s/119459/) | Eneasz | CC0 |
| people/woman_1 | [202880](https://freesound.org/s/202880/) | andrutzab | CC0 |
| people/woman_2 | [72695](https://freesound.org/s/72695/) | moxobna | CC0 |
| people/woman_3 | [202880](https://freesound.org/s/202880/) | andrutzab | CC0 |
| people/child_1 | [164243](https://freesound.org/s/164243/) | caculo | CC0 |
| people/child_2 | [170786](https://freesound.org/s/170786/) | esperar | CC0 |
| people/child_3 | [242932](https://freesound.org/s/242932/) | OBXJohn | CC BY 4.0 |
| people/worker_1 | [680135](https://freesound.org/s/680135/) | DeqstersLab | CC0 |
| people/worker_2 | [680135](https://freesound.org/s/680135/) | DeqstersLab | CC0 |
| people/worker_3 | [680135](https://freesound.org/s/680135/) | DeqstersLab | CC0 |
| animals/goat_1 | [581240](https://freesound.org/s/581240/) | Kinoton | CC0 |
| animals/goat_2 | [427814](https://freesound.org/s/427814/) | seenms | CC BY 4.0 |
| animals/cow_1 | [104877](https://freesound.org/s/104877/) | Kulanen | CC0 |
| animals/cow_2 | [104877](https://freesound.org/s/104877/) | Kulanen | CC0 |
| animals/dog_1 | [163459](https://freesound.org/s/163459/) | LittleBigSounds | CC0 |
| animals/dog_2 | [118964](https://freesound.org/s/118964/) | esperri | CC0 |
| places/city | [585569](https://freesound.org/s/585569/) | Athul_PR | CC0 |
| places/crowd | [423510](https://freesound.org/s/423510/) | Martin.Sadoux | CC0 |
| places/village | [223127](https://freesound.org/s/223127/) | keweldog | CC0 |
| places/forest | [155766](https://freesound.org/s/155766/) | kslagerman | CC0 |
| places/birds | [223127](https://freesound.org/s/223127/) | keweldog | CC0 |
| places/sea | [43760](https://freesound.org/s/43760/) | digifishmusic | CC BY 4.0 |
| places/crows | [156227](https://freesound.org/s/156227/) | akame | CC0 |
| places/works | [266626](https://freesound.org/s/266626/) | producerdan | CC0 |
| places/night | [202749](https://freesound.org/s/202749/) | moto_harmony | CC0 |
| places/children | [353052](https://freesound.org/s/353052/) | murkertrer | CC BY 4.0 |
| places/wind | [117504](https://freesound.org/s/117504/) | klangfabrik | CC0 |
| places/rain | [161127](https://freesound.org/s/161127/) | reelworldstudio | CC0 |
| places/rain_roof | [140774](https://freesound.org/s/140774/) | Sam80 | CC0 |
| places/thunder | [161519](https://freesound.org/s/161519/) | daveincamas | CC0 |
| hits/light_1 | [545476](https://freesound.org/s/545476/) | IENBA | CC BY 4.0 |
| hits/light_2 | [232358](https://freesound.org/s/232358/) | RICHERlandTV | CC BY 4.0 |
| hits/heavy_1 | [587443](https://freesound.org/s/587443/) | SamsterBirdies | CC0 |
| hits/heavy_2 | [587443](https://freesound.org/s/587443/) | SamsterBirdies | CC0 |
| hits/plastic | [545476](https://freesound.org/s/545476/) | IENBA | CC BY 4.0 |
| hits/scrape | [78488](https://freesound.org/s/78488/) | Benboncan | CC BY 4.0 |
| work/crate_1 | [232358](https://freesound.org/s/232358/) | RICHERlandTV | CC BY 4.0 |
| work/crate_2 | [545476](https://freesound.org/s/545476/) | IENBA | CC BY 4.0 |
| work/paid | [360453](https://freesound.org/s/360453/) | GowlerMusic | CC BY 4.0 |
| shop/door_down | [202667](https://freesound.org/s/202667/) | freesoundjon01 | CC0 |
| shop/door_up | [200981](https://freesound.org/s/200981/) | NHumphrey | CC0 |
| shop/ratchet | [181634](https://freesound.org/s/181634/) | CapsLok | CC0 |
| shop/tools | [143906](https://freesound.org/s/143906/) | ruicustodio | CC0 |
| shop/air_gun_1 | [349398](https://freesound.org/s/349398/) | sevenbsb | CC0 |
| shop/air_gun_2 | [644986](https://freesound.org/s/644986/) | jfmc | CC0 |
| shop/spray | [90187](https://freesound.org/s/90187/) | therentcollector | CC BY 4.0 |
| shop/lift | [572097](https://freesound.org/s/572097/) | twickabrick | CC0 |
| work/pour | [182839](https://freesound.org/s/182839/) | LanDub | CC0 |
| music/road | [523825](https://freesound.org/s/523825/) | Garuda1982 | CC0 |
<!-- /sounds -->
