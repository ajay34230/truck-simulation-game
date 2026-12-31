# Driving actions of the hands (31 December 2026)

State: posed and rendered in Blender, compared with stills of Ajay's four videos (`truck-game/hand-references/`, reference only, no frame of them in the game or on GitHub). Not tried in Godot or on a phone. **Approved by Ajay, 31 December 2026, 16:49 his time: "Use these hands"** (pictures: research/shortlist/7-hands-new-grip.jpg). The movement between the poses is made in the game itself.

## Files
- `arm_r_driving.glb`, `arm_l_driving.glb`: the arms with nine still poses as animations: `drive`, `turn_plus28`, `turn_minus28`, `gear`, `horn`, `roll20`, `roll85`, `roll150`, `roll215`. Blend between them. Use the finger bones from the poses; solve forearm and upper arm live (below).
- `wrist_places.json`: where each wrist stands, as 4 x 4 matrices in Blender axes. `wrist_in_wheel`: origin = middle of the rim, X = driver's right, Y = up along the wheel, Z = toward the driver. `wrist_from_knob_top`: from the top of the gear knob, Blender world axes (Z up, driver looks along minus Y).
- Trial wheel: rim radius 0.226 m to the middle of the tube, tube about 0.03 m thick, tilted 40 degrees from upright. For another wheel run `make/grasp.py` again: it pushes the palm on until the skin touches and closes each finger until it touches.
- These poses are for steering on the LEFT (trial cabin). **Steering on the right = mirror everything**: the horn and palm hand is then the right hand, the gear hand the left one. That is how the pictures show it.

## The actions
| Action | Hands | Time (read off the videos) |
|---|---|---|
| Normal driving | Hands at 17 degrees above the middle on both sides. Palm on the outside of the rim, thumb along its front, fingers behind. Wrist nearly straight (22 degrees back, 10 sideways). | rest pose, add 1 to 2 mm of slow sway |
| Small turn, up to about 30 degrees of wheel | Both hands stay on the rim and travel with it. The lower elbow comes in toward the body, the upper one stays out. | follows the wheel |
| Big turn | One open palm on the front of the rim rolls the wheel round, the other hand rests on the lever. Palm runs roll150, roll85, roll20 and below, wheel turns with it. | about 1.2 s for three quarters of a round, about 1.6 s back |
| Turn between 30 and about 90 degrees | The hand that would go past 45 degrees below the middle lets go, slides up and grips again. | about 0.3 s for the re-grip |
| Gear change | Gear hand leaves the wheel, palm goes on top of the knob, fingers over the front, thumb on the near side; lever moves; hand goes back. Other hand stays on the wheel. | 0.3 to 0.5 s each way, 0.3 s for the shift (our choice) |
| Horn | Door-side hand opens, two or three fingers press the middle, wrist stays low. Other hand stays on the wheel. | 0.2 s there, hold while pressed, 0.2 s back (our choice) |

## Arm solving
Two-bone reach from wrist to a fixed shoulder (0.21 m beside the wheel's middle line, 0.50 m behind it, 0.21 m above it). Elbow points down and outward: direction (0.95 out, 0.1 back, 1 down). If the wrist bends more than 26 degrees, bring the "out" part down step by step (0.2 was right for the lower hand at 28 degrees of turn).

## Known limits
- The open shoulder end of the sleeve shows if the camera looks almost straight down. Keep the view above that or hide it behind the seat.
- Every pose was looked at in a picture from the driver's eyes, also the turn to the other side.
