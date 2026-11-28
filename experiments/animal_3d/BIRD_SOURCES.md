# Bird meshes: sourcing notes

Reviewed 2026-11-28. Not yet wired into the game; this records the chosen
source and the per-mesh pose decisions for whoever adds birds (use the
`add-picture-source` checklist and the frozen-pose bake in `README.md`).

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

## Not covered by any free source found

- **Swimming** (duck, swan, gull on water): no CC0/CC-BY clip found. It would
  need a procedural recipe: body level at a waterline, legs tucked, wings
  folded, cropped at the water. That suits the gull, whose wings fold cleanly.

## Other leads (not checked; their sites were blocked from the session)

- Quaternius CC0 eagle in "Animated Animales Low Poly" (OpenGameArt) and a
  Quaternius CC0 pigeon on poly.pizza. Closest to the main roster's style.
- A CC0 rigged, untextured pigeon on OpenGameArt.
- Sketchfab CC-BY birds (a low-poly bird and a swan); licenses and clip lists
  unconfirmed.
- Rejected: three.js `Parrot/Flamingo/Stork.glb` (a morph-target flap loop
  only, no skeleton, so no perched or swimming poses; per-model license
  unclear).
