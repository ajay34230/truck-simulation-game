# Driver arms: the approved hands with full shirt sleeves (31 Dec 2026)

State: approved by Ajay, 31 December 2026, 16:49 ("Use these hands"). Made and checked on a computer in Blender 5.3; not yet tried in Godot or on a phone.

- `arm_r.glb`, `arm_l.glb`: 4,156 triangles each (hand 3,052, sleeve with cuff and button 1,104), two materials with 1024 pictures. Metres, wrist at the origin, fingers along the hand's own Y in Blender (minus Z in glTF).
- Bones: the 26 of the Godot XR Tools hand, names unchanged (each finger: metacarpal, proximal, intermediate, distal, tip), plus `Forearm_R/L` (child of `Wrist`) and `UpperArm_R/L` (child of `Forearm`). The 35 XR Tools poses still fit, they only move the finger bones.
- Use: put the wrist on the wheel or lever, then aim `Forearm` and `UpperArm` at a fixed shoulder point (two-bone reach, wrist to elbow 0.313 m, elbow to shoulder 0.324 m, elbow pushed outward and down). `make/scene.py` (function `ik`) shows the sums. Rest elbow bend is 65 degrees; folds look right from about 20 to 110.
- **Grip: use `ACTIONS.md`** (new grip of 31 Dec, 16:55, from his four videos; the older poses are gone). Pictures: research/shortlist/7-hands-new-grip.jpg.
- Sleeve colour: khaki. Other shirts = another base colour picture, same folds.
- Licences: hands CC0 (DigitalN8m4r3, Godot XR Tools); cloth photo CC0 (Terlenka, colormass and Rico Cilliers, Poly Haven); folds from a cloth simulation made for this game.
