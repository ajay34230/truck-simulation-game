# Which renderer (step P01.5)

**Chosen: the game stays on the Compatibility renderer.** Tried on 31 December 2026 with Godot 4.8 stable: one road piece, a real sky picture, one sun with shadow, 14 bodies. Each effect was switched on by itself and the picture compared with the one without it. A computer without a graphics card drew it, so this shows **what each renderer has**, not how fast it is on a phone.

| Effect | Compatibility | Mobile | Forward+ |
|---|---|---|---|
| Sky picture as background, light and reflection | yes | yes | yes |
| Tone curve (Filmic, AgX), colour adjustment, glow | yes | yes | yes |
| Fog, also in the colour of the sky | yes | yes | yes |
| Reflection probe | yes | yes | yes |
| Decal (marks on road and paint) | yes | yes | yes |
| Smooth edges by MSAA | yes | yes | yes |
| Contact shade (SSAO) | **yes** | no | yes |
| Blur of far things, edge filter (FXAA) | no | yes | yes |
| Screen reflections, indirect light, volumetric fog, SDFGI, TAA, automatic exposure | no | no | yes, computers only |

Why Compatibility:
- Mobile would add only blur and FXAA, and lose contact shade. The wet road needs a trick in both: screen reflections exist in neither, so it uses the sky picture and a reflection probe.
- It runs on more budget phones (OpenGL ES 3), and every number and test of the game so far was made with it.
- Changing later is possible: materials and sky files are the same. Ask again only if a phone shows a clear gain.

So these stay out: volumetric clouds and fog, screen reflections, blur of far things. Automatic exposure is replaced by a fixed value for each sky.
Shadow softness and shadow steps made no visible change in this small scene; step P03.4 checks them in the game.
