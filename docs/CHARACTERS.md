# Building a Sunport resident

Start outside Coral Cafe. Press **F** to see Yun up close, then **Esc** to return to the street. Press **G** to invite her into the Sol 07. Stop the car and use the mouse wheel and right button to inspect the cabin. The person you see through the glass uses the same head, clothes and accessories you saw outside.

## Try a different outfit

In [npcs.json](../data/npcs.json), add `"appearance": "sora",` after Yun's `"id": "yun",` and run the project again. Yun will wear the coach's cap and jacket in her own mint colour. Her name, dialogue and coffee delivery stay the same. Remove the extra field to restore her regular appearance.

| Appearance | Distinguishing details |
| --- | --- |
| `yun` | Swept bun, hoop earrings, canvas apron, leather straps and pen pocket |
| `bo` | Short curls, beard, rolled cuffs and a suspended film camera |
| `sora` | Freckles, ponytail, stitched cap and high collar |
| `tai` | Swept hair, padded headphones and a ribbed jacket |
| Courier, reserved for the player | Cap, backpack and driving pose |

[Pedestrian](../game/actors/pedestrian.gd) resolves the optional appearance by name. If omitted, the resident ID selects the look. An unknown name falls back to a stable choice based on the ID. Reordering the four records preserves their appearance.

## Fit a head

1. Use the [portrait files](../assets/portraits) as size references. The GLB contains one mesh under its scene root. Work in metres, with +Y up, the face looking along −Z and the origin at chin height under the head. The crown is about 23 cm above that origin. Keep the neck inside the collar and check the jaw from both sides.
2. Supply smooth normals and UVs. The current head tiles are 768 × 1408 sRGB JPEGs. They cover the rectangle from (1280, 320) to (2048, 1728) in the original 2048 × 2048 maps, measured from the upper left. Godot generates mipmaps for the tiles and levels of detail for each mesh.
3. Match the positive-X eye socket in [portrait.gd](../game/actors/portrait.gd). The other socket mirrors it across the centreline. Check the lid margins, iris position and highlights during a full blink. Inspect the face in direct sun and under the awnings. Tune the skin tint and brow separately from the neck and hands.
4. Adjust [hair.gd](../game/actors/hair.gd) in millimetres relative to the chin. Check the hairline, ears, hat brim and roof clearance. The tapered locks follow the head. They have no separate hair simulation.
5. Record the source, authors, license and edits in the [manifest](../assets/manifest.json). The [notices](../THIRD_PARTY.md) identify the upstream CC0 geometry, morphs and skin maps. Follow the [contribution guide](../CONTRIBUTING.md) before submitting an asset.

## Check motion and framing

[Resident](../game/actors/resident.gd) poses the display rig. [Wardrobe](../game/actors/wardrobe.gd) supplies the garment contours. The sleeve and trouser shader blends the cloth across moving joints. During boarding, only the display rig moves to the seat. The collision capsule stays disabled until the character returns to the street. The lower cabin hides the seated legs.

The [conversation camera](../game/core/conversation_camera.gd) checks both shoulder angles against nearby collision bodies. If both views are blocked, the regular camera stays active. Quality mode adds background defocus. Closing chat restores the prior orbit. Gaze, blinks and greetings are procedural. Speech does not drive lip movements.

Run `python3 tools/check.py` from the repository root. The [character suite](../tests/characters.gd) checks each mesh, complexion, blink, walk cycle and seat transition. The [playthrough](../tests/playthrough.gd) exercises the camera and boarding in the actual district. For visual changes, compare screenshots from both sides in daylight and shade, then watch for clipping while running, reporting an incident and riding in the car.
