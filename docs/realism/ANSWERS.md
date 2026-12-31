# The owner's answers about the realism phase

> His answers. Work with it only through the steps of [PLAN.md](PLAN.md). The owner gave the start on 31 December 2026 ("After this start with the realism part"), after the v0.7 test app.

He filled in a form with 18 questions on 31 December 2026. His own words are in quotes, spelling his; the rest is what he ticked. Where this page and an older note differ, this page wins.

| # | Question | His answer | What it means for the work |
|---|---|---|---|
| 1 | The 22 mood pictures | "These are all for different different regions... I want these type of texture and graphics..." | They are the quality target for each region. See below. |
| 2 | How the regions look | Scenes like the pictures, with Indian signs, shops and vehicles. "I want that type of graphics and textures exact like that... and you can use dots or anything else like triangles to make graphics and textures like that" | The method is ours to choose, the look is his. A phone cannot match a photo in full; he has been told so. |
| 3 | First region | "Whatever is easy and less time consuming for you..." | **Desert first:** few plants and houses, dry road. |
| 4 | Order of regions | Finish one region, he approves it, then the next | Never two regions at once. |
| 5 | Speed | A steady 30 pictures a second; detail drops when needed. "user should have option to select graphics and other settings to auto or manual" | 30 comes before detail. Automatic (`smooth_play.gd`) and manual both stay. |
| 6 | Where the detail goes | Cabin and truck, then road surface, roadside, weather. "Most to cabin, truck, other other I selected with priority wise" | This order, also when something must be cut. He did not tick sky and light. |
| 7 | Colours | Natural, like a photo | No strong filters. |
| 8 | Light | Low golden sun. "These should be accordingly, right?" | Golden sun where it fits; the light follows region, weather and hour. |
| 9 | Weather first | Rain with a wet, shining road. "Then all other step by step" | Comes with the second region, because the desert is dry. |
| 10 | Trucks | Best free model, repainted, better materials. "And if something not found ask me to build and images I have sent you already..." | Search first. **No good free model found: ask him before building anything.** |
| 11 | View that matters most | Inside the cabin | Judge every step from the cabin view first. |
| 12 | Steering wheel | The player chooses right or left | The cabin needs both sides, and mirrors, view and the dashboard follow. |
| 13 | Dirt | Mud, dust and snow build up; washing removes them | |
| 14 | Hits | Scratches and small dents; repairs remove them | |
| 15 | Trees | Free 3D trees close by, his tree pictures further away. "But pictures should be placed like they are a real tree.. like in pubg and gta VI" | Standing on the ground, with shade, a ground shadow and a solid trunk; never seen turning with the camera. |
| 16 | Names on trucks and shops | Invented, Indian style. "But should feel naturally painted different on every vehicles too.." | No real brands; a different painting on each vehicle. |
| 17 | App size | "Whatever it takes..." | Size is free; memory on a 4 GB phone is not. |
| 18 | How he follows the work | Screenshots from the game | Real game pictures with every finished step, no drawn previews. |

**Way of working:** "Use all skills and other things I sent you also the token saving g skill agents too..the strict one". So: the code map in `docs/knowledge_graph.json` instead of reading everything, the roles in `.claude/agents/` (token-saver, designer, mechanical-engineer, deep-researcher, realistic-graphics), one small step at a time.

## Said after the start (31 December 2026)

| His words | What it means |
|---|---|
| "Add realistic hands and the realistic hand and finger actions with gear change in according to speed and other actions..." | Steps P05.8a to P05.8d. |
| "Don't make it like truck have closed cabin and in cabin view game should not show the open one" | The cabin view is closed like the truck outside: roof, pillars, window frames, doors and side windows in every direction the player can look, for every truck, matching that truck's outside. Checked at stop P05.15. |
| "Just texture them realistic, they should have natural and realistic textures...." | For eight 3D models he sent; done in a thread of its own. |
| "we can skip clouds as we can use pngs for that, right?" and "If fps drops cloud will not render" | No 3D clouds; a picture layer that goes first when the frame rate drops (P03.10). |
| Regions join through tunnels; the old region leaves the memory (retold) | Branch v0.8-region-tunnels. The look of one region must load and free by itself (P04.4). |
| "very different different sound effects for trucks and people and horns.." | Branch v0.8-sounds, all of P23. |
| Drive-in service centres, "the upgrades should be visible on the vehicle in a realistic and very very beautiful way" | Branch v0.8-service-centres; the realistic truck keeps the attachment points (P06.11). |

## The mood pictures

His words: "These sew mostly references of what I want in the realism... I want graphics like that."

They are references only. None is put into the game or into this repository. Only the owner has them; ask him to show them before step P03.3.

## What comes first

All steps, from the first measurement to the last check, are in [PLAN.md](PLAN.md).

## Later on 31 December 2026

- 15:32: nothing new from free libraries goes into the game before he has seen a picture of it and agreed. 15:51: "All 38": the 38 picks of the asset shortlist are approved, each with its licence and credit, with real names and brands painted out. The Sketchfab files come from him, because they need a signed-in download. Truck 1 with its closed cabin comes first; its inside must be shown to him before more is built on it.
- 15:51, about the hands (no. 4): "But I want full hands to be visible.. but the hands you show are perfect so make them complete", "Or just create a full sleeve after these hands". The finished hands keep the same 26 bones.
- 15:47, about the service centres: "Later make everything realistic" (plan P17B).
- 15:49: "If you need to put any paintings and needs to create posters, signboard and all write promot for that and give me on the last". Make no such picture. Put a plain stand-in and add one entry to the list of picture prompts, which he gets in one go at the end: file name, use, size, see-through or not, a full prompt, invented names only, the exact words on signs in Hindi and English.
