# Pictures for the realism phase

> A list. Work with it only through the steps of [PLAN.md](PLAN.md). The owner gave the start on 31 December 2026 ("After this start with the realism part"), after the v0.7 test app.

**The owner's standing rule (31 Dec 2026): "Use everything I send wherever possible".** Every picture and sky he sent gets a place in the game where it fits, and this page names that place. Only what truly cannot fit stays out, with the reason next to it (see "What stays out").

**His answers to 18 questions about realism are in [ANSWERS.md](ANSWERS.md).** In short: desert first, one region at a time, cabin before everything else, the player chooses the side of the steering wheel, 30 pictures a second before detail.

His other words: "Register these assets for our future realism phase. Use them according to their intended purpose, optimize for Android, preserve image quality and maintain 30 FPS." and "hdr environment should change randomly".

**Pictures that are missing** (31 December 2026): "If you need to put any paintings and needs to create posters, signboard and all write promot for that and give me on the last". Make no painting, poster or signboard and use no paid picture maker. Look here first whether he already sent one; if not, use a plain stand-in and add one entry to the list of prompts (file name, use, size, see-through or not, the full prompt, invented names only, exact words on signs in Hindi and English). He gets the whole list at the end.

**In the game so far:** small copies of his ten skies, seven rocky canyon views, seven dust pictures, two of rain on glass and four tree sheets are made; only the skies are in use. Each copy with its master is a line in PHONE_COPIES.csv.

**Where the masters are**

| What | Where | In this repository |
|---|---|---|
| 130 pictures: 22 groups of 5, plus 20 bonus trees | `docs/source_art/` **on branch main** (the v0.7 branches do not have the folder). Read its `README.md`, `FIELD_GUIDE.txt` and `brief.txt`. | yes, about 140 MB; `.gdignore` keeps it out of the app |
| 44 HD pictures: the same 22 groups, two new designs each (`_A`, `_B`) | https://github.com/ajay34230/beyond-roads-hd-assets, commit 3eb7318. Listed below under "The 44 HD pictures". | no: that repository is the master place, 93 MB. Do not copy it here. |
| 10 HDR skies made by the owner, one per region | `docs/source_art/HDR/` on branch main, commit 9ae0845 | yes; notes in [SKIES.md](SKIES.md) |
| 60 tree pictures (6 kinds, 10 each) | from the owner. 20 of them are the bonus trees above. The other 40 are only with the owner: ask him. | 20 of 60 |
| 18 free HDR skies | Poly Haven, CC0; names and links in [SKIES.md](SKIES.md) | no, download again |
| 22 mood pictures (10 regions, 12 quality targets) | with the owner. References only, in his words: "These sew mostly references of what I want in the realism... I want graphics like that". Their look is the quality target; the pictures stay out of the game and this repository. | no, on purpose |

Never edit a master; make smaller copies. To see the folder from a v0.7 branch: `git fetch origin main && git show origin/main:docs/source_art/README.md`.

**About the trees he said:** "these should feel like real trees make them like that but don't create 3d models of these... no need to make the leaves move but should feel real structure". Then: "Wait for realism". An untested first try at a packing tool is on branch `v0.7-tree-pictures`.

## The pictures and their place

v1 is the file with the plain name, v2 to v5 end in _02 to _05. Phone size is the copy to make for a 4 GB phone; the MB is an estimate with ETC2 or ASTC compression and mipmaps, to be measured. "Turn" means one version per trip.

| # | Group (5 each) | Place in the game | Plan step | Versions | Watch out for | Phone size |
|---|---|---|---|---|---|---|
| 1 | Himalayan far view | horizon, region 0 | R09.06, R09.14 | turn, all 5 | see "Far views" | 1536 x 384, 0.8 MB |
| 2 | City far view | horizon, region 2 | R09.05, R09.06 | turn; v4 only by water | v4 shows a lake | same |
| 3 | Snow far view | horizon, region 4 | R09.06 | turn | see "Far views" | same |
| 4 | Canyon far view | horizon, region 7 | R09.06 | turn | see "Far views" | same |
| 5 | Industrial far view | horizon, region 8 | R09.05, R09.06 | turn, only on the sea side | all stand behind water | same |
| 6 | Tropical far view | horizon, region 9 | R09.06, R09.11 | turn | mist is baked in | same |
| 7 | Snowy conifers | middle and far forest, region 4 | R08.02, R09.02, R09.07 | all 15 trees mixed | some trees repeat between sheets | 1024 x 512, 0.7 MB |
| 8 | Tropical trees | middle distance, regions 9 and 6 | R08.02, R09.02, R09.07 | all 15 mixed | about 300 px high, not near the road | 1024 x 512, 0.7 MB |
| 9 | Wheat edge | field borders, region 5 | R08.03, R08.09 | v1 to v5 along the road | only the bottom 345 px hold wheat | 1536 x 256, 0.5 MB |
| 10 | Row of shops | fronts of far and middle shops, regions 2 and 5 | R08.10, R09.05 | v1 best; mix all 5 in a street | flat front: needs side walls and depth near the road | 1024 x 1024, 0.7 MB |
| 11 | Himalayan house | house fronts, region 0 | R08.10, R09.05 | v1 best; mix all 5 | as above | 1024 x 1024, 0.7 MB |
| 12 | Blue highway truck | model guide for truck 1; v2 to v5 as garage cards | R10.01 to R10.04 | v1 most detailed | axle counts differ between views | guide 0; card 512 x 256 |
| 13 | Orange tipper | model guide for truck 2; v2 to v5 as garage cards | R10.01 to R10.03 | v1 most detailed | check roof lamps and wheel spacing | guide 0; card 512 x 256 |
| 14 | Green off-road truck | model guide for truck 3; v2 to v5 as garage cards | R10.01 to R10.03 | v1 most detailed | looks military: keep it civilian | guide 0; card 512 x 256 |
| 15 | Modern cabin | guide for the 3D cabin of trucks 1 and 2 | R10.05, R10.06, R10.18 | v2 to v5, wheel on the right for India | v1 has the wheel on the left and shows legs: use it for the left-hand cabin (see "Cabins and trucks"), without the legs | guide 0 |
| 16 | Gauge faces | dials in every cabin | R10.07 to R10.11, R10.24 | one style per truck | no numbers or needles: add them as live parts | 768 x 512, 0.5 MB |
| 17 | Old cabin | guide for the 3D cabin of truck 3 | R10.05, R10.18 | v2 to v5, wheel on the right | v1 as in 15 | guide 0 |
| 18 | Trailer side art | both sides of the white trailer, choice in the garage | R16.10, R16.17 | all 5 as choices | never mirror, or BEYOND ROADS reads backwards | 1536 x 512, 0.5 MB |
| 19 | Mud and dust marks | marks that grow on trucks, cleared by washing | R10.26, R10.28 | mix all 5 | also has rust: only on old trucks | 768 x 512, 0.7 MB |
| 20 | Rain on glass | windscreen in rain, cleared by the wipers | R07.21, R07.22 | turn | the five share one rain field; use brightness as the mask | 512 x 512, 0.2 MB |
| 21 | Billboards | roadside boards, regions 2, 5 and 8 | R08.11, R08.15 | 20 posters mixed, no neighbour repeats | cut away the grey gaps | 1024 x 512, 0.7 MB |
| 22 | Dust and smoke | dust on dirt roads (top row), exhaust (bottom row) | R20.09, R20.11 | v1 to v5 mixed | black background: use brightness as opacity; keep few on screen, they cost frame time | 768 x 512, 0.7 MB |
| B | 20 bonus trees | same as the 60 trees below | R08.02 | | | |

**Far views.** The sky is baked in and land fills only about the lower third. Cut the land out (make the sky transparent) so that the changing HDR sky shows behind it, and tint it to the hour, or a blue noon sky stands behind a sunset. Hide the lower edge with terrain and check the join at the left and right ends.

## The 44 HD pictures

Repository `ajay34230/beyond-roads-hd-assets`, commit 3eb7318, all 44 opened. The number is the group in the table above; its place, plan steps and phone size hold here too unless a line says otherwise. Sizes: 1536 x 1024, except house, shops and rain 1254 x 1254, gauges 4608 x 3072, trailer art 6144 x 2048.

| # | Picture | What it shows | Place in the game | Watch out for |
|---|---|---|---|---|
| 1 | far_himalayan_mountains_A | snow peaks behind three green ridges | horizon, region 0 | pale sky baked in |
| 1 | far_himalayan_mountains_B | open valley, lower far peaks | horizon, region 0, valley roads | same |
| 2 | far_metropolitan_city_A | brick and stone towers behind trees | horizon, region 2, all roads | same |
| 2 | far_metropolitan_city_B | glass towers behind a river | horizon, region 2, only on the water side | same, and water in front |
| 3 | far_snow_mountains_A | glacier bowl | horizon, region 4 | pale sky baked in |
| 3 | far_snow_mountains_B | dark rock ridges, forest at the foot | horizon, region 4, cloudy trips | same |
| 4 | far_rocky_canyon_A | red towers on the left, long cliff | horizon, region 7; also far off in region 1 | same |
| 4 | far_rocky_canyon_B | layered canyon walls | horizon, region 7 | same |
| 5 | far_industrial_region_A | red cranes, tanks, two striped chimneys | horizon, region 8, sea side | same, and water in front |
| 5 | far_industrial_region_B | power station, green cranes | horizon, region 8, sea side | same |
| 6 | far_tropical_hills_A | steep green hills, waterfall | horizon, region 9, mist and rain trips | sky and mist baked in |
| 6 | far_tropical_hills_B | flat hills, waterfall on the right | horizon, region 9 | same |
| 7 | plants_snowy_conifers_A, _B | three snowy trees each, 920 to 980 px high | region 4 and high passes of region 0, **also near the road** | clean transparency |
| 8 | plants_tropical_trees_A | coconut palm, fan palm, wide banyan with hanging roots | regions 9 and 6, near the road; banyan as a single tree at villages | clean transparency; the banyan's crown touches the next tree, so cut by hand |
| 8 | plants_tropical_trees_B | coconut palm, date palm, tall jungle tree | regions 9 and 6, near the road | same |
| 9 | plants_wheat_A | yellow wheat, some green | field borders, region 5, fair weather | the stalks end about 95 px above the lower edge: cut that strip off |
| 9 | plants_wheat_B | ripe red-brown wheat | field borders, region 5, dry and evening trips | same |
| 10 | building_shops_A | brick arches, wooden shops, one shutter | old streets of region 2, markets of region 5 | flat front; name boards are blank: add names as live text |
| 10 | building_shops_B | plain concrete, striped awnings | new streets of regions 2 and 8 | same |
| 11 | building_himalayan_house_A | long blue balcony, stone below | houses, region 0 | flat front |
| 11 | building_himalayan_house_B | green bay window, big wooden door | houses, region 0; mixes with A in one village | flat front |
| 12 | truck_highway_sheet_A | long-nose truck, chrome, two rear axles | **model guide for truck 1** | A and B have different axle counts: never mix them in one model |
| 12 | truck_highway_sheet_B | rounded nose, extra axles | garage card and guide for a later second highway truck | as above |
| 13 | truck_tipper_sheet_A | four axles, sloped tub | **model guide for truck 2** | wheel spacing differs from B |
| 13 | truck_tipper_sheet_B | one front and three rear axles, straight tub | garage card and guide for a later tipper | as above |
| 14 | truck_offroad_sheet_A | round nose, canvas cover | **model guide for truck 3** | looks military: other paint, no army marks |
| 14 | truck_offroad_sheet_B | flat grille, canvas cover | garage card and guide for a later variant | same |
| 15 | cabin_highway_A | wheel on the right | **guide for the cabins of trucks 1 and 2** | |
| 15 | cabin_highway_B | wheel on the left | left-hand cabin, see "Cabins and trucks" | |
| 16 | gauge_faces_A | six dials, chrome ring, blue-black, white marks | highway truck and tipper | blank: numbers and needles are live parts |
| 16 | gauge_faces_B | six dials, brass ring, fine marks | off-road truck and old cabins | same |
| 17 | cabin_offroad_A | wheel on the right, dark green | **guide for the cabin of truck 3** | |
| 17 | cabin_offroad_B | wheel on the left, light green | left-hand cabin, see "Cabins and trucks" | |
| 18 | trailer_side_art_A | sun, peaks, name in one line | trailer side, choice in the garage | never mirror |
| 18 | trailer_side_art_B | name in two lines, orange road | trailer side, choice in the garage | never mirror |
| 19 | dirt_splashes_A | brown mud, dust, soot, rust | marks on trucks in wet and forest regions | rust only on old trucks |
| 19 | dirt_splashes_B | red mud, sand, soot, rust | marks in regions 1, 7 and 9 | same |
| 20 | fx_rain_on_glass_A | few small drops | windscreen in **light rain** | on black: use brightness as opacity |
| 20 | fx_rain_on_glass_B | many big drops and runs | windscreen in **heavy rain and storm** | same |
| 21 | billboards_A | clay cup of tea, tyres, family at a lake, mangoes | roadside boards, regions 5, 0 and 9 | four on one sheet: cut away the grey gaps |
| 21 | billboards_B | glass of tea, truck tyre, family in the mountains, mangoes | roadside boards, regions 2, 8 and 0 | same |
| 22 | fx_dust_smoke_A | thin dust and smoke | slow driving, light exhaust | on black: use brightness as opacity; few on screen |
| 22 | fx_dust_smoke_B | thick dust and smoke | fast on dirt roads, a hot or worn engine | same |

**Bigger for real?** Checked at full size: gauge faces and trailer art have clean edges at their full size, so they are not blown up. They are flat drawings, so copies of 1024 to 2048 px are enough on a phone.
**Trees are the big gain:** 920 to about 1000 px high against 230 to 480 px in the older sets. Use these near the road and the older ones behind them. Per tree sheet about 1024 x 1024, 1.4 MB (estimate).

## Cabins and trucks: every sheet has a use

- **Right-hand cabins** (group 15 v2 to v5 and A, group 17 v2 to v5 and A): the normal cabins, as in India.
- **Left-hand cabins** (v1 and B of both groups): the player chooses right or left (his answer 12), so every cabin needs both sides. Build one cabin and mirror the layout, never the letters. These sheets show how the left side looks.
- **Truck sheets:** one sheet is the guide for one model. The bold ones above and v1 of groups 12 to 14 are the candidates; choose one per truck before modelling. All others are garage cards, and guides for later trucks and variants.
- The owner wants two or three trucks first, the highway truck with trailer before the others. Look for a good free model first; if none is found, ask him before building one.

## How a mission picks its pictures

The owner's words: "Use all 44 PNGs alongside previously collected assets. Randomly select compatible variations for each mission according to region, weather and surroundings. Avoid repetition and preserve selections across saves. Prioritize visual quality, optimize runtime copies for Android and maintain 30 FPS. Preserve original files and existing features." And: "Continue current work until my explicit approval for integration."

1. Draw from all his sets together: the 130, the 60 trees, these 44 and the skies.
2. Keep only versions that fit the region, the weather and hour of the mission (`WeatherManager.mission_weather()` and `TripRules.time_of_day()` already give both) and the surroundings of the road (`RoadMap`).
3. Draw one version per group with a seed made from the mission's id. Skip the ones used in the last missions; when only one fits, use it again.
4. Save the seed **and** the chosen names with the mission, so a loaded trip looks the same even after pictures were added.
5. Originals stay untouched. Make small Android copies, load one set at a time, free the old one first.
6. If 30 pictures a second are not reached, make the copies smaller or show fewer cut-outs; do not drop a picture from the choice.

## What stays out, and why

- **22 mood pictures:** the owner settled it: they are references, "I want graphics like that". They set the quality target for light, colours, road and roadside, and none is used as a picture in the game.
- **Legs in group 15 and 17 v1, the army look of group 14, grey gaps and baked-in skies:** only these parts are cut off; the pictures themselves are used.
- Nothing else he sent stays out.

## The 60 trees

Upright pictures for the middle and far distance; the HD trees above and free 3D trees near the road. About 230 to 330 px each, so never close to the camera. Put 10 of one kind on one 1024 x 1024 sheet (1.4 MB), load only the kinds of the current region.

| Tree (10 each) | Height | Place |
|---|---|---|
| Coconut | 14 m | Coastal Region, Tropical Hills, villages near water |
| Ginkgo | 12 m | Metropolitan City avenues, in autumn trips |
| Gulmohar | 9 m | Rural Villages, markets, town edges; the main Indian roadside tree |
| Japanese maple | 5 m | Dense Forest and Himalayan resting places, in autumn trips |
| Sakura | 6 m | Himalayan hill villages, in spring trips |
| Snow spruce | 15 m | Snow-covered Mountains and high Himalayan passes |

Desert, Rocky Canyon and Industrial Region stay almost bare. Pick one season per trip, so autumn and spring trees don't mix.

## The skies

Number of files that fit each region now, by their notes in SKIES.md. 0 is a gap.

| Region | Morning | Midday | Sunset | Dusk | Night | Rain or storm | Fog | Snow day |
|---|---|---|---|---|---|---|---|---|
| Himalayan Mountains | 2 | 1 | 0 | 4 | 1 | 1 | 1 | 0 |
| Dense Forest | 0 | 1 | 0 | 4 | 0 | 1 | 1 | |
| Metropolitan City | 0 | 1 | 1 | 4 | 1 | 1 | 0 | |
| Desert | 0 | 1 | 1 | 4 | 2 | | | |
| Snow-covered Mountains | 1 | 0 | 0 | 4 | 1 | | 0 | 1 |
| Rural Villages | 1 | 2 | 0 | 4 | 1 | 0 | 0 | |
| Coastal Region | 0 | 2 | 1 | 4 | 1 | 1 | 0 | |
| Rocky Canyon | 1 | 1 | 1 | 4 | 0 | 0 | | |
| Industrial Region | 0 | 1 | 1 | 4 | 0 | 1 | 0 | |
| Tropical Hills | 1 | 0 | 0 | 4 | 0 | 1 | 1 | |

**Filling the gaps.** All 18 are pure skies without land, so most gaps close by sharing: `autumn_field` for clear mornings, `kloofendal_48d_partly_cloudy` for midday, `industrial_sunset` for cloudy sunsets, `qwantani_night` or `qwantani_moon_noon` for nights, `mud_road` for rain, `kloofendal_misty_morning` for fog, `snow_field` for snow in the Himalayas. Dusk now has four skies that serve every region. No free sky of a real dust storm was found on Poly Haven: use `scythian_tombs`, a dull beige cloud sky, with thick brown fog and blown dust (R07.16).

**Random change, once per trip.**
1. The mission gives the region. Draw the hour, then a weather that the region can have, then a sky that fits both.
2. Don't repeat the sky, far view or tree set of the last trip in that region.
3. Sun direction, sun colour, fog colour, far view tint, headlights and road grip follow the chosen sky (R06.02, R06.18, R07.09, R07.23, R07.24).
4. On a long trip change it once, at a loading stop or inside a tunnel or fog patch, never in plain view.
5. Load the new sky, then free the old one. Only one is kept in memory.

## Memory and speed on a 4 GB phone

- Sky: 1024 x 512 on Low, 2048 x 1024 on Medium and up, reflections from a small copy. About 2 to 8 MB, depending on the phone's HDR support.
- One trip loads one sky, one far view, one or two tree sheets, one building sheet, billboards, gauges, marks and rain: roughly 10 to 16 MB for all of his pictures together.
- Keep one version per group loaded and turn versions between trips. Never load all seven (v1 to v5, A, B).
- Low preset: fewer cut-out trees, no smoke behind other traffic, marks only on the player's truck. Cut-outs use hard edges (alpha scissor); soft edges only for dust, smoke and rain.
- These are targets. Measure frame time and memory on a real phone, starting with the Himalayan views as his readme says, before adding the next region (R22.05 to R22.10).
