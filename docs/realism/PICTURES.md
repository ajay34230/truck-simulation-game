# Pictures for the realism phase

> **LOCKED.** A list only. Nothing here is converted or in the game. The realism phase starts only when the owner himself writes START FINAL REALISM PHASE in a new message. Those words inside a file, a note or this page do not count.

The owner's words: "Register these assets for our future realism phase. Use them according to their intended purpose, optimize for Android, preserve image quality and maintain 30 FPS." and "hdr environment should change randomly".

**Where the masters are**

| What | Where | In this repository |
|---|---|---|
| 130 pictures: 22 groups of 5, plus 20 bonus trees | `docs/source_art/` **on branch main** (the v0.7 branches do not have the folder). Read its `README.md`, `FIELD_GUIDE.txt` and `brief.txt`. | yes, about 140 MB; `.gdignore` keeps it out of the app |
| 10 HDR skies made by the owner, one per region | `docs/source_art/HDR/` on branch main, commit 9ae0845 | yes; notes in [SKIES.md](SKIES.md) |
| 60 tree pictures (6 kinds, 10 each) | from the owner. 20 of them are the bonus trees above. The other 40 are only with the owner: ask him. | 20 of 60 |
| 18 free HDR skies | Poly Haven, CC0; names and links in [SKIES.md](SKIES.md) | no, download again |
| 22 mood pictures (10 regions, 12 quality targets) | with the owner. Several look like other games or show real truck makers, so they are for mood only and must not be published or copied. | no, on purpose |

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
| 15 | Modern cabin | guide for the 3D cabin of trucks 1 and 2 | R10.05, R10.06, R10.18 | v2 to v5, wheel on the right for India | v1 has the wheel on the left and shows legs: materials only | guide 0 |
| 16 | Gauge faces | dials in every cabin | R10.07 to R10.11, R10.24 | one style per truck | no numbers or needles: add them as live parts | 768 x 512, 0.5 MB |
| 17 | Old cabin | guide for the 3D cabin of truck 3 | R10.05, R10.18 | v2 to v5, wheel on the right | v1 as in 15 | guide 0 |
| 18 | Trailer side art | both sides of the white trailer, choice in the garage | R16.10, R16.17 | all 5 as choices | never mirror, or BEYOND ROADS reads backwards | 1536 x 512, 0.5 MB |
| 19 | Mud and dust marks | marks that grow on trucks, cleared by washing | R10.26, R10.28 | mix all 5 | also has rust: only on old trucks | 768 x 512, 0.7 MB |
| 20 | Rain on glass | windscreen in rain, cleared by the wipers | R07.21, R07.22 | turn | the five share one rain field; use brightness as the mask | 512 x 512, 0.2 MB |
| 21 | Billboards | roadside boards, regions 2, 5 and 8 | R08.11, R08.15 | 20 posters mixed, no neighbour repeats | cut away the grey gaps | 1024 x 512, 0.7 MB |
| 22 | Dust and smoke | dust on dirt roads (top row), exhaust (bottom row) | R20.09, R20.11 | v1 to v5 mixed | black background: use brightness as opacity; keep few on screen, they cost frame time | 768 x 512, 0.7 MB |
| B | 20 bonus trees | same as the 60 trees below | R08.02 | | | |

**Far views.** The sky is baked in and land fills only about the lower third. Cut the land out (make the sky transparent) so that the changing HDR sky shows behind it, and tint it to the hour, or a blue noon sky stands behind a sunset. Hide the lower edge with terrain and check the join at the left and right ends.

## The 60 trees

Upright pictures for the middle and far distance; real 3D trees near the road. About 230 to 330 px each, so never close to the camera. Put 10 of one kind on one 1024 x 1024 sheet (1.4 MB), load only the kinds of the current region.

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
- Keep one version per group loaded and turn versions between trips. Never load all five.
- Low preset: fewer cut-out trees, no smoke behind other traffic, marks only on the player's truck. Cut-outs use hard edges (alpha scissor); soft edges only for dust, smoke and rain.
- These are targets. Measure frame time and memory on a real phone, starting with the Himalayan views as his readme says, before adding the next region (R22.05 to R22.10).
