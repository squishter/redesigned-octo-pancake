# Animal asset credits

`posed/*.dat` contains frozen, normalized pose derivatives of these same models,
with anatomical coordinates and masks added for generated coat markings. The
original creators and licenses below also apply to those derivatives and their
projected animal artwork. Procedural coats and pose changes were added in this
project; they are not the creators' original textures or animations.

The 21 core Quaternius models (`models/farm_*`, `models/ultimate_*`, and
`models/vol2_*`) are CC0. Creator pack links and original conversion notices
are in `licenses/` and the experiment source inventories.


Models retain their individual licenses. These credits apply to the assets,
including derivatives, rather than to unrelated code in their download mirrors.
License links: [CC0 1.0](https://creativecommons.org/publicdomain/zero/1.0/),
[CC BY 3.0](https://creativecommons.org/licenses/by/3.0/),
[CC BY 4.0](https://creativecommons.org/licenses/by/4.0/).

| Files | Required credit / source | License | Changes and limitations |
| --- | --- | --- | --- |
| `models/m2m_gull.glb`, `models/m2m_eagle.glb` | Mesh2Motion bird rig by Scott Petrovic, [repository](https://github.com/Mesh2Motion/mesh2motion-app) (`static/assets/bird/`, commit `2609e03`) | CC0 1.0 | Base bird (`model.glb`) and eagle variation. Decoded meshopt/quantization and embedded seven of the rig's clips (Idle, Walk, Hop, Flap, Glide, Take_Off, Land) by bone name, keeping rotations and the hips translation only; see `experiments/animal_3d/prepare_birds.py`. |
| `models/quaternius_*.glb` (6 dinosaurs) | Quaternius, [Animated Dinosaur Pack](https://quaternius.com/packs/animateddinosaurs.html) (Dec 2018, via [itch.io](https://quaternius.itch.io/animated-lowpoly-dinosaurs)) | CC0 1.0 | Pack FBX files converted to GLB with Godot's importer (`experiments/animal_3d/convert_fbx.gd`); geometry, rigs and clips unchanged. |
| `models/snabisch_rabbit.glb` | “Rabbit” by Snabisch, [OpenGameArt](https://opengameart.org/content/rabbit-0), via the [cc0-monsters mirror](https://github.com/oosawak/cc0-monsters) | CC0 1.0 | Mirror's GLB conversion with its flat ground-shadow card removed (`experiments/animal_3d/prepare_farm_birds.py`). |
| `models/sketchfab_african_penguin.glb` | “African penguin (Spheniscus demersus) Low poly” by majorgalah, [source](https://sketchfab.com/3d-models/african-penguin-spheniscus-demersus-low-poly-9e59070815fe451d93398e2ebdb9bb92) | CC BY 4.0 | Sketchfab glTF export; normal/roughness maps dropped and buffers compacted (`experiments/animal_3d/prepare_sketchfab.py`). Eight clips. |
| `models/sketchfab_flamingo.glb` | “Flamingosf” by kenchoo, [source](https://sketchfab.com/3d-models/flamingosf-1e3177972173413c9533f59395bd4910), a rebuild of “American_flamingo_obj” by SAVIA_Colombia ([original](https://skfb.ly/ozCxv)) | CC BY 4.0 | Same packaging. One clip. |
| `models/sketchfab_giraffe.glb` | “Giraffe” by BlueMesh, [source](https://sketchfab.com/3d-models/giraffe-522c042aad9f4348a74c2985ec3f99f9) | CC BY 4.0 | Same packaging; ground-shadow disc removed. One walk clip. |
| `models/sketchfab_seahorse.glb` | “Seahorse Sf” by kenchoo, [source](https://sketchfab.com/3d-models/seahorse-sf-a803bd39df534becb587453c27a0a9a9), a rebuild and animation of “Sea Horse” by all of life ([original](https://skfb.ly/oFtvA)) | CC BY 4.0 | Same packaging. One swim clip. |
| `models/m2m_albatross.glb` | Derived in this project from the Mesh2Motion gull above | CC0 1.0 | Wings lengthened 1.7× beyond the shoulder and narrowed, wing bones and bind matrices rebuilt to match, upper wings and bill/feet recolored; see `experiments/animal_3d/make_albatross.py`. |
| `models/kelgar_rooster.glb`, `models/kelgar_hen.glb` | “Rooster (Animated)” and “Chicken (animated)” by Čestmír Dammer, made for the Kelgar project; diffuse textures derived from photos by Rick Hoppmann. OpenGameArt ([rooster](https://opengameart.org/content/rooster-animated), [chicken](https://opengameart.org/content/chicken-animated)), via the [cc0-monsters mirror](https://github.com/oosawak/cc0-monsters) | CC0 1.0 | Mirror's GLB conversions with each zip's diffuse texture re-attached (downscaled to 1024 px); the hen's unskinned helper body removed. See `experiments/animal_3d/prepare_farm_birds.py`. |
| `models/toon_cat_toon_cat_free.glb` | “Toon Cat FREE” by Omabuarts Studio, [source](https://sketchfab.com/3d-models/toon-cat-free-b2bd1ee7858444bda366110a2d960386) | CC BY 4.0 | Unchanged source GLB. One combined animation track. |
| `models/tuxedo_cat_tuxedo_cat.glb` | “Tuxedo Cat Animated 2.0” by DreamNoms, [source](https://sketchfab.com/3d-models/tuxedo-cat-animated-20-783fcb78b55b4394a212c2b6392e1113) | CC BY 4.0 | Lossless GLB packaging; planar UV added only to previously unmapped EyeRims. Six clips including walk and sit transitions. |
| `models/shepherd_shepherd.glb` | “German Shepard” by Quaternius, [Poly Pizza source](https://poly.pizza/m/Hssa6NPc6W) | CC BY 3.0 as distributed | Unchanged. 22 clips. Includes backpack/camping gear; remove accessories before using as an ordinary dog silhouette. |
| `models/daydaze_labrador.glb` | “Labrador Dog” by kenchoo, [source](https://sketchfab.com/3d-models/labrador-dog-1f56cfbab07e4fe49b5d9e521c82073a), based on “Dog” by all of life ([original](https://skfb.ly/oHLVz)) | CC BY 4.0 | Mirror decimated/repacked it; this copy decodes meshopt, dequantizes attributes and converts WebP to PNG. Rigged, one idle clip; no authored walk. |
| `models/daydaze_elephant.glb` | “Elephant” by Rukh3D, [source](https://sketchfab.com/3d-models/elephant-4ae161372d6a4219a87340339d1ffe03) | CC BY 4.0 | Same format conversion; mirror retained six clips including walk/run/eat. |
| `models/daydaze_lion.glb` | “Baby Lion” by kenchoo, [source](https://sketchfab.com/3d-models/baby-lion-c9599625dc474262aab754d7b63841f5), based on “Baby-Lion” by hendrikReyneke ([original](https://skfb.ly/osDGs)) | CC BY 4.0 | Same format conversion; mirror decimated/repacked it. Rigged cub with one idle clip, not an adult male lion or walking library. Godot ignores differing UV sets on normal/roughness maps; base color imports. |

Mirrors and revisions, download URLs, byte counts and SHA-256 hashes are in
[additional asset inventory](../../experiments/animal_3d/additional_asset_inventory.json);
core records are in the [prepared inventory](../../experiments/animal_3d/prepared_asset_inventory.json).
Runtime paths and hashes are in `catalog.json`. Keep these credits with redistributed models and carry
the relevant attribution into the app when an asset is adopted.

Existing source UVs may intentionally overlap for palette textures, symmetric
parts or eyes. They were preserved. These additional assets have **not** been
given the separate nonoverlapping coat atlas and anatomical flow channel made
for the original 21 Quaternius sources.
