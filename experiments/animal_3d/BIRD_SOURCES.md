# Bird meshes: sourcing notes

Reviewed 2026-11-28. The gull (`m2m_gull`, from the base `model.glb`) and the
bald eagle (`m2m_eagle`) are in the game; see `gen/animal_3d/README.md` for
how birds are posed, coated and framed. `prepare_birds.py` rebuilds their
GLBs from Mesh2Motion's files.

## Chosen source: Mesh2Motion bird rig

[Mesh2Motion](https://github.com/Mesh2Motion/mesh2motion-app), under
`static/assets/bird/`. The repository states that all 3D models, rigs and
animations are CC0 (`LICENSE-CC0.MD`); its code is MIT.

| File | Triangles | Notes |
| --- | ---: | --- |
| `model.glb` | 2,166 | Base gull-like bird, textured. |
| `variations/seagull.glb` | 2,246 | Nearly identical to the base model; adopt one of the two. |
| `variations/eagle.glb` | 1,898 | Bald eagle, textured. Longer wing bones and a much broader wing. |

All three share one 55-bone skeleton: `root`, `hips`, `spine_0..3`, `head`,
jaw bones, five-segment wings (`wing_1..5`, `wing_tip`) with trailing-edge
feather chains (`wing_feather_1..4_1/2`, parented to `wing_2..5`), a
three-segment tail and legs `UpperLeg / LowerLeg / AnkleLeg / Foot / Toes`.
The bind pose is a T-pose with the wings spread flat.

Clips are separate skeleton-only GLBs, 24 fps: Idle (perched), Walk, Hop,
Flap, Glide, Take_Off, Land, Rest Pose, Death. Exclude Death and Rest Pose
(the T-pose).

The clips key every bone's translation at the base gull's bone lengths. The
eagle's wing bones are up to 0.43 units longer, so `prepare_birds.py` keeps
only rotation channels (plus the hips translation for flight height).

The GLBs use `EXT_meshopt_compression` and quantized attributes, which Godot
4.7 rejects. Decode them like the Daydaze models:

```sh
gltf-transform copy in.glb tmp.glb && gltf-transform dequantize tmp.glb out.glb
```

After decoding, `GLTFDocument` loads them and `AnimalSkinSampler` skins them
correctly (wings, legs and texture colors checked in CPU renders).

## Pose eligibility per mesh

| Clip | Gull | Eagle |
| --- | --- | --- |
| Idle (perched) | yes | **no** |
| Walk | yes | **no** |
| Hop | yes | **no** |
| Flap (up and down phases) | yes | yes |
| Glide | yes | yes |
| Take_Off | yes | airborne phases only (from about 25%) |
| Land | yes | airborne phases only (up to about 50%) |

The eagle's ground poses look wrong: the clips were authored for the gull's
proportions, so the eagle's broad wings hang down past its legs as if they
would drag on the ground. The same happens in the grounded first frames of
Take_Off and last frames of Land, and in Hop. Two bone-level fixes were tried
on top of the clips and rejected:

1. Aiming `wing_3..5` so the wrist and tip sit high along the back raised the
   leading edge, but the feather chains still hung to the feet.
2. Also twisting each segment and aiming its feather chain inward over the
   back made the wings stick out sideways from the front, and broke Hop.

A convincing folded eagle wing needs hand-authored poses (Blender) or a
narrower-winged eagle mesh. Until then, offer only flight poses for the eagle.

Packaging (`prepare_birds.py`) later showed that the clips also key every
bone's translation at the gull's bone lengths; with rotations only, the eagle
keeps its true proportions, but its perched wings still drape the same way.

## Kelgar rooster and hen (in the game)

CC0 by Čestmír Dammer (OpenGameArt "Rooster (Animated)" and "Chicken
(animated)"), from the [cc0-monsters mirror](https://github.com/oosawak/cc0-monsters),
which keeps converted GLBs and the original zips and records each item's CC0
page. The conversions keep rigs, clips and UVs but lost the diffuse textures;
`prepare_farm_birds.py` re-attaches them and drops the hen's stray unskinned
helper body. About 3,400 triangles each. Clips used: idle, walk, peck
(Eating/Pecking1 or Pecking.001) and crow (the rooster's Screaming).

## Candidates checked and rejected (cc0-monsters mirror)

- Raven (OpenGameArt "raven-0", CC0, 1,190 triangles, fly/stand clips): the
  conversion's skinning is broken; the standing pose is mangled.
- Quaternius eagle (Animal Pack Vol.2, CC0): the converted perched pose is
  broken, materials have no colors, and an eagle is already in the game.
- Yellow-billed shrike (CC0, 996 triangles, textured UVs): rigged with 65
  bones but no clips. Usable only with hand-made or procedural poses; a good
  lead for a small songbird later.
- Two generic birds (5-low-poly-animals, 158 triangles; bird-basemesh, no
  rig): too crude or unrigged.

## Still wanted, not found as free rigged models

- **Albatross, cardinal and other songbirds, parrots, owls, ducks, swans.**
  Searches of GitHub-hosted CC0/CC-BY assets found none rigged with clips.
  Poly.pizza, OpenGameArt, Sketchfab and Kenney could not be searched
  directly (blocked from the session); they are the next places to look.
- **Albatross (done, derived):** `make_albatross.py` turns the gull into an
  albatross (wings 1.7x longer beyond the shoulder and narrower, dark upper
  wings, pink bill and feet). It flies well; perched, its long wings drape like
  the eagle's, so it is `airborne_only` too.
- **Swimming** (duck, swan, gull on water): no CC0/CC-BY clip found. It would
  need a procedural recipe: body level at a waterline, legs tucked, wings
  folded, cropped at the water. That suits the gull, whose wings fold cleanly.

## Other leads

- Quaternius CC0 pigeon on poly.pizza, closest to the main roster's style.
- A CC0 rigged, untextured pigeon on OpenGameArt.
- Sketchfab CC-BY birds (a low-poly bird and a swan); licenses and clip lists
  unconfirmed.
- Rejected: three.js `Parrot/Flamingo/Stork.glb` (a morph-target flap loop
  only, no skeleton, so no perched or swimming poses; per-model license
  unclear).
