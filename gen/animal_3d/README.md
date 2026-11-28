# Sourced animal posing

The main app's Animal collage and Animal diamond-kit pictures now use these
43 sourced meshes, posed and projected with seeded surface coats. The source
GLBs, licenses and hashes live under `assets/animals/`. The pose studio supports
live rig editing; puzzle generation uses a compressed library of 852 reviewed
pose variants so it can run entirely on the app's background thread.

## Coats and puzzle generation

There are 23 surface-coat styles. Natural choices are restricted by species:
source colors, canine saddles and patches, feline tabby/point/tuxedo/rosette
markings, equine pinto/dapple/socks, bovine patches and zebra stripes. Eleven
decorative coats are available across the roster: stripes, polka dots, checks,
gingham, harlequin diamonds, chevrons, waves, stars, flowers (`petals`), hearts
and scales. `AnimalSurfaceCoat.available(model_id, "natural" | "decorative" |
"all")` reports the actual choices. The default mixed mode chooses natural coats
65% of the time.

Decorative coats are exact repeating lattices with no noise, so their line art
is a clean, regular pattern rather than blobs. `fit()` lays out a seamless
chart per body part from neutral coordinates: a cylinder around the torso's
long axis, each leg's and the tail's principal axis, and the head's forward
axis (ears follow the head). The number of repeats around a part is rounded to
a whole number, so motifs close without a seam. Skin near an axis, such as the
chest front or the end of the snout, uses a flat cap chart instead of pinching
into a starburst. Head portraits use a flat, front-facing grid centred on the
face. Motif size follows the camera's orthographic size, so close crops get
finer motifs. The seed varies colors and lattice offset, never the motif shape.
Coat metadata is version 2; version-1 decorative names (ribbons, mosaic, lace)
are no longer offered. A replay that names one falls back to a seeded choice.

Projection is unlit. Every pixel shows its flat paint color, or its sampled
source color for `source` coats and protected features. No light direction,
normal shading or shadow exists to be mistaken for an edge. Lines come only
from paint labels, silhouettes and depth occlusions.

Every vertex carries immutable neutral-surface coordinates, anatomical flow,
face coordinates, component IDs and feature masks through skinning and head
crops. Limb and tail flow starts at the body's attachment phase. Facial bands
turn across the forehead/cheeks and blend into the neck. Materials, semantic
bones and base-color/geometry cues protect eyes, mouths, hooves, horns, tusks and
accessories. Authored atlas UVs remain intact for source color sampling. Extra
meshes with overlapping or mirrored atlases use the same neutral-space fields.

The projector resolves frontmost triangles, interpolates their surface
coordinates and evaluates coat fields per visible pixel. It extracts silhouettes,
visible component occlusions, source features and coat boundaries into one shared
vector graph. Small isolated markings are removed at puzzle resolution. Triangle
edges are omitted. Each connected paint area gets a family mark, so spots and
stripes become coordinated collage elements and ordinary kit color regions.

```gdscript
var lines := PictureSources.mandala_lines(42, {
    "variant": "animal_mesh", "model": "ultimate_husky", "pose": "sit",
    "coat": "spots", "coat_seed": 17, "camera": "three_quarter_left"
})
var collage := PictureSources.mandala_collage(42, {"theme": "sunset"}, lines)
var kit_image := PictureSources.mandala_image(42, {"theme": "sunset"}, lines)
```

Optional controls: `model`, `pose`, `camera`, `coat`, `coat_seed`, `coat_scale`
(0.5–1.8), `coat_mode` (`mixed`, `natural`, `decorative`), and `recent` model
records. Unspecified choices are seeded from the 43 meshes. The ten caricature
Gobkit "toy" meshes were retired; a saved replay that names one falls back to a
seeded model (saved puzzles keep their whole picture). Mesh, pose and camera
eligibility remain enforced. A fully seeded pick (no model, pose, camera or
coat given) is retried with derived seeds, up to `ATTEMPTS` (8), until it has at
least `MIN_AREAS` (5) paintable areas with an inscribed radius of at least
`MIN_DEPTH` (specks of a photo texture vanish at puzzle scale); pinned options, as in a replay, are
never retried. The first `KEEP_MODEL` retries keep the chosen animal and ask
for a decorative coat, so animals with flat natural colors still appear about
as often as the rest. The saved `animal_mesh` metadata includes the source/model-data hashes,
pose recipe and coat version/seed/scale. Passing that metadata back as options
reproduces the same picture, including after a JSON round trip. Collages and
kits both retain it. The old `animal` variant remains available for older designs;
the main catalog selects `animal_mesh`, labelled “Posed animals” in Generator Lab.

For a live edited pose, first obtain a snapshot on the scene thread, then pass
the plain data to a worker:

```gdscript
var surface := animal.portrait_snapshot()  # Or snapshot() for the whole body.
var camera_frame := AnimalCameraPresets.frame(animal, "head_front")
var coat := AnimalSurfaceCoat.make(animal.model_id, "petals", 42)
coat.fit(animal.snapshot())  # Whole body, so head crops match full views.
var projection := AnimalSurfaceProjection.project(surface, camera_frame, coat, 384)
var flat_image: Image = projection.image  # Unlit paint colors.
var line_image := AnimalSurfaceProjection.line_image(projection.design)
```

The result also includes pixel labels/depth. `design` follows the existing unit
polylines/closed/families/marks contract. Surface data and field evaluation need
no rendering server, GPU viewport or Blender. The image is unlit and uses sampled
source colors rather than the assets' full PBR material stack. If `fit()` was not
called, `project()` fits the coat to the data it receives.

## Frozen pose assets

`assets/animals/posed/catalog.json` indexes compressed `.dat` arrays in
`AnimalPoseData` format 2. Static surface attributes are stored once per model.
Each state stores 16-bit posed positions and eligible camera frames. Positions are
stored once per distinct point, because low-poly meshes split each corner per face.
A remap table expands them to every vertex. Normals, atlas UVs and CoatFlow are
omitted because the unlit projector does not read them. Two seeded mutator variants cover every one
of the 322 model/preset combinations; locomotion and jump clips also include
additional phases. Live arbitrary posing remains available through the API
below. Updating a rig or adding poses requires rebaking the production library:

```sh
godot --headless -s res://experiments/animal_3d/bake_pose_library.gd
# After changing only coat coordinates/masks:
godot --headless -s res://experiments/animal_3d/bake_pose_library.gd -- --attributes-only
# After adding or changing only some rigs (keeps every other model's file):
godot --headless -s res://experiments/animal_3d/bake_pose_library.gd -- --only=kelgar_rooster,kelgar_hen
# After changing only the storage format (keeps every pose exactly):
godot --headless -s res://experiments/animal_3d/bake_pose_library.gd -- --repack
```

The frozen data is about 12 MiB, down from 41 MiB in format 1. Quantization moves
line-art edges by under a pixel. Android export presets include these arrays and
the asset credits/licenses. They exclude the source models in
`assets/animals/models/`, which are used only by live posing in the studio, tests
and the bake script. The exported resource pack is tested by loading all
43 datasets, checking their hashes, and generating line art without source scenes.
Android device timing remains to be profiled; the runtime projection is 320 px
before vector paths are rasterized at the app's requested puzzle resolution.

## Use in Godot

Call on the main thread with a parent already in the scene tree:

```gdscript
var animal := AnimalPoseLibrary.spawn(self, "ultimate_fox")
var choices := animal.available_poses()  # Only poses supported by this mesh.
var info := animal.pose("idle", 42, 0.75)
var mesh := animal.snapshot()  # posed vertices/normals, UVs, colors and triangles

# Same authored frame, with explicit normalized control overrides:
animal.pose("idle", 42, 0.75, {"phase": 0.25, "look_yaw": -0.6, "tail_sweep": 0.8})
```

`model_ids()` lists stable catalog IDs; `model_info(id)` includes a display name,
rig family, source hash and whether the second UV channel carries CoatFlow.
`spawn(parent, id, height)` normalizes the neutral model's height to one scene unit
by default. It returns null for unknown models, invalid heights or missing parents.

`pose(preset, seed, amount, overrides)` freezes an authored animation sample or
solves a custom recipe, then adds deterministic variations. Amount is clamped to
0–1; zero disables variations and uses a fixed phase. Supported overrides use
-1–1, except `phase`, which uses
0–1. Invalid/nonfinite requests return an empty dictionary and preserve the last
pose. Reapplying the same request resets the entire source pose first, including
node transforms and morph weights, so changes never accumulate.

There are 322 model/preset combinations across 33 pose names. Eligibility uses
both the animal's anatomy and its particular rig, not just shared bone names:

- Detailed canines: custom sitting, lying down, play bow, stretch and looking
  back. The coarse legacy dog omits sitting.
- Felines: crouch, stretch and looking back; lying down on the legacy and Toon
  Cat rigs. Tuxedo Cat uses its authored sit. Lying down is withheld on Tuxedo Cat
  and the lion cub because their deep folds do not deform cleanly.
- Five equine meshes: a custom diagonal trot with continuous phase selection.
  Authored gallop, jump, landing and kick are exposed only where matching source
  clips exist. Airborne frames retain their source clearance above the floor.
- Other source actions include idle, alert, walk, run, graze, eat, head low and
  headbutt. Headbutts are restricted to bovines and cervids.
- Birds (Mesh2Motion gull and bald eagle, and an albatross derived from the gull): authored idle (perched), walk, hop,
  flap, glide, take-off and land. The eagle and albatross are `airborne_only` in the
  source catalog: their long wings drape past its legs when perched, so it keeps flap,
  glide, take-off from 25% and land up to 50% (`AnimalPoseCatalog.AIRBORNE`).
  A bird's `rest` is its perched frame, or a glide frame when it only flies,
  because the bind pose is a flat T-pose. These birds take their plumage or
  scattered motifs only (`AnimalSurfaceCoat.BIRD_MOTIFS`; lattice coats swirl
  across their long wings) and get no head crops. Flying birds are framed from 38° higher (`FLIGHT_ELEVATION`) so the
  wingspan shows instead of pointing at the camera.
- Poultry (Kelgar rooster and hen, `fowl` anatomy): authored idle, walk and
  peck, plus crow for the rooster (`AnimalPoseCatalog.FOWL_CLIPS`). Their
  compact, tightly folded bodies take decorative coats well, so unlike the
  other birds they get them; like the other birds they get no head crops.
- Dinosaurs (Quaternius T. rex, velociraptor, parasaurolophus, stegosaurus,
  triceratops, apatosaurus; `dinosaur` anatomy): authored idle, walk, run and
  jump (attack and death clips are not offered). The four-legged ones use the
  farm rig's leg fitting (`quaternius_dino`); the bipeds' front limbs are arms,
  so `quaternius_dino_biped` maps no legs and keeps the authored stance. No
  head crops: they pick up the neck and read as a blob.
- Rabbit (Snabisch, `lagomorph`): idle, alert (upright "guarding"), sit, run
  and jump (`AnimalPoseCatalog.RABBIT_CLIPS`), with head crops.
- Sketchfab CC-BY animals (`AnimalPoseCatalog.MODEL_CLIPS`): African penguin
  (idle, walk, swim, sit, sleep, preen, call, shake), flamingo (idle),
  giraffe (walk) and seahorse (swim, `free` locomotion). The giraffe gets no
  head crops. The Mesh2Motion gull, eagle and albatross take their plumage or
  scattered motifs only (`AnimalSurfaceCoat.BIRD_MOTIFS`: dots, stars, flowers,
  hearts, which stretch into feather-like streaks along their long wings);
  lattice coats swirl across those wings. The others take every coat.

Toon Cat
exposes its unidentified combined track as `source`. All models offer `rest`;
the elephant samples an authored neutral frame because its imported bind pose
folds its head backward. Death and hit reactions are excluded. A pose remains
frozen when the scene advances. `pose_info(name)` reports its origin and clip.

## Custom targets and cameras

The named recipes coordinate body rotation, hip/shoulder articulation and foot
targets. Two-bone fits preserve segment lengths and bend planes, with explicit
elbow pole hints for deep folds. Sitting searches for a reachable configuration;
low poses back off their depth if needed. These folded-pose recipes reject
unreachable targets or skin penetration deeper than 2% of neutral height before
final floor alignment. Trot body height uses actual limb reach at each phase.

The quaternius and farm rigs hang each hoof or paw off the root rather than the
lower leg. A planted foot keeps its level angle when a leg is refitted; a lifted
foot turns with its cannon, keeping its fetlock angle, so a swinging leg never
flips the hoof forward. A target's optional `flex` (degrees, up to 90) then folds
a lifted fetlock back; the trot folds it up to `TROT_FLEX` (45) mid-swing.
`run_animal_poses.gd` checks that no equine trot frame bends a fetlock forward.

`pose_targets(definition, seed, amount, overrides)` provides the solver for manual
poses on meshes with four mapped multi-joint legs. Points are in the normalized
model's local Y-up space, before heading variation. Targets are explicit; the
solver does not move them to the floor. For example, after choosing a reachable
`desired_point` from the neutral pose:

```gdscript
var result := animal.pose_targets({
    "body": {"pitch": -5.0, "neck_pitch": 5.0},
    "feet": {"front_left": {"at": desired_point, "contact": true}}
})
```

The four keys are `front_left`, `front_right`, `hind_left`, `hind_right`.
Each foot entry requires `at: Vector3`, with optional `contact: bool`,
`pole: Vector3` bend hint and `flex` (degrees, ±90, lifted feet only). Unspecified feet keep their neutral targets. Optional
body fields are `pivot`, `translation` (Vector3), and angles in degrees:
`pitch`, `roll`, `yaw`, `hips_pitch`, `shoulders_pitch`, `neck_pitch`, `neck_yaw`,
`head_pitch`, `head_yaw`, `tail_pitch`. Angles must be finite and within ±85°.
This low-level API checks reachability, not balance or full body collision.
Failed requests restore the exact previous pose. Its saved record includes
`definition` for reproduction through `pose_targets()`.

`AnimalCameraPresets.available(animal)` offers two side views, two three-quarter
views and a full front view. Full front is withheld for locomotion, jumping,
kicking and looking back because overlapping limbs weaken those silhouettes.
Three additional presets crop the front of the head: `head_front`,
`head_front_close`, `head_front_high`. They follow the posed head and frame ears,
horns and trunk. `portrait_snapshot()` isolates the weighted head triangles and
preserves their UVs; the studio and CPU preview use that geometry so legs/torso
cannot appear behind the face. The Labrador uses the shared head/jaw parent for
head gestures, so both halves of its mouth follow the pose.
Head crops require a usable quadruped head region and are withheld when a
look-back pose obscures the face.

```gdscript
animal.pose("sit", 42, 0.5)
AnimalCameraPresets.apply(camera, animal, "three_quarter_left", viewport_aspect)
var head_mesh := animal.portrait_snapshot()
var projection := AnimalCameraPresets.frame(animal, "head_front_close")
```

`frame()` returns an orthographic transform, size, near/far planes and the head
region flag in model-local coordinates. `apply()` sets a Camera3D in world space;
when rendering a portrait, display the portrait subset returned above. Framing
fits the current geometry and viewport aspect rather than fixed bounds.

## Variations and constraints

- Heading: up to 6° around the ground's vertical axis.
- Head yaw/pitch/tilt, distributed neck turns and nods; smaller ranges for grazing
  and heavy animals. The largest head yaw offset is 16°.
- Tail sweep/lift, independent ear rotations, and elephant trunk sweep/curl.
- Small back bends, body pitch/roll, wider/narrower stances, and staggered feet.
  These use per-rig two-bone leg fits on the detailed quadrupeds. Independent
  weighted paw/controller bones move with their targets; actual limb segments
  keep their lengths and scales. Leg adjustments are limited to 20° per joint.
- Stance changes back off through smaller amplitudes if a target cannot be
  reached within 0.2% of neutral height or violates the joint adjustment limit.
  Sitting preserves the solved or authored stance. Rigs without suitable
  multi-joint legs retain their authored stance and use their other controls.

`supported_controls()` reports controls that affect the supplied geometry. For
example, an unused head bone in a simple rigid animal is not offered as a head
control. Every model supports heading/phase variation. Limb mappings cover the
Quaternius, Farm, legacy, Toon Cat, Tuxedo Cat, elephant and lion rigs. Bones that
carry shoulders are treated as spine, even when the exporter names them “neck”.

The last-pose record includes the source hash, version, preset, clip/time, seed,
amount, requested `overrides`, sampled controls, accepted stance factor and foot
errors. To reproduce it, pass the saved preset/seed/amount/overrides back to
`pose()`. The `controls` field contains strength-scaled values for inspection.

Seeded mutators are bounded offsets around the selected authored/custom pose.
Contact fitting uses foot bones/markers; full body self-collision, balance
simulation and soft paw contact remain outside this posing pass. New large
poses such as curling up still need a reviewed recipe or an authored clip.

## Inspect and verify

Run `tools/animal_pose_studio.tscn` in the editor, or:

```sh
godot --path . res://tools/animal_pose_studio.tscn
```

The viewer has original/coated/line-art display modes, coat selection and a
separate coat seed, plus animal/preset selection, variation strength, head, tail,
stance and trunk controls, a pose phase slider, eight curated camera/crop choices
and manual orbit. Unsupported poses, cameras and controls are hidden or disabled.
“Reset controls to seed” restores the generated variation.
Coated previews run on a worker and discard stale results while controls change.

```sh
godot --headless --editor --import
godot --headless -s res://tests/run_animal_poses.gd -- --out=/tmp/animal-poses
godot --headless -s res://tests/run_animal_pose_views.gd -- --out=/tmp/animal-views
godot --headless -s res://tests/run_animal_coats.gd -- --out=/tmp/animal-coats
python3 experiments/animal_3d/check_pose_bind_space.py --input=/tmp/animal-poses/bind_checks
python3 experiments/animal_3d/preview_pose_variants.py \
  --input=/tmp/animal-poses --out=/tmp/animal-poses/comparison.png
python3 experiments/animal_3d/preview_pose_views.py \
  --input=/tmp/animal-views --out=/tmp/animal-views/gallery
python3 experiments/animal_3d/preview_surface_coats.py \
  --input=/tmp/animal-coats --out=/tmp/animal-coats/gallery
godot --headless --export-pack Android /tmp/animal-surfaces.pck
godot --headless --main-pack /tmp/animal-surfaces.pck \
  -s "$PWD/tests/run_animal_pack.gd"
```

The runtime checks cover all 43 models and every advertised preset: seeded mesh
variation at a fixed animation phase, exact repeatability after another seed,
zero-strength identity, no limb stretching/scaling, UV/topology preservation,
contact/joint limits, floor alignment, frozen poses across frames, morph handling
and invalid input. Independent NumPy glTF transform/inverse-bind calculations
check each neutral skin against the source file, allowing import quantization.
Comparison sheets use a fixed camera and shared framing across an animal's seeds.
The view suite also checks species/rig eligibility, custom target failure
rollback, all eight camera fits at multiple aspect ratios, portrait isolation,
diagonal trot contacts and 17 gait phases with/without variation on every equine.

`snapshot()` uses reference CPU skinning, including up to eight weights, morph
targets, and rigid bone attachments. Vertices and normals use this node's local
Y-up space; UVs stay attached to the imported skin. Sampling is useful for bounds,
tests and projection. Coat checks cover all 43 animals, all 23 styles, natural
eligibility, deformation-invariant coordinates/UVs, body/head projections, closed
paint regions and family separation. They also check unlit flat paint and exact,
seed-independent lattice periodicity for every decorative coat. Seamless wrapping
and pose-independent layout are checked too. An independent overlapping-plane fixture
checks hidden markings and absence of triangle edges. Worker generation, studio
previews, JSON replay, collage slots, kits and packaged assets are also verified.
