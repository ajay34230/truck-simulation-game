# Approved models, made ready for the phone

Everything here was approved by Ajay on 31 December 2026 (38 at 15:51, 132 more at 16:14, the hands at 16:49). Lists: `research/ASSET_SHORTLIST.md` (1 to 38) and `research/VARIETIES.md` (39 to 170). Made on a computer in Blender; not yet tried in Godot or on a phone. Nothing here is in the game yet: the realism work brings it in.

## How the files are built
- Real metres, Y up, standing on the ground. Vehicles face minus Z.
- One material: colour, normal, roughness and metal in JPEG inside the GLB, 1024 (normal and roughness 512).
- Vehicles: `body`, `wheel_front_left`, `wheel_front_right` (turn on Y to steer, on X to roll), `axle_2`, `axle_3` (roll on X). Trailers have only `axle_1`, `axle_2`. Two-wheelers: `wheel_front`, `axle_2`.
- `NAME_paint.png`: white = main body colour. Mix another colour in there to repaint the vehicle.
- No collision shapes and no far versions inside: use boxes, and let Godot make the far versions at import.
- Long vehicles were stretched in length to real size, the wheels stay round.

## Ready
| No. | Folder | What | Triangles |
|---|---|---|---|
| 4 | 04-driver-arms | Driver's hands and arms, nine poses, see ACTIONS.md there | 4,156 per arm |
| 7 | 07-clouds | 5 clouds with see-through edges, cut from a real sky photo | 2 each |
| 8 | 08-box-trailer | Box trailer 12.2 m, plain sides for paintings | 5,230 |
| 10 | 10-off-road-truck | Off-road truck 6.9 m, three axles, canvas roof | 7,597 |

Clouds: 4 to 6 in the sky at most, because big see-through pictures cost speed. Tint them with the hour of the day. If the frame rate drops, clouds are not drawn (his rule).
