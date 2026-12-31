# Approved models, made ready for the phone

Everything here was approved by Ajay on 31 December 2026 (38 at 15:51, 132 more at 16:14, the hands at 16:49, 25 more at 17:49, five bridges at 18:45). Lists: `research/ASSET_SHORTLIST.md` (1 to 38) and `research/VARIETIES.md` (39 to 200). Made on a computer in Blender; loaded together in Godot 4.8 on a computer (Compatibility renderer, pictures l8 and l9): sizes, directions and see-through leaves are right. Not tried on a phone. Nothing here is in the game yet: the realism work brings it in.

## How the files are built
- Real metres, Y up, standing on the ground. Vehicles face minus Z.
- One material: colour, normal, roughness and metal in JPEG inside the GLB, 1024 (normal and roughness 512).
- Vehicles: `body`, `wheel_front_left`, `wheel_front_right` (turn on Y to steer, on X to roll), `axle_2`, `axle_3` (roll on X). Three-wheelers: `wheel_front` and `axle_2`. Trailers have only `axle_1`, `axle_2`. Two-wheelers: `wheel_front`, `axle_2`.
- `NAME_paint.png`: white = main body colour. Mix another colour in there to repaint the vehicle.
- No collision shapes and no far versions inside: use boxes, and let Godot make the far versions at import.
- Long vehicles were stretched in length to real size, the wheels stay round.

## Ready
| No. | Folder | What | Triangles |
|---|---|---|---|
| 4 | 04-driver-arms | Driver's hands and arms, nine poses, see ACTIONS.md there | 4,156 per arm |
| 7 | 07-clouds | 5 clouds with see-through edges, cut from a real sky photo | 2 each |
| 8 | 08-box-trailer | Box trailer 12.2 m, plain sides for paintings | 5,228 |
| 10 | 10-off-road-truck | Off-road truck 6.9 m, three axles, canvas roof | 7,597 |
| 39 to 170 | vehicles, houses, people, animals, goods, nature | all 132, in 142 files, list in LIGHT_MODELS.md | 150 to 8,000 |
| 171 | vehicles/semi_truck_tractor.glb | Highway truck 7.9 m, pulls trailer no. 8 | 12,598 |
| 172 to 175 | truck-cabin | Closed cabin in one file, for right and left drive, with door mirrors and dashboard screen: read the README there | 31,152 |
| 176 to 195 | vehicles, houses, nature, goods | 20 more, list in LIGHT_MODELS.md | 600 to 9,100 |
| 196 to 200 | bridges | Five bridges: read the README there | 900 to 8,200 |

Clouds: 4 to 6 in the sky at most, because big see-through pictures cost speed. Tint them with the hour of the day. If the frame rate drops, clouds are not drawn (his rule).

## Good to know
- Vehicles with `NAME_paint.png` can be painted in any colour: new colour = brightness of the old pixel, divided by the average brightness under the mask, times the paint colour. See `tools/tint.py` and the sheet `l2-other-colours.jpg`.
- Windows are dark paint, not glass, and nothing is modelled inside. These are for traffic and scenery, not for the cabin view.
- The container truck and the tractor with trolley are one piece: their trailers do not bend.
- The painted truck had a maker's badge on the grille; it is covered. The cement bag had a company name; it is covered.
- The straw roofs of the dhaba and the farm stand had holes; a plain sheet closes them from below.
- The shipping container has the size of a 20-foot one.
- People and animals stand still. Bones for walking come later.
- Houses, people, animals and goods face plus Z. Only vehicles face minus Z.
- Trees and bushes: `wood` is the cut trunk, `leaves` are see-through cards, each a real picture of its own part of the crown. Front and back faces are separate, so keep culling on. `NAME_far.glb` is the version for distance: two crossed pictures, 8 triangles.
- For the leaves, import the picture with mipmaps and keep the alpha cut near 0.4, or far trees flicker. The big shade tree has a 2048 picture; use 1024 on weak phones.
- Kinds with letters (`_a`, `_b`, `_c`) are different shapes of the same plant. Mossy stones hold six separate stones.
- The test street (9 buildings, 7 vehicles, 6 people, 4 animals, 7 plants, 4 lamps) has 111,000 triangles. Far versions are needed for more than that.
- Makers' badges are covered on 171, 176, 179, 180, 182 and 184. The writing on the front of 176 is gone too, because it was misspelled.
- The auto rickshaw 183 came with no back wheels; its front wheel is used there too.
- The flyover 194 is curved, about 64 x 69 m, 6.9 m high. The road on it was not driven on. The dump truck 181 has its bed up, as one piece.
- Palms 191 and 192 are solid models, for near the road; use pictures of them far away.
