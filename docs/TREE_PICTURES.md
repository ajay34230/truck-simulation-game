# Trees from Ajay's pictures (waits for the realism phase)

Ajay, 31 December 2026: "Wait for realism". Nothing here is in the game, and this branch is joined nowhere
until he starts the realism phase. The pictures are not in this branch. They are in the shared project folder,
`truck-game/pictures-from-ajay/trees`. What he wants: his pictures, no 3D tree models, no moving leaves,
but trees that feel like they have a real structure.

State: `tools/trees/pack_trees.py` is written but has never run (it needs scipy). No picture of a result exists.

## Idea for the layered tree

1. **Clean:** spread the leaf colour under the soft edge and steepen the edge, so there is no halo.
2. **Trunk:** follow it upwards in the picture. Draw it once, as narrow strips in three directions along that
   curved line, so a bent palm has one trunk from every side and not three.
3. **Crown:** cut it into about 9 round pieces (k-means on the leaf pixels). Each piece is a card with an
   uneven round mask, a little in front of or behind the others. Three copies of the set stand at 0, 60 and
   120 degrees round the point where the trunk enters the crown. From each side one copy is close to the
   original picture, and passing by gives real depth. About 30 cards, 120 triangles. Palms: one piece per crown.
4. **Light:** normals as on a round crown (undo the flip on back faces), vertex colour darker inside and below.
5. **Distance:** one card beyond about 120 m. Both fade by a dot pattern per tree in the shader, because the
   phone renderer has no fade of its own. All pictures of a kind share one far batch (picture number in the
   instance data). Discard by alpha, a little stronger in small mipmaps.
6. **Ground:** a soft dark disc per tree, lying on the slope, pulled slightly towards the camera.
7. **Variety:** size, turn, small colour change, never the same picture next to itself. Worth a try: turn yellow
   ginkgo leaves green and take the snow off the spruce in the shader, for more kinds from the same sheets.
8. **Size:** one sheet per kind, about 2048 x 1024, 2 to 3 MB of video memory each. Load only the region's kinds,
   while the trip loads. The pictures are 250 to 480 px high, so they will look soft close to the cabin.

## Where it connects

- `mountain_world.gd`: `_scatter` (main road), `_add_strip_things` and `_thing_parts` (trees that can be hit,
  trunk radius in `roadside.gd` `_post`), camera shapes with a simple stand-in.
- `scenery.gd` `shape` and `scene_kit.gd` (side roads), `land_view.gd` `PLANTS` (open land).
- Keep the trees in one file of their own, with the kinds in a list.
