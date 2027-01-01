# Closed truck cabin, ready for the game (numbers 171 to 175 with dashboard 274 and mirror 264)

Approved by Ajay on 31 December 2026: "All 25" (17:49), dashboard and mirror with "Use all 165" (17:36). Not in the game yet.

- `truck_cabin_right_drive.glb`: steering wheel on the right (India)
- `truck_cabin_left_drive.glb`: steering wheel on the left, for the player's left or right choice. Load only the one in use.

Each: 27,652 triangles in the file (31,152 drawn, the seat is used twice), 2.9 MB, 18 parts. Metres, origin = middle of the cabin floor, front of the truck = minus Z.

| Node | What it does |
|---|---|
| `cabin_shell` | Closed inside: roof, pillars, doors, back wall, floor. Windows are see-through holes (alpha cut at 0.5). |
| `steering_wheel` | Turns about its own Z axis. Sits at (±0.5, 0.86, -0.1), leans 40 degrees. Rim 0.48 m. The approved arms fit it with `04-driver-arms/wrist_places.json`. |
| `gear_lever`, `gear_plate`, `gear_box` | The lever tilts at its own origin. |
| `pedal_clutch`, `pedal_brake`, `pedal_accelerator`, `pedal_box` | Each pedal turns about X at its own origin. |
| `rear_screen` | Screen on the dashboard, 0.366 x 0.156 m, for the rear camera. Lowered, so it hides less of the road. |
| `mirror_glass_right`, `mirror_glass_left` | Glass of the door mirrors, 0.19 x 0.31 m, turned to the driver. |
| `mirror_right`, `mirror_left` | Mirror housings outside the doors, fixed at the front of the door. |
| `gauge_lights` | Dial marks and the light strip, glowing. |
| `dashboard`, `driver_seat`, `passenger_seat` | Fixed. |

## How it was tested (`tools/look.gd`, scenes `cset`, `cset20`, `csetwide`, `csetleft`)
- Driver's eyes: (0.5, 1.36, 0.46) for right drive, (-0.5, 1.36, 0.46) for left drive. View 68 degrees high, looking 12 degrees down and 5 degrees to the inner side, near plane 0.03. The mirror on the driver's side and the screen are in view; for the far mirror the driver has to look aside, as in a real truck (`csetwide` shows both).
- **Mirror pictures:** the picture is already turned over left to right in the UVs. Put a plain picture from a backward camera on it, and it reads as a mirror. Test cameras, from the cabin floor: door mirrors at (±1.45, 1.2, -0.5), turned 9 degrees outward and 5 down, 34 degrees high, 256 x 420; rear camera at the trailer's back, 14 degrees down, 52 degrees high, 512 x 218.
- **For 30 frames a second:** three extra pictures cost a lot. Draw one of them per frame in turn, small, with few things in it, and stop them first when the frame rate drops.
- Keep the cabin and arms on their own render layer, so the mirror cameras do not draw them.
- Checked in Godot 4.8 (Compatibility) on a computer. Not tried on a phone.

## Still open
- The gauges are fixed marks. Moving needles are for the game to draw.
- The sleeves end open behind the driver's eyes, so they show when the camera moves back.
